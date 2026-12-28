
WITH marketing_summary AS (

    SELECT
        COUNT(DISTINCT recipient_key) AS unique_recipients,
        COUNT(DISTINCT campaign_key) AS total_campaigns,

        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted,
        SUM(emails_bounced) AS bounced,
        SUM(emails_unsubscribed) AS unsubscribed,
        SUM(delivered_unsubscribes) AS delivered_unsubscribes,

        COUNT(DISTINCT CASE
            WHEN emails_converted = 1 THEN recipient_key
        END) AS converted_recipients

    FROM dm_marketing.fct_email_campaign

)

SELECT
    unique_recipients,
    total_campaigns,
    sent,
    delivered,
    opened,
    clicked,
    converted,
    bounced,
    unsubscribed,
    converted_recipients,

    ROUND(
        sent::NUMERIC / NULLIF(unique_recipients, 0), 2
    ) AS avg_contact_frequency,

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
        100.0 * converted_recipients
        / NULLIF(unique_recipients, 0), 4
    ) AS recipient_conversion_rate_pct,

    ROUND(
        100.0 * bounced / NULLIF(sent, 0), 4
    ) AS bounce_rate_pct,

    ROUND(
        100.0 * delivered_unsubscribes
        / NULLIF(delivered, 0), 4
    ) AS unsubscribe_rate_pct

FROM marketing_summary;
