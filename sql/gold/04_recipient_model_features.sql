
CREATE TABLE IF NOT EXISTS gold.recipient_model_features (

    raw_record_id BIGINT PRIMARY KEY,
    client_email TEXT NOT NULL,
    date_sent DATE NOT NULL,
    campaign_name TEXT,
    campaign_type TEXT,
    conversion_target TEXT,
    client_segment TEXT,
    country TEXT,
    send_month INT,
    day_of_week INT,
    is_weekend BOOLEAN,
    prior_emails_sent BIGINT,
    prior_emails_delivered BIGINT,
    prior_emails_opened BIGINT,
    prior_emails_clicked BIGINT,
    prior_emails_converted BIGINT,
    prior_emails_bounced BIGINT,
    prior_unsubscribes BIGINT,
    historical_open_rate NUMERIC,
    historical_click_rate NUMERIC,
    historical_conversion_rate NUMERIC,
    days_since_previous_contact INT,
    days_since_previous_opened_campaign INT,
    is_first_observed_contact BOOLEAN,
    target_conversion INT CHECK (target_conversion IN (0, 1))

);

TRUNCATE TABLE gold.recipient_model_features;

WITH daily_activity AS (

    SELECT
        client_email,
        date_sent,

        COUNT(*) AS daily_sent,

        SUM(CASE WHEN delivered THEN 1 ELSE 0 END)
            AS daily_delivered,

        SUM(CASE WHEN opened THEN 1 ELSE 0 END)
            AS daily_opened,

        SUM(CASE WHEN clicked THEN 1 ELSE 0 END)
            AS daily_clicked,

        SUM(CASE WHEN conversion THEN 1 ELSE 0 END)
            AS daily_converted,

        SUM(CASE WHEN bounced THEN 1 ELSE 0 END)
            AS daily_bounced,

        SUM(CASE WHEN unsubscribed THEN 1 ELSE 0 END)
            AS daily_unsubscribed

    FROM gold.email_campaign_enriched

    GROUP BY client_email, date_sent

),

historical_activity AS (

    SELECT
        client_email,
        date_sent,

        COALESCE(SUM(daily_sent) OVER w, 0)::BIGINT
            AS prior_emails_sent,

        COALESCE(SUM(daily_delivered) OVER w, 0)::BIGINT
            AS prior_emails_delivered,

        COALESCE(SUM(daily_opened) OVER w, 0)::BIGINT
            AS prior_emails_opened,

        COALESCE(SUM(daily_clicked) OVER w, 0)::BIGINT
            AS prior_emails_clicked,

        COALESCE(SUM(daily_converted) OVER w, 0)::BIGINT
            AS prior_emails_converted,

        COALESCE(SUM(daily_bounced) OVER w, 0)::BIGINT
            AS prior_emails_bounced,

        COALESCE(SUM(daily_unsubscribed) OVER w, 0)::BIGINT
            AS prior_unsubscribes,

        MAX(date_sent) OVER w
            AS previous_contact_date,

        MAX(CASE
            WHEN daily_opened > 0 THEN date_sent
        END) OVER w AS previous_opened_campaign_date

    FROM daily_activity

    WINDOW w AS (
        PARTITION BY client_email
        ORDER BY date_sent
        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND 1 PRECEDING
    )

)

INSERT INTO gold.recipient_model_features (
    raw_record_id,
    client_email,
    date_sent,
    campaign_name,
    campaign_type,
    conversion_target,
    client_segment,
    country,
    send_month,
    day_of_week,
    is_weekend,
    prior_emails_sent,
    prior_emails_delivered,
    prior_emails_opened,
    prior_emails_clicked,
    prior_emails_converted,
    prior_emails_bounced,
    prior_unsubscribes,
    historical_open_rate,
    historical_click_rate,
    historical_conversion_rate,
    days_since_previous_contact,
    days_since_previous_opened_campaign,
    is_first_observed_contact,
    target_conversion
)

SELECT
    e.raw_record_id,
    e.client_email,
    e.date_sent,
    e.campaign_name,
    e.campaign_type,
    e.conversion_target,
    e.client_segment,
    e.country,
    e.send_month,
    e.day_of_week,
    e.is_weekend,

    h.prior_emails_sent,
    h.prior_emails_delivered,
    h.prior_emails_opened,
    h.prior_emails_clicked,
    h.prior_emails_converted,
    h.prior_emails_bounced,
    h.prior_unsubscribes,

    h.prior_emails_opened::NUMERIC
        / NULLIF(h.prior_emails_delivered, 0),

    h.prior_emails_clicked::NUMERIC
        / NULLIF(h.prior_emails_delivered, 0),

    h.prior_emails_converted::NUMERIC
        / NULLIF(h.prior_emails_delivered, 0),

    e.date_sent - h.previous_contact_date,
    e.date_sent - h.previous_opened_campaign_date,

    h.prior_emails_sent = 0,

    CASE
        WHEN e.conversion THEN 1
        ELSE 0
    END

FROM gold.email_campaign_enriched e

JOIN historical_activity h
    ON e.client_email = h.client_email
   AND e.date_sent = h.date_sent;


CREATE INDEX IF NOT EXISTS idx_gold_model_date
ON gold.recipient_model_features(date_sent);
