
CREATE TABLE IF NOT EXISTS dm_marketing.dim_campaign (

    campaign_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_name TEXT NOT NULL UNIQUE,
    campaign_type TEXT NOT NULL,
    conversion_target TEXT NOT NULL,
    conversion_category TEXT NOT NULL,
    first_send_date DATE,
    last_send_date DATE

);


INSERT INTO dm_marketing.dim_campaign (
    campaign_name,
    campaign_type,
    conversion_target,
    conversion_category,
    first_send_date,
    last_send_date
)

SELECT
    campaign_name,
    campaign_type,
    conversion_target,

    CASE
        WHEN conversion_target = 'Purchase'
            THEN 'Purchase'
        ELSE 'Non-Purchase'
    END AS conversion_category,

    first_send_date,
    last_send_date

FROM gold.campaign_performance

ORDER BY campaign_name

ON CONFLICT (campaign_name)
DO UPDATE SET
    campaign_type = EXCLUDED.campaign_type,
    conversion_target = EXCLUDED.conversion_target,
    conversion_category = EXCLUDED.conversion_category,
    first_send_date = EXCLUDED.first_send_date,
    last_send_date = EXCLUDED.last_send_date;
