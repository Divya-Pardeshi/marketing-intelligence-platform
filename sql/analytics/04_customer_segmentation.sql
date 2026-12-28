
WITH recipient_summary AS (

    SELECT
        r.recipient_key,
        r.client_segment,

        SUM(f.emails_sent) AS sent,
        SUM(f.emails_delivered) AS delivered,
        SUM(f.emails_opened) AS opened,
        SUM(f.emails_clicked) AS clicked,
        SUM(f.emails_converted) AS converted,
        SUM(f.emails_unsubscribed) AS unsubscribed

    FROM dm_marketing.fct_email_campaign f

    JOIN dm_marketing.dim_recipient r
        ON f.recipient_key = r.recipient_key

    GROUP BY
        r.recipient_key,
        r.client_segment

),

recipient_classification AS (

    SELECT
        *,

        CASE
            WHEN converted > 0 THEN 'Converted'
            WHEN clicked > 0 THEN 'Clicked'
            WHEN opened > 0 THEN 'Opened'
            ELSE 'No Engagement'
        END AS engagement_segment

    FROM recipient_summary

),

segment_summary AS (

    SELECT
        client_segment,
        engagement_segment,

        COUNT(*) AS recipients,
        SUM(sent) AS sent,
        SUM(delivered) AS delivered,
        SUM(opened) AS opened,
        SUM(clicked) AS clicked,
        SUM(converted) AS converted,
        SUM(unsubscribed) AS unsubscribed

    FROM recipient_classification

    GROUP BY
        client_segment,
        engagement_segment

)

SELECT
    client_segment,
    engagement_segment,
    recipients,

    ROUND(
        100.0 * recipients
        / NULLIF(
            SUM(recipients) OVER (
                PARTITION BY client_segment
            ), 0
        ), 4
    ) AS segment_share_pct,

    sent,
    delivered,
    opened,
    clicked,
    converted,
    unsubscribed,

    ROUND(
        sent::NUMERIC / NULLIF(recipients, 0), 2
    ) AS avg_contact_frequency,

    ROUND(
        100.0 * converted / NULLIF(delivered, 0), 4
    ) AS conversion_rate_pct

FROM segment_summary

ORDER BY
    client_segment,
    recipients DESC;
