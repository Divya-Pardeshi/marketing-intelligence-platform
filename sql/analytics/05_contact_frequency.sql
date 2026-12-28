
WITH recipient_activity AS (

    SELECT
        recipient_key,

        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted,
        SUM(delivered_unsubscribes) AS delivered_unsubscribes

    FROM dm_marketing.fct_email_campaign

    GROUP BY recipient_key

),

frequency_segments AS (

    SELECT
        *,

        CASE
            WHEN sent = 1 THEN '1'
            WHEN sent BETWEEN 2 AND 5 THEN '2-5'
            WHEN sent BETWEEN 6 AND 10 THEN '6-10'
            WHEN sent BETWEEN 11 AND 20 THEN '11-20'
            ELSE '21+'
        END AS contact_frequency,

        CASE
            WHEN sent = 1 THEN 1
            WHEN sent BETWEEN 2 AND 5 THEN 2
            WHEN sent BETWEEN 6 AND 10 THEN 3
            WHEN sent BETWEEN 11 AND 20 THEN 4
            ELSE 5
        END AS frequency_order

    FROM recipient_activity

),

frequency_summary AS (

    SELECT
        frequency_order,
        contact_frequency,

        COUNT(*) AS recipients,

        SUM(CASE
            WHEN converted > 0 THEN 1 ELSE 0
        END) AS converted_recipients,

        SUM(sent) AS sent,
        SUM(delivered) AS delivered,
        SUM(opened) AS opened,
        SUM(clicked) AS clicked,
        SUM(converted) AS converted,
        SUM(delivered_unsubscribes) AS delivered_unsubscribes

    FROM frequency_segments

    GROUP BY
        frequency_order,
        contact_frequency

)

SELECT
    contact_frequency,
    recipients,
    sent,
    delivered,
    converted_recipients,
    converted,

    ROUND(
        100.0 * recipients
        / NULLIF(SUM(recipients) OVER (), 0), 4
    ) AS recipient_share_pct,

    ROUND(
        100.0 * opened / NULLIF(delivered, 0), 4
    ) AS open_rate_pct,

    ROUND(
        100.0 * clicked / NULLIF(delivered, 0), 4
    ) AS ctr_pct,

    ROUND(
        100.0 * converted / NULLIF(delivered, 0), 4
    ) AS conversion_rate_pct,

    ROUND(
        100.0 * converted_recipients
        / NULLIF(recipients, 0), 4
    ) AS recipient_conversion_pct,

    ROUND(
        100.0 * delivered_unsubscribes
        / NULLIF(delivered, 0), 4
    ) AS unsubscribe_rate_pct

FROM frequency_summary

ORDER BY frequency_order;
