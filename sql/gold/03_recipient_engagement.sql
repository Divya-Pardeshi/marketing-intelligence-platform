
CREATE TABLE IF NOT EXISTS gold.recipient_engagement (

    client_email TEXT PRIMARY KEY,
    client_segment TEXT,
    first_contact_date DATE,
    last_contact_date DATE,
    last_opened_campaign_date DATE,
    last_clicked_campaign_date DATE,
    last_converted_campaign_date DATE,
    unique_campaigns_received BIGINT,
    total_emails_received BIGINT,
    total_delivered BIGINT,
    total_opened BIGINT,
    total_clicked BIGINT,
    total_converted BIGINT,
    total_bounced BIGINT,
    total_unsubscribed BIGINT,
    analysis_date DATE,
    days_since_last_contact INT,
    days_since_last_opened_campaign INT,
    days_since_last_clicked_campaign INT,
    recipient_open_rate NUMERIC,
    recipient_click_rate NUMERIC,
    recipient_conversion_rate NUMERIC,
    engagement_segment TEXT

);

TRUNCATE TABLE gold.recipient_engagement;

WITH recipient_summary AS (

    SELECT
        client_email,
        MAX(client_segment) AS client_segment,

        MIN(date_sent) AS first_contact_date,
        MAX(date_sent) AS last_contact_date,

        MAX(CASE WHEN opened THEN date_sent END)
            AS last_opened_campaign_date,

        MAX(CASE WHEN clicked THEN date_sent END)
            AS last_clicked_campaign_date,

        MAX(CASE WHEN conversion THEN date_sent END)
            AS last_converted_campaign_date,

        COUNT(DISTINCT campaign_name)
            AS unique_campaigns_received,

        COUNT(*) AS total_emails_received,

        SUM(CASE WHEN delivered THEN 1 ELSE 0 END)
            AS total_delivered,

        SUM(CASE WHEN opened THEN 1 ELSE 0 END)
            AS total_opened,

        SUM(CASE WHEN clicked THEN 1 ELSE 0 END)
            AS total_clicked,

        SUM(CASE WHEN conversion THEN 1 ELSE 0 END)
            AS total_converted,

        SUM(CASE WHEN bounced THEN 1 ELSE 0 END)
            AS total_bounced,

        SUM(CASE WHEN unsubscribed THEN 1 ELSE 0 END)
            AS total_unsubscribed

    FROM gold.email_campaign_enriched

    GROUP BY client_email

),

reference_date AS (

    SELECT MAX(date_sent) AS analysis_date
    FROM gold.email_campaign_enriched

)

INSERT INTO gold.recipient_engagement (
    client_email,
    client_segment,
    first_contact_date,
    last_contact_date,
    last_opened_campaign_date,
    last_clicked_campaign_date,
    last_converted_campaign_date,
    unique_campaigns_received,
    total_emails_received,
    total_delivered,
    total_opened,
    total_clicked,
    total_converted,
    total_bounced,
    total_unsubscribed,
    analysis_date,
    days_since_last_contact,
    days_since_last_opened_campaign,
    days_since_last_clicked_campaign,
    recipient_open_rate,
    recipient_click_rate,
    recipient_conversion_rate,
    engagement_segment
)

SELECT
    r.client_email,
    r.client_segment,
    r.first_contact_date,
    r.last_contact_date,
    r.last_opened_campaign_date,
    r.last_clicked_campaign_date,
    r.last_converted_campaign_date,
    r.unique_campaigns_received,
    r.total_emails_received,
    r.total_delivered,
    r.total_opened,
    r.total_clicked,
    r.total_converted,
    r.total_bounced,
    r.total_unsubscribed,

    d.analysis_date,

    d.analysis_date - r.last_contact_date,
    d.analysis_date - r.last_opened_campaign_date,
    d.analysis_date - r.last_clicked_campaign_date,

    r.total_opened::NUMERIC
        / NULLIF(r.total_delivered, 0),

    r.total_clicked::NUMERIC
        / NULLIF(r.total_delivered, 0),

    r.total_converted::NUMERIC
        / NULLIF(r.total_delivered, 0),

    CASE
        WHEN r.total_converted > 0 THEN 'Converted'
        WHEN r.total_clicked > 0 THEN 'Clicked'
        WHEN r.total_opened > 0 THEN 'Opened'
        ELSE 'No Engagement'
    END

FROM recipient_summary r
CROSS JOIN reference_date d;
