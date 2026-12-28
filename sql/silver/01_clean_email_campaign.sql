CREATE TABLE IF NOT EXISTS silver.clean_email_campaign (

    -- Record identification and lineage
    raw_record_id BIGINT PRIMARY KEY,
    run_id UUID NOT NULL,

    -- Campaign attributes
    campaign_name TEXT NOT NULL,
    campaign_type TEXT NOT NULL,
    conversion_target TEXT NOT NULL,
    date_sent DATE NOT NULL,

    -- Recipient attributes
    client_email TEXT NOT NULL,
    client_segment TEXT NOT NULL,

    -- Geographic attributes
    country TEXT,
    country_latitude DOUBLE PRECISION,
    country_longitude DOUBLE PRECISION,

    -- Device attributes
    device TEXT,
    device_status TEXT NOT NULL,

    -- Engagement outcomes
    clicked BOOLEAN NOT NULL,
    bounced BOOLEAN NOT NULL,
    opened BOOLEAN NOT NULL,
    unsubscribed BOOLEAN NOT NULL,
    conversion BOOLEAN NOT NULL,

    -- Data quality indicators
    is_exact_duplicate BOOLEAN NOT NULL,
    is_repeated_candidate_key BOOLEAN NOT NULL,

    -- Processing metadata
    processed_at TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_silver_raw_record
        FOREIGN KEY (raw_record_id)
        REFERENCES bronze.raw_email_campaign(raw_record_id),

    CONSTRAINT fk_silver_pipeline_run
        FOREIGN KEY (run_id)
        REFERENCES metadata.pipeline_run_log(run_id),

    CONSTRAINT chk_latitude
        CHECK (country_latitude BETWEEN -90 AND 90),

    CONSTRAINT chk_longitude
        CHECK (country_longitude BETWEEN -180 AND 180),

    CONSTRAINT chk_device_status
        CHECK (
            device_status IN (
                'Observed',
                'Unknown',
                'Not Applicable',
                'Invalid'
            )
        )
);