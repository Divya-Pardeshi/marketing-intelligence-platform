
BEGIN;

-- Register the Silver transformation
INSERT INTO metadata.pipeline_run_log (
    pipeline_name,
    source_file,
    target_table
)
VALUES (
    'email_campaign_silver_transformation',
    'bronze.raw_email_campaign',
    'silver.clean_email_campaign'
)
RETURNING run_id AS silver_run_id \gset


-- Refresh the Silver dataset
TRUNCATE TABLE silver.clean_email_campaign;


-- Identify repeated source observations
WITH ranked_records AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY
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
            ORDER BY raw_record_id
        ) AS exact_row_rank,

        ROW_NUMBER() OVER (
            PARTITION BY
                client_email,
                campaign_name,
                date_sent
            ORDER BY raw_record_id
        ) AS candidate_key_rank

    FROM bronze.raw_email_campaign

),

typed_records AS (

    SELECT
        *,

        CASE
            WHEN pg_input_is_valid(
                country_latitude,
                'double precision'
            )
            THEN country_latitude::DOUBLE PRECISION
            ELSE NULL
        END AS latitude_numeric,

        CASE
            WHEN pg_input_is_valid(
                country_longitude,
                'double precision'
            )
            THEN country_longitude::DOUBLE PRECISION
            ELSE NULL
        END AS longitude_numeric

    FROM ranked_records

)

INSERT INTO silver.clean_email_campaign (
    raw_record_id,
    run_id,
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
    device_status,
    clicked,
    bounced,
    opened,
    unsubscribed,
    conversion,
    is_exact_duplicate,
    is_repeated_candidate_key
)

SELECT
    raw_record_id,
    :'silver_run_id'::UUID,

    -- Standardize campaign attributes
    TRIM(campaign_name),
    TRIM(campaign_type),
    INITCAP(TRIM(conversion_target)),
    date_sent::DATE,

    -- Retain recipient identifier
    client_email,
    INITCAP(TRIM(client_segment)),

    -- Validate geographic coordinates
    TRIM(country),

    CASE
        WHEN latitude_numeric BETWEEN -90 AND 90
        THEN latitude_numeric
        ELSE NULL
    END,

    CASE
        WHEN longitude_numeric BETWEEN -180 AND 180
        THEN longitude_numeric
        ELSE NULL
    END,

    -- Standardize device
    CASE
        WHEN LOWER(TRIM(device)) = 'desktop'
            THEN 'Desktop'
        WHEN LOWER(TRIM(device)) = 'mobile'
            THEN 'Mobile'
        ELSE NULL
    END,

    -- Classify device availability
    CASE
        WHEN opened = '0' AND device IS NULL
            THEN 'Not Applicable'
        WHEN opened = '1' AND device IS NULL
            THEN 'Unknown'
        WHEN opened = '1'
             AND LOWER(TRIM(device)) IN ('desktop', 'mobile')
            THEN 'Observed'
        ELSE 'Invalid'
    END,

    -- Convert binary text values into Boolean
    clicked::BOOLEAN,
    bounced::BOOLEAN,
    opened::BOOLEAN,
    unsubscribed::BOOLEAN,
    conversion::BOOLEAN,

    -- Flag repeated observations
    exact_row_rank > 1,
    candidate_key_rank > 1

FROM typed_records;


-- Record data quality findings
INSERT INTO metadata.data_quality_log (
    run_id,
    layer_name,
    table_name,
    check_name,
    column_name,
    severity,
    affected_rows,
    description
)

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'exact_duplicate_records',
    NULL,
    'WARNING',
    COUNT(*),
    'Exact repeated source observations retained and flagged.'
FROM silver.clean_email_campaign
WHERE is_exact_duplicate

UNION ALL

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'repeated_candidate_keys',
    NULL,
    'WARNING',
    COUNT(*),
    'Repeated recipient, campaign and date combinations.'
FROM silver.clean_email_campaign
WHERE is_repeated_candidate_key

UNION ALL

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'invalid_latitude',
    'country_latitude',
    'WARNING',
    COUNT(*),
    'Invalid source latitude values converted to NULL.'
FROM bronze.raw_email_campaign b
JOIN silver.clean_email_campaign s
    USING (raw_record_id)
WHERE b.country_latitude IS NOT NULL
  AND s.country_latitude IS NULL

UNION ALL

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'invalid_longitude',
    'country_longitude',
    'WARNING',
    COUNT(*),
    'Invalid source longitude values converted to NULL.'
FROM bronze.raw_email_campaign b
JOIN silver.clean_email_campaign s
    USING (raw_record_id)
WHERE b.country_longitude IS NOT NULL
  AND s.country_longitude IS NULL

UNION ALL

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'unknown_device',
    'device',
    'WARNING',
    COUNT(*),
    'Email opened but device information is missing.'
FROM silver.clean_email_campaign
WHERE device_status = 'Unknown'

UNION ALL

SELECT
    :'silver_run_id'::UUID,
    'silver',
    'silver.clean_email_campaign',
    'structural_device_missingness',
    'device',
    'INFO',
    COUNT(*),
    'Device not applicable because email was not opened.'
FROM silver.clean_email_campaign
WHERE device_status = 'Not Applicable';


-- Validate record count before committing
DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM bronze.raw_email_campaign
    ) <> (
        SELECT COUNT(*)
        FROM silver.clean_email_campaign
    )
    THEN
        RAISE EXCEPTION 'Bronze-to-Silver row count mismatch';
    END IF;
END $$;


-- Complete pipeline execution
UPDATE metadata.pipeline_run_log
SET
    completed_at = clock_timestamp(),
    status = 'SUCCESS',
    rows_read = (
        SELECT COUNT(*)
        FROM bronze.raw_email_campaign
    ),
    rows_inserted = (
        SELECT COUNT(*)
        FROM silver.clean_email_campaign
    )
WHERE run_id = :'silver_run_id'::UUID;

COMMIT;
