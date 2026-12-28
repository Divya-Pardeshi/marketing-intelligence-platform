
-- Monthly performance and month-over-month changes

WITH monthly_summary AS (

    SELECT
        DATE_TRUNC('month', date_sent)::DATE AS month_start,

        COUNT(DISTINCT recipient_key) AS unique_recipients,
        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted

    FROM dm_marketing.fct_email_campaign

    GROUP BY DATE_TRUNC('month', date_sent)::DATE

),

monthly_metrics AS (

    SELECT
        *,

        100.0 * opened / NULLIF(delivered, 0)
            AS open_rate,

        100.0 * clicked / NULLIF(delivered, 0)
            AS ctr,

        100.0 * converted / NULLIF(delivered, 0)
            AS conversion_rate

    FROM monthly_summary

),

monthly_comparison AS (

    SELECT
        *,

        LAG(sent) OVER (
            ORDER BY month_start
        ) AS previous_sent,

        LAG(conversion_rate) OVER (
            ORDER BY month_start
        ) AS previous_conversion_rate

    FROM monthly_metrics

)

SELECT
    month_start,
    unique_recipients,
    sent,
    delivered,
    opened,
    clicked,
    converted,

    ROUND(open_rate, 4) AS open_rate_pct,
    ROUND(ctr, 4) AS ctr_pct,
    ROUND(conversion_rate, 4) AS conversion_rate_pct,

    ROUND(
        100.0 * (sent - previous_sent)
        / NULLIF(previous_sent, 0), 4
    ) AS mom_volume_growth_pct,

    ROUND(
        conversion_rate - previous_conversion_rate, 4
    ) AS mom_conversion_change_pp

FROM monthly_comparison

ORDER BY month_start;


-- Daily performance with rolling seven-day metrics

WITH daily_summary AS (

    SELECT
        date_sent,

        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_converted) AS converted

    FROM dm_marketing.fct_email_campaign

    GROUP BY date_sent

),

rolling_metrics AS (

    SELECT
        *,

        COUNT(*) OVER w AS days_in_window,
        SUM(delivered) OVER w AS rolling_delivered,
        SUM(converted) OVER w AS rolling_converted

    FROM daily_summary

    WINDOW w AS (
        ORDER BY date_sent
        RANGE BETWEEN INTERVAL '6 days' PRECEDING
        AND CURRENT ROW
    )

)

SELECT
    date_sent,
    sent,
    delivered,
    converted,

    ROUND(
        100.0 * converted / NULLIF(delivered, 0), 4
    ) AS daily_conversion_rate_pct,

    CASE
        WHEN days_in_window = 7 THEN
            ROUND(
                100.0 * rolling_converted
                / NULLIF(rolling_delivered, 0), 4
            )
    END AS rolling_7day_conversion_pct

FROM rolling_metrics

ORDER BY date_sent;
