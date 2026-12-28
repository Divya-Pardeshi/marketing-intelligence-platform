import hashlib
from pathlib import Path
import pandas as pd

from sqlalchemy import text

from database import get_engine


# Source configuration
PROJECT_ROOT = Path(__file__).resolve().parents[1]

SOURCE_FILE = (
    PROJECT_ROOT
    / "data"
    / "raw"
    / "Email_campaign_analysis_dataset.xlsx"
)

SHEET_NAME = "email_data"
PIPELINE_NAME = "email_campaign_ingestion"
TARGET_TABLE = "bronze.raw_email_campaign"

# Map source column names to database column names
COLUMN_MAPPING = {
    "Campaig name": "campaign_name",
    "Campaign type": "campaign_type",
    "Conversion target": "conversion_target",
    "Date sent": "date_sent",
    "client_email": "client_email",
    "client segment": "client_segment",
    "country": "country",
    "country latitude": "country_latitude",
    "country longitude": "country_longitude",
    "device": "device",
    "clicked": "clicked",
    "bounced": "bounced",
    "opened": "opened",
    "unsubscribed": "unsubscribed",
    "conversion": "conversion"
}

def validate_source_file(file_path: Path) -> None:
    """Check that the source workbook exists."""

    if not file_path.is_file():
        raise SystemExit(1) from None


def calculate_file_hash(file_path: Path) -> str:
    """Generate a SHA-256 fingerprint of the source file."""

    sha256 = hashlib.sha256()

    with file_path.open("rb") as file:
        for chunk in iter(lambda: file.read(8192), b""):
            sha256.update(chunk)

    return sha256.hexdigest()


def start_pipeline_run(engine, file_path, file_hash):
    """Register a new pipeline execution."""

    query = text("""
        INSERT INTO metadata.pipeline_run_log (
            pipeline_name,
            source_file,
            source_file_hash,
            target_table
        )
        VALUES (
            :pipeline_name,
            :source_file,
            :source_file_hash,
            :target_table
        )
        RETURNING run_id;
    """)

    with engine.begin() as connection:
        run_id = connection.execute(
            query,
            {
                "pipeline_name": PIPELINE_NAME,
                "source_file": file_path.name,
                "source_file_hash": file_hash,
                "target_table": TARGET_TABLE
            }
        ).scalar_one()

    return run_id

def is_file_processed(engine, file_hash):
    """Check for a previous successful ingestion."""

    query = text("""
        SELECT EXISTS (
            SELECT 1
            FROM metadata.pipeline_run_log
            WHERE source_file_hash = :file_hash
              AND pipeline_name = :pipeline_name
              AND target_table = :target_table
              AND status = 'SUCCESS'
        );
    """)

    with engine.connect() as connection:
        return connection.execute(
            query,
            {
                "file_hash": file_hash,
                "pipeline_name": PIPELINE_NAME,
                "target_table": TARGET_TABLE
            }
        ).scalar_one()

def finish_pipeline_run(
    connection,
    run_id,
    status,
    rows_read=None,
    rows_inserted=None,
    error_message=None
):
    """Record the final outcome of a pipeline execution."""

    query = text("""
        UPDATE metadata.pipeline_run_log
        SET
            completed_at = clock_timestamp(),
            status = :status,
            rows_read = :rows_read,
            rows_inserted = :rows_inserted,
            error_message = :error_message
        WHERE run_id = :run_id;
    """)

    connection.execute(
        query,
        {
            "run_id": run_id,
            "status": status,
            "rows_read": rows_read,
            "rows_inserted": rows_inserted,
            "error_message": error_message
        }
    )

def extract_source_data(file_path: Path) -> pd.DataFrame:
    """Extract campaign observations from the source workbook."""

    df = pd.read_excel(
        file_path,
        sheet_name=SHEET_NAME,
        dtype=str,
        keep_default_na=False,
        na_values=[""],
        engine="openpyxl"
    )

    expected_columns = set(COLUMN_MAPPING)
    actual_columns = set(df.columns)

    missing_columns = expected_columns - actual_columns
    unexpected_columns = actual_columns - expected_columns

    if missing_columns or unexpected_columns:
        raise ValueError(
            "Source schema mismatch. "
            f"Missing columns: {sorted(missing_columns)}. "
            f"Unexpected columns: {sorted(unexpected_columns)}."
        )

    if df.empty:
        raise ValueError("Source worksheet contains no data.")

    df = df.rename(columns=COLUMN_MAPPING)

    return df

def prepare_bronze_data(
    df: pd.DataFrame,
    file_path: Path,
    file_hash: str,
    run_id
) -> pd.DataFrame:
    """Attach ingestion metadata to source records."""

    df = df.copy()

    df["source_row_number"] = range(2, len(df) + 2)
    df["source_file"] = file_path.name
    df["source_file_hash"] = file_hash
    df["run_id"] = str(run_id)

    return df

def load_bronze_data(connection, df: pd.DataFrame) -> int:
    """Load source records into the Bronze table."""

    rows_inserted = df.to_sql(
        name="raw_email_campaign",
        con=connection,
        schema="bronze",
        if_exists="append",
        index=False,
        chunksize=1000,
        method="multi"
    )

    return rows_inserted

def run_pipeline():
    """Execute the Bronze ingestion pipeline."""

    validate_source_file(SOURCE_FILE)
    file_hash = calculate_file_hash(SOURCE_FILE)

    engine = get_engine()

    run_id = None
    rows_read = None

    try:
        run_id = start_pipeline_run(
            engine,
            SOURCE_FILE,
            file_hash
        )

        print(f"Pipeline run ID: {run_id}")

        if is_file_processed(engine, file_hash):

            with engine.begin() as connection:
                finish_pipeline_run(
                    connection,
                    run_id,
                    status="SKIPPED",
                    rows_inserted=0
                )

            print("Source file already processed.")
            print("Pipeline status: SKIPPED")

            return

        df = extract_source_data(SOURCE_FILE)
        rows_read = len(df)

        print(f"Rows extracted: {rows_read:,}")

        bronze_df = prepare_bronze_data(
            df,
            SOURCE_FILE,
            file_hash,
            run_id
        )

        with engine.begin() as connection:

            load_bronze_data(connection, bronze_df)

            rows_inserted = connection.execute(
                text("""
                    SELECT COUNT(*)
                    FROM bronze.raw_email_campaign
                    WHERE run_id = :run_id
                """),
                {"run_id": run_id}
            ).scalar_one()

            if rows_inserted != rows_read:
                raise ValueError(
                    "Source-to-target row count mismatch."
                )

            finish_pipeline_run(
                connection,
                run_id,
                status="SUCCESS",
                rows_read=rows_read,
                rows_inserted=rows_inserted
            )

        print(f"Rows inserted: {rows_inserted:,}")
        print("Pipeline status: SUCCESS")

    except Exception as error:

        if run_id is not None:

            with engine.begin() as connection:
                finish_pipeline_run(
                    connection,
                    run_id,
                    status="FAILED",
                    rows_read=rows_read,
                    rows_inserted=0,
                    error_message=type(error).__name__
                )

        print("Pipeline status: FAILED")
        print(f"Error type: {type(error).__name__}")

        raise

    finally:
        engine.dispose()

if __name__ == "__main__":
    run_pipeline()