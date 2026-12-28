
WITH campaign_summary AS (

    SELECT
        c.campaign_key,
        c.campaign_name,
        c.campaign_type,
        c.conversion_target,

        COUNT(DISTINCT f.recipient_key) AS unique_recipients,

        SUM(f.emails_sent) AS sent,
        SUM(f.emails_delivered) AS delivered,
        SUM(f.emails_opened) AS opened,
        SUM(f.emails_clicked) AS clicked,
        SUM(f.emails_converted) AS converted,
        SUM(f.delivered_unsubscribes) AS delivered_unsubscribes

    FROM dm_marketing.fct_email_campaign f

    JOIN dm_marketing.dim_campaign c
        ON f.campaign_key = c.campaign_key

    GROUP BY
        c.campaign_key,
        c.campaign_name,
        c.campaign_type,
        c.conversion_target

),

campaign_metrics AS (

    SELECT
        *,

        100.0 * opened / NULLIF(delivered, 0)
            AS open_rate,

        100.0 * clicked / NULLIF(delivered, 0)
            AS ctr,

        100.0 * converted / NULLIF(delivered, 0)
            AS conversion_rate,

        100.0 * delivered_unsubscribes
            / NULLIF(delivered, 0)
            AS unsubscribe_rate

    FROM campaign_summary

),

campaign_rankings AS (

    SELECT
        *,

        DENSE_RANK() OVER (
            PARTITION BY conversion_target
            ORDER BY conversion_rate DESC NULLS LAST
        ) AS conversion_rank,

        DENSE_RANK() OVER (
            PARTITION BY conversion_target
            ORDER BY ctr DESC NULLS LAST
        ) AS engagement_rank,

        100.0 * SUM(converted) OVER (
            PARTITION BY conversion_target
        )
        / NULLIF(
            SUM(delivered) OVER (
                PARTITION BY conversion_target
            ), 0
        ) AS objective_benchmark

    FROM campaign_metrics

)

SELECT
    campaign_name,
    campaign_type,
    conversion_target,
    unique_recipients,
    sent,
    delivered,
    opened,
    clicked,
    converted,

    ROUND(open_rate, 4) AS open_rate_pct,
    ROUND(ctr, 4) AS ctr_pct,
    ROUND(conversion_rate, 4) AS conversion_rate_pct,
    ROUND(unsubscribe_rate, 4) AS unsubscribe_rate_pct,

    ROUND(objective_benchmark, 4)
        AS benchmark_conversion_pct,

    ROUND(conversion_rate - objective_benchmark, 4)
        AS benchmark_difference_pp,

    ROUND(
        conversion_rate / NULLIF(objective_benchmark, 0), 4
    ) AS relative_performance_index,

    conversion_rank,
    engagement_rank

FROM campaign_rankings

ORDER BY
    conversion_target,
    conversion_rank,
    delivered DESC;
