
\set ON_ERROR_STOP on

BEGIN;

INSERT INTO metadata.pipeline_run_log (
    pipeline_name,
    source_file,
    target_table
)
VALUES (
    'email_campaign_gold_transformation',
    'silver.clean_email_campaign',
    'gold'
)
RETURNING run_id AS gold_run_id \gset


-- Execute transformations in dependency order

\ir 01_email_campaign_enriched.sql
\ir 02_campaign_performance.sql
\ir 03_recipient_engagement.sql
\ir 04_recipient_model_features.sql


-- Reconcile Gold datasets before committing

DO $$
DECLARE
    is_valid BOOLEAN;
BEGIN

    WITH source_summary AS (

        SELECT
            COUNT(*) AS total_records,
            COUNT(DISTINCT client_email) AS recipients,
            COUNT(DISTINCT campaign_name) AS campaigns,

            SUM(CASE WHEN conversion THEN 1 ELSE 0 END)
                AS conversions

        FROM silver.clean_email_campaign

    ),

    enriched_summary AS (

        SELECT COUNT(*) AS total_records
        FROM gold.email_campaign_enriched

    ),

    campaign_summary AS (

        SELECT
            COUNT(*) AS campaigns,
            SUM(emails_sent) AS total_records,
            SUM(emails_converted) AS conversions

        FROM gold.campaign_performance

    ),

    recipient_summary AS (

        SELECT
            COUNT(*) AS recipients,
            SUM(total_emails_received) AS total_records,
            SUM(total_converted) AS conversions

        FROM gold.recipient_engagement

    ),

    model_summary AS (

        SELECT
            COUNT(*) AS total_records,
            SUM(target_conversion) AS conversions

        FROM gold.recipient_model_features

    )

    SELECT
        s.total_records = e.total_records
        AND s.total_records = c.total_records
        AND s.total_records = r.total_records
        AND s.total_records = m.total_records
        AND s.campaigns = c.campaigns
        AND s.recipients = r.recipients
        AND s.conversions = c.conversions
        AND s.conversions = r.conversions
        AND s.conversions = m.conversions

    INTO is_valid

    FROM source_summary s
    CROSS JOIN enriched_summary e
    CROSS JOIN campaign_summary c
    CROSS JOIN recipient_summary r
    CROSS JOIN model_summary m;

    IF is_valid IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Gold reconciliation failed';
    END IF;

END $$;


-- Complete pipeline execution

WITH source_count AS (

    SELECT COUNT(*) AS rows_read
    FROM silver.clean_email_campaign

),

target_counts AS (

    SELECT COUNT(*) AS total_records
    FROM gold.email_campaign_enriched

    UNION ALL

    SELECT COUNT(*)
    FROM gold.campaign_performance

    UNION ALL

    SELECT COUNT(*)
    FROM gold.recipient_engagement

    UNION ALL

    SELECT COUNT(*)
    FROM gold.recipient_model_features

),

target_summary AS (

    SELECT SUM(total_records) AS rows_inserted
    FROM target_counts

)

UPDATE metadata.pipeline_run_log p

SET
    completed_at = clock_timestamp(),
    status = 'SUCCESS',
    rows_read = s.rows_read,
    rows_inserted = t.rows_inserted

FROM source_count s
CROSS JOIN target_summary t

WHERE p.run_id = :'gold_run_id'::UUID;

COMMIT;


-- Display validation results

\ir 05_validate_gold_tables.sql


SELECT
    pipeline_name,
    status,
    rows_read,
    rows_inserted,

    ROUND(
        EXTRACT(EPOCH FROM (completed_at - started_at)),
        2
    ) AS duration_seconds

FROM metadata.pipeline_run_log

ORDER BY started_at DESC;
