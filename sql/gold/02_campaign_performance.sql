
CREATE TABLE IF NOT EXISTS gold.campaign_performance (

    campaign_name TEXT PRIMARY KEY,
    campaign_type TEXT,
    conversion_target TEXT,
    first_send_date DATE,
    last_send_date DATE,
    unique_recipients BIGINT,
    emails_sent BIGINT,
    emails_delivered BIGINT,
    emails_opened BIGINT,
    emails_clicked BIGINT,
    emails_converted BIGINT,
    emails_bounced BIGINT,
    emails_unsubscribed BIGINT,
    delivered_unsubscribes BIGINT,
    delivery_rate NUMERIC,
    open_rate NUMERIC,
    click_through_rate NUMERIC,
    click_to_open_rate NUMERIC,
    conversion_rate NUMERIC,
    click_to_conversion_rate NUMERIC,
    bounce_rate NUMERIC,
    unsubscribe_rate NUMERIC

);

TRUNCATE TABLE gold.campaign_performance;

WITH campaign_summary AS (

    SELECT
        campaign_name,
        campaign_type,
        conversion_target,

        MIN(date_sent) AS first_send_date,
        MAX(date_sent) AS last_send_date,

        COUNT(DISTINCT client_email) AS unique_recipients,
        COUNT(*) AS emails_sent,

        SUM(CASE WHEN delivered THEN 1 ELSE 0 END)
            AS emails_delivered,

        SUM(CASE WHEN opened THEN 1 ELSE 0 END)
            AS emails_opened,

        SUM(CASE WHEN clicked THEN 1 ELSE 0 END)
            AS emails_clicked,

        SUM(CASE WHEN conversion THEN 1 ELSE 0 END)
            AS emails_converted,

        SUM(CASE WHEN bounced THEN 1 ELSE 0 END)
            AS emails_bounced,

        SUM(CASE WHEN unsubscribed THEN 1 ELSE 0 END)
            AS emails_unsubscribed,

        SUM(CASE
            WHEN unsubscribed AND delivered THEN 1
            ELSE 0
        END) AS delivered_unsubscribes

    FROM gold.email_campaign_enriched

    GROUP BY
        campaign_name,
        campaign_type,
        conversion_target

)

INSERT INTO gold.campaign_performance (
    campaign_name,
    campaign_type,
    conversion_target,
    first_send_date,
    last_send_date,
    unique_recipients,
    emails_sent,
    emails_delivered,
    emails_opened,
    emails_clicked,
    emails_converted,
    emails_bounced,
    emails_unsubscribed,
    delivered_unsubscribes,
    delivery_rate,
    open_rate,
    click_through_rate,
    click_to_open_rate,
    conversion_rate,
    click_to_conversion_rate,
    bounce_rate,
    unsubscribe_rate
)

SELECT
    campaign_name,
    campaign_type,
    conversion_target,
    first_send_date,
    last_send_date,
    unique_recipients,
    emails_sent,
    emails_delivered,
    emails_opened,
    emails_clicked,
    emails_converted,
    emails_bounced,
    emails_unsubscribed,
    delivered_unsubscribes,

    emails_delivered::NUMERIC
        / NULLIF(emails_sent, 0),

    emails_opened::NUMERIC
        / NULLIF(emails_delivered, 0),

    emails_clicked::NUMERIC
        / NULLIF(emails_delivered, 0),

    emails_clicked::NUMERIC
        / NULLIF(emails_opened, 0),

    emails_converted::NUMERIC
        / NULLIF(emails_delivered, 0),

    emails_converted::NUMERIC
        / NULLIF(emails_clicked, 0),

    emails_bounced::NUMERIC
        / NULLIF(emails_sent, 0),

    delivered_unsubscribes::NUMERIC
        / NULLIF(emails_delivered, 0)

FROM campaign_summary;
