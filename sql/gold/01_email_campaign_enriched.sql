
CREATE TABLE IF NOT EXISTS gold.email_campaign_enriched (

    raw_record_id BIGINT PRIMARY KEY,
    silver_run_id UUID NOT NULL,
    campaign_name TEXT NOT NULL,
    campaign_type TEXT NOT NULL,
    conversion_target TEXT NOT NULL,
    date_sent DATE NOT NULL,
    client_email TEXT NOT NULL,
    client_segment TEXT NOT NULL,
    country TEXT,
    country_latitude DOUBLE PRECISION,
    country_longitude DOUBLE PRECISION,
    device TEXT,
    device_status TEXT,
    opened BOOLEAN,
    clicked BOOLEAN,
    bounced BOOLEAN,
    unsubscribed BOOLEAN,
    conversion BOOLEAN,
    is_exact_duplicate BOOLEAN,
    is_repeated_candidate_key BOOLEAN,
    send_year INT,
    send_quarter INT,
    send_month INT,
    month_name TEXT,
    day_of_week INT,
    day_name TEXT,
    is_weekend BOOLEAN,
    delivered BOOLEAN,
    funnel_stage TEXT,
    conversion_category TEXT

);

TRUNCATE TABLE gold.email_campaign_enriched;

INSERT INTO gold.email_campaign_enriched (
    raw_record_id,
    silver_run_id,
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
    opened,
    clicked,
    bounced,
    unsubscribed,
    conversion,
    is_exact_duplicate,
    is_repeated_candidate_key,
    send_year,
    send_quarter,
    send_month,
    month_name,
    day_of_week,
    day_name,
    is_weekend,
    delivered,
    funnel_stage,
    conversion_category
)

SELECT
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
    opened,
    clicked,
    bounced,
    unsubscribed,
    conversion,
    is_exact_duplicate,
    is_repeated_candidate_key,

    EXTRACT(YEAR FROM date_sent)::INT,
    EXTRACT(QUARTER FROM date_sent)::INT,
    EXTRACT(MONTH FROM date_sent)::INT,
    TO_CHAR(date_sent, 'FMMonth'),
    EXTRACT(ISODOW FROM date_sent)::INT,
    TO_CHAR(date_sent, 'FMDay'),

    EXTRACT(ISODOW FROM date_sent) IN (6, 7),

    NOT bounced,

    CASE
        WHEN bounced THEN 'Bounced'
        WHEN conversion THEN 'Converted'
        WHEN clicked THEN 'Clicked'
        WHEN opened THEN 'Opened'
        ELSE 'Delivered Only'
    END,

    CASE
        WHEN conversion_target = 'Purchase' THEN 'Purchase'
        ELSE 'Non-Purchase'
    END

FROM silver.clean_email_campaign;


CREATE INDEX IF NOT EXISTS idx_gold_recipient_date
ON gold.email_campaign_enriched(client_email, date_sent);

CREATE INDEX IF NOT EXISTS idx_gold_campaign_date
ON gold.email_campaign_enriched(campaign_name, date_sent);
