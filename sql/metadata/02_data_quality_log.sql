CREATE TABLE IF NOT EXISTS metadata.data_quality_log (
    quality_log_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id UUID NOT NULL,
    layer_name TEXT NOT NULL,
    table_name TEXT NOT NULL,
    check_name TEXT NOT NULL,
    column_name TEXT,
    severity TEXT NOT NULL,
    affected_rows BIGINT NOT NULL,
    description TEXT,
    checked_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_quality_pipeline_run
        FOREIGN KEY (run_id)
        REFERENCES metadata.pipeline_run_log(run_id),

    CONSTRAINT chk_quality_severity
        CHECK (severity IN ('INFO', 'WARNING', 'ERROR')),

    CONSTRAINT chk_affected_rows
        CHECK (affected_rows >= 0)
);