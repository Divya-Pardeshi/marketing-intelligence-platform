
-- Record counts

SELECT
    'email_campaign_enriched' AS table_name,
    COUNT(*) AS total_records
FROM gold.email_campaign_enriched

UNION ALL

SELECT
    'campaign_performance',
    COUNT(*)
FROM gold.campaign_performance

UNION ALL

SELECT
    'recipient_engagement',
    COUNT(*)
FROM gold.recipient_engagement

UNION ALL

SELECT
    'recipient_model_features',
    COUNT(*)
FROM gold.recipient_model_features;


-- Funnel distribution

SELECT
    funnel_stage,
    COUNT(*) AS total_records,

    ROUND(
        100.0 * COUNT(*)
        / SUM(COUNT(*)) OVER (), 2
    ) AS percentage

FROM gold.email_campaign_enriched

GROUP BY funnel_stage
ORDER BY total_records DESC;


-- Overall campaign performance

WITH campaign_totals AS (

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
        100.0 * delivered_unsubscribes
        / NULLIF(delivered, 0), 4
    ) AS unsubscribe_rate_pct

FROM campaign_totals;


-- Recipient engagement segments

SELECT
    engagement_segment,
    COUNT(*) AS recipients,

    ROUND(
        100.0 * COUNT(*)
        / SUM(COUNT(*)) OVER (), 2
    ) AS recipient_percentage

FROM gold.recipient_engagement

GROUP BY engagement_segment
ORDER BY recipients DESC;


-- Recipient exposure

SELECT
    COUNT(*) AS unique_recipients,
    SUM(total_emails_received) AS total_observations,
    ROUND(AVG(total_emails_received), 2) AS average_exposure,
    MIN(total_emails_received) AS minimum_exposure,
    MAX(total_emails_received) AS maximum_exposure

FROM gold.recipient_engagement;


-- Historical feature coverage

SELECT
    COUNT(*) AS total_records,

    SUM(CASE
        WHEN is_first_observed_contact THEN 1 ELSE 0
    END) AS first_observed_contact_records,

    SUM(CASE
        WHEN prior_emails_sent > 0 THEN 1 ELSE 0
    END) AS records_with_history,

    SUM(target_conversion) AS positive_targets,

    SUM(CASE
        WHEN target_conversion = 0 THEN 1 ELSE 0
    END) AS negative_targets

FROM gold.recipient_model_features;


-- Historical feature consistency

SELECT
    SUM(CASE
        WHEN prior_emails_delivered > prior_emails_sent
        THEN 1 ELSE 0
    END) AS invalid_delivery_history,

    SUM(CASE
        WHEN prior_emails_opened > prior_emails_delivered
        THEN 1 ELSE 0
    END) AS invalid_open_history,

    SUM(CASE
        WHEN prior_emails_clicked > prior_emails_opened
        THEN 1 ELSE 0
    END) AS invalid_click_history,

    SUM(CASE
        WHEN prior_emails_converted > prior_emails_clicked
        THEN 1 ELSE 0
    END) AS invalid_conversion_history,

    SUM(CASE
        WHEN days_since_previous_contact <= 0
        THEN 1 ELSE 0
    END) AS invalid_contact_recency

FROM gold.recipient_model_features;


-- Geographic data preservation

SELECT
    COUNT(DISTINCT country) AS countries,

    SUM(CASE
        WHEN country_latitude IS NULL THEN 1 ELSE 0
    END) AS missing_latitudes,

    SUM(CASE
        WHEN country_longitude IS NULL THEN 1 ELSE 0
    END) AS missing_longitudes

FROM gold.email_campaign_enriched;
