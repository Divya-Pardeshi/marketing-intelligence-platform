
-- Country-level marketing performance

WITH country_summary AS (

    SELECT
        g.country,

        COUNT(DISTINCT f.recipient_key) AS recipients,

        SUM(f.emails_sent) AS sent,
        SUM(f.emails_delivered) AS delivered,
        SUM(f.emails_opened) AS opened,
        SUM(f.emails_clicked) AS clicked,
        SUM(f.emails_converted) AS converted

    FROM dm_marketing.fct_email_campaign f

    JOIN dm_marketing.dim_geography g
        ON f.geography_key = g.geography_key

    GROUP BY g.country

)

SELECT
    country,
    recipients,
    sent,
    delivered,
    opened,
    clicked,
    converted,

    ROUND(
        100.0 * sent / NULLIF(SUM(sent) OVER (), 0), 4
    ) AS volume_share_pct,

    ROUND(
        100.0 * opened / NULLIF(delivered, 0), 4
    ) AS open_rate_pct,

    ROUND(
        100.0 * clicked / NULLIF(delivered, 0), 4
    ) AS ctr_pct,

    ROUND(
        100.0 * converted / NULLIF(delivered, 0), 4
    ) AS conversion_rate_pct,

    DENSE_RANK() OVER (
        ORDER BY converted DESC
    ) AS conversion_volume_rank,

    CASE
        WHEN delivered >= 100 THEN '100+ observations'
        ELSE 'Low volume'
    END AS volume_category

FROM country_summary

ORDER BY converted DESC, delivered DESC;


-- Device performance among opened observations

WITH device_summary AS (

    SELECT
        d.device_name,
        d.device_status,

        SUM(f.emails_opened) AS opened,
        SUM(f.emails_clicked) AS clicked,
        SUM(f.emails_converted) AS converted

    FROM dm_marketing.fct_email_campaign f

    JOIN dm_marketing.dim_device d
        ON f.device_key = d.device_key

    WHERE f.emails_opened = 1

    GROUP BY
        d.device_name,
        d.device_status

)

SELECT
    device_name,
    device_status,
    opened,
    clicked,
    converted,

    ROUND(
        100.0 * opened / NULLIF(SUM(opened) OVER (), 0), 4
    ) AS opened_device_share_pct,

    ROUND(
        100.0 * clicked / NULLIF(opened, 0), 4
    ) AS click_to_open_pct,

    ROUND(
        100.0 * converted / NULLIF(opened, 0), 4
    ) AS open_to_conversion_pct,

    ROUND(
        100.0 * converted / NULLIF(clicked, 0), 4
    ) AS click_to_conversion_pct

FROM device_summary

ORDER BY opened DESC;
