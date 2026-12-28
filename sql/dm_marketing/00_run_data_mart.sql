
\set ON_ERROR_STOP on

BEGIN;

INSERT INTO metadata.pipeline_run_log (
    pipeline_name,
    source_file,
    target_table
)
VALUES (
    'email_campaign_data_mart',
    'gold',
    'dm_marketing'
)
RETURNING run_id AS mart_run_id \gset


-- Load dimensions

\ir dimensions/01_dim_recipient.sql
\ir dimensions/02_dim_campaign.sql
\ir dimensions/03_dim_geography.sql
\ir dimensions/04_dim_device.sql


-- Load fact table

\ir facts/01_fct_email_campaign.sql


-- Reconcile source and target before committing

DO $$
DECLARE
    is_valid BOOLEAN;
BEGIN

    WITH gold_totals AS (

        SELECT
            COUNT(*) AS records,
            COUNT(DISTINCT client_email) AS recipients,
            COUNT(DISTINCT campaign_name) AS campaigns,
            COUNT(DISTINCT country) AS countries,

            SUM(CASE WHEN delivered THEN 1 ELSE 0 END)
                AS delivered,

            SUM(CASE WHEN opened THEN 1 ELSE 0 END)
                AS opened,

            SUM(CASE WHEN clicked THEN 1 ELSE 0 END)
                AS clicked,

            SUM(CASE WHEN conversion THEN 1 ELSE 0 END)
                AS converted,

            SUM(CASE WHEN bounced THEN 1 ELSE 0 END)
                AS bounced,

            SUM(CASE WHEN unsubscribed THEN 1 ELSE 0 END)
                AS unsubscribed,

            SUM(CASE
                WHEN unsubscribed AND delivered THEN 1
                ELSE 0
            END) AS delivered_unsubscribes

        FROM gold.email_campaign_enriched

    ),

    mart_totals AS (

        SELECT
            COUNT(*) AS records,
            COUNT(DISTINCT recipient_key) AS recipients,
            COUNT(DISTINCT campaign_key) AS campaigns,
            COUNT(DISTINCT geography_key) AS countries,

            SUM(emails_delivered) AS delivered,
            SUM(emails_opened) AS opened,
            SUM(emails_clicked) AS clicked,
            SUM(emails_converted) AS converted,
            SUM(emails_bounced) AS bounced,
            SUM(emails_unsubscribed) AS unsubscribed,
            SUM(delivered_unsubscribes) AS delivered_unsubscribes

        FROM dm_marketing.fct_email_campaign

    )

    SELECT
        g.records > 0
        AND g.records = m.records
        AND g.recipients = m.recipients
        AND g.campaigns = m.campaigns
        AND g.countries = m.countries
        AND g.delivered = m.delivered
        AND g.opened = m.opened
        AND g.clicked = m.clicked
        AND g.converted = m.converted
        AND g.bounced = m.bounced
        AND g.unsubscribed = m.unsubscribed
        AND g.delivered_unsubscribes = m.delivered_unsubscribes

    INTO is_valid

    FROM gold_totals g
    CROSS JOIN mart_totals m;

    IF is_valid IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Data Mart reconciliation failed';
    END IF;

END $$;


-- Update pipeline metadata

WITH source_count AS (

    SELECT COUNT(*) AS rows_read
    FROM gold.email_campaign_enriched

),

fact_count AS (

    SELECT COUNT(*) AS rows_inserted
    FROM dm_marketing.fct_email_campaign

)

UPDATE metadata.pipeline_run_log p

SET
    completed_at = clock_timestamp(),
    status = 'SUCCESS',
    rows_read = s.rows_read,
    rows_inserted = f.rows_inserted

FROM source_count s
CROSS JOIN fact_count f

WHERE p.run_id = :'mart_run_id'::UUID;

COMMIT;


-- Display validation results

\ir 05_validate_data_mart.sql


-- Pipeline execution history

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
