
-- Table record counts

SELECT
    'dim_recipient' AS table_name,
    COUNT(*) AS total_records
FROM dm_marketing.dim_recipient

UNION ALL

SELECT 'dim_campaign', COUNT(*)
FROM dm_marketing.dim_campaign

UNION ALL

SELECT 'dim_geography', COUNT(*)
FROM dm_marketing.dim_geography

UNION ALL

SELECT 'dim_device', COUNT(*)
FROM dm_marketing.dim_device

UNION ALL

SELECT 'fct_email_campaign', COUNT(*)
FROM dm_marketing.fct_email_campaign;


-- Fact grain validation

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT email_campaign_key) AS unique_fact_keys,
    COUNT(DISTINCT raw_record_id) AS unique_source_records

FROM dm_marketing.fct_email_campaign;


-- Referential integrity

SELECT
    COUNT(*) AS fact_records,

    SUM(CASE
        WHEN r.recipient_key IS NULL THEN 1 ELSE 0
    END) AS orphan_recipients,

    SUM(CASE
        WHEN c.campaign_key IS NULL THEN 1 ELSE 0
    END) AS orphan_campaigns,

    SUM(CASE
        WHEN g.geography_key IS NULL THEN 1 ELSE 0
    END) AS orphan_geographies,

    SUM(CASE
        WHEN dv.device_key IS NULL THEN 1 ELSE 0
    END) AS orphan_devices

FROM dm_marketing.fct_email_campaign f

LEFT JOIN dm_marketing.dim_recipient r
    ON f.recipient_key = r.recipient_key

LEFT JOIN dm_marketing.dim_campaign c
    ON f.campaign_key = c.campaign_key

LEFT JOIN dm_marketing.dim_geography g
    ON f.geography_key = g.geography_key

LEFT JOIN dm_marketing.dim_device dv
    ON f.device_key = dv.device_key;


-- Gold to Data Mart reconciliation

WITH gold_totals AS (

    SELECT
        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted,
        SUM(emails_bounced) AS bounced,
        SUM(emails_unsubscribed) AS unsubscribed,
        SUM(delivered_unsubscribes) AS delivered_unsubscribes

    FROM gold.campaign_performance

),

mart_totals AS (

    SELECT
        SUM(emails_sent) AS sent,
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
    g.sent = m.sent AS sent_valid,
    g.delivered = m.delivered AS delivered_valid,
    g.opened = m.opened AS opened_valid,
    g.clicked = m.clicked AS clicked_valid,
    g.converted = m.converted AS converted_valid,
    g.bounced = m.bounced AS bounced_valid,
    g.unsubscribed = m.unsubscribed AS unsubscribed_valid,

    g.delivered_unsubscribes = m.delivered_unsubscribes
        AS delivered_unsubscribes_valid

FROM gold_totals g
CROSS JOIN mart_totals m;


-- Date coverage

SELECT
    MIN(date_sent) AS first_send_date,
    MAX(date_sent) AS last_send_date,
    COUNT(DISTINCT date_sent) AS active_campaign_days

FROM dm_marketing.fct_email_campaign;


-- Device distribution

SELECT
    d.device_name,
    d.device_status,
    COUNT(*) AS total_observations

FROM dm_marketing.fct_email_campaign f

JOIN dm_marketing.dim_device d
    ON f.device_key = d.device_key

GROUP BY
    d.device_name,
    d.device_status

ORDER BY total_observations DESC;


-- Duplicate flag preservation

SELECT

    SUM(CASE
        WHEN is_exact_duplicate THEN 1 ELSE 0
    END) AS exact_duplicate_records,

    SUM(CASE
        WHEN is_repeated_candidate_key THEN 1 ELSE 0
    END) AS repeated_candidate_keys

FROM dm_marketing.fct_email_campaign;


-- Overall marketing KPIs

WITH marketing_totals AS (

    SELECT
        SUM(emails_sent) AS sent,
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
    sent,
    delivered,
    opened,
    clicked,
    converted,
    bounced,
    unsubscribed,

    ROUND(
        100.0 * delivered / NULLIF(sent, 0), 4
    ) AS delivery_rate_pct,

    ROUND(
        100.0 * opened / NULLIF(delivered, 0), 4
    ) AS open_rate_pct,

    ROUND(
        100.0 * clicked / NULLIF(delivered, 0), 4
    ) AS ctr_pct,

    ROUND(
        100.0 * clicked / NULLIF(opened, 0), 4
    ) AS ctor_pct,

    ROUND(
        100.0 * converted / NULLIF(delivered, 0), 4
    ) AS conversion_rate_pct,

    ROUND(
        100.0 * converted / NULLIF(clicked, 0), 4
    ) AS click_to_conversion_pct,

    ROUND(
        100.0 * bounced / NULLIF(sent, 0), 4
    ) AS bounce_rate_pct,

    ROUND(
        100.0 * delivered_unsubscribes
        / NULLIF(delivered, 0), 4
    ) AS unsubscribe_rate_pct

FROM marketing_totals;
