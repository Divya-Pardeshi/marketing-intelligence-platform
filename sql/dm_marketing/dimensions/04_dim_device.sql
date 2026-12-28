
CREATE TABLE IF NOT EXISTS dm_marketing.dim_device (

    device_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    device_name TEXT NOT NULL UNIQUE,
    device_status TEXT NOT NULL

);


WITH device_classification AS (

    SELECT DISTINCT

        CASE
            WHEN device_status = 'Not Applicable'
                THEN 'Not Applicable'

            WHEN device_status = 'Unknown'
                THEN 'Unknown'

            WHEN device_status = 'Observed'
                THEN device

            ELSE 'Invalid'
        END AS device_name,

        device_status

    FROM gold.email_campaign_enriched

)

INSERT INTO dm_marketing.dim_device (
    device_name,
    device_status
)

SELECT
    device_name,
    device_status

FROM device_classification

ORDER BY device_name

ON CONFLICT (device_name)
DO UPDATE SET
    device_status = EXCLUDED.device_status;
