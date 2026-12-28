CREATE TABLE IF NOT EXISTS metadata.pipeline_run_log (
    run_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pipeline_name TEXT NOT NULL,
    source_file TEXT NOT NULL,
    source_file_hash TEXT,
    target_table TEXT NOT NULL,

    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    status TEXT NOT NULL DEFAULT 'RUNNING',

    rows_read BIGINT,
    rows_inserted BIGINT,
    error_message TEXT,

    CONSTRAINT chk_pipeline_status
        CHECK (status IN (
            'RUNNING', 'SUCCESS', 'FAILED', 'SKIPPED'
        )),

    CONSTRAINT chk_rows_read
        CHECK (rows_read >= 0),

    CONSTRAINT chk_rows_inserted
        CHECK (rows_inserted >= 0),

    CONSTRAINT chk_execution_time
        CHECK (completed_at >= started_at)
);