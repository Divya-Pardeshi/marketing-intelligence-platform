CREATE TABLE IF NOT EXISTS bronze.raw_email_campaign (

    -- Record identification and ingestion metadata
    raw_record_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id UUID NOT NULL,
    source_file TEXT NOT NULL,
    source_file_hash TEXT NOT NULL,
    source_row_number BIGINT NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Campaign attributes
    campaign_name TEXT,
    campaign_type TEXT,
    conversion_target TEXT,
    date_sent TEXT,

    -- Recipient attributes
    client_email TEXT,
    client_segment TEXT,

    -- Geographic attributes
    country TEXT,
    country_latitude TEXT,
    country_longitude TEXT,

    -- Device and engagement outcomes
    device TEXT,
    clicked TEXT,
    bounced TEXT,
    opened TEXT,
    unsubscribed TEXT,
    conversion TEXT,

    -- Link each record to its ingestion run
    CONSTRAINT fk_raw_pipeline_run
        FOREIGN KEY (run_id)
        REFERENCES metadata.pipeline_run_log (run_id),

    -- Prevent repeated ingestion of the same source row
    CONSTRAINT uq_raw_source_record
        UNIQUE (source_file_hash, source_row_number),

    CONSTRAINT chk_source_row_number
        CHECK (source_row_number >= 2)
);