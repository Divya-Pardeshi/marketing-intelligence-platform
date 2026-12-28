-- 1. Validate total record count
SELECT COUNT(*) AS total_records
FROM bronze.raw_email_campaign;


-- 2. Validate pipeline execution metadata
SELECT
    run_id,
    pipeline_name,
    source_file,
    status,
    rows_read,
    rows_inserted,
    started_at,
    completed_at,
    ROUND(
        EXTRACT(EPOCH FROM (completed_at - started_at)),
        2
    ) AS duration_seconds,
    error_message
FROM metadata.pipeline_run_log
ORDER BY started_at DESC;


-- 3. Validate source record lineage
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT raw_record_id) AS unique_record_ids,
    COUNT(DISTINCT source_row_number) AS unique_source_rows,
    COUNT(DISTINCT source_file_hash) AS unique_source_files,
    COUNT(DISTINCT run_id) AS unique_pipeline_runs,
    MIN(source_row_number) AS first_source_row,
    MAX(source_row_number) AS last_source_row
FROM bronze.raw_email_campaign;


-- 4. Validate missing device values
SELECT
    COUNT(*) AS total_records,
    COUNT(device) AS available_device_values,
    COUNT(*) - COUNT(device) AS missing_device_values
FROM bronze.raw_email_campaign;


-- 5. Validate engagement outcomes
SELECT
    COUNT(*) FILTER (WHERE opened = '1') AS opened,
    COUNT(*) FILTER (WHERE clicked = '1') AS clicked,
    COUNT(*) FILTER (WHERE bounced = '1') AS bounced,
    COUNT(*) FILTER (WHERE unsubscribed = '1') AS unsubscribed,
    COUNT(*) FILTER (WHERE conversion = '1') AS conversions
FROM bronze.raw_email_campaign;


-- 6. Validate preservation of repeated source records
SELECT
    COUNT(*) AS total_records,
    COUNT(*) - COUNT(DISTINCT (
        campaign_name,
        campaign_type,
        conversion_target,
        date_sent,
        client_email,
        client_segment,
        country,
        country_latitude,
        country_longitude,
        device,
        clicked,
        bounced,
        opened,
        unsubscribed,
        conversion
    )) AS exact_repeated_rows
FROM bronze.raw_email_campaign;