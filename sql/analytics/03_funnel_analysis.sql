
WITH funnel_totals AS (

    SELECT
        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted

    FROM dm_marketing.fct_email_campaign

),

funnel_stages AS (

    SELECT 1 AS stage_order, 'Sent' AS stage, sent AS volume
    FROM funnel_totals

    UNION ALL

    SELECT 2, 'Delivered', delivered
    FROM funnel_totals

    UNION ALL

    SELECT 3, 'Opened', opened
    FROM funnel_totals

    UNION ALL

    SELECT 4, 'Clicked', clicked
    FROM funnel_totals

    UNION ALL

    SELECT 5, 'Converted', converted
    FROM funnel_totals

),

stage_comparison AS (

    SELECT
        stage_order,
        stage,
        volume,

        LAG(volume) OVER (
            ORDER BY stage_order
        ) AS previous_stage_volume,

        FIRST_VALUE(volume) OVER (
            ORDER BY stage_order
        ) AS initial_volume

    FROM funnel_stages

)

SELECT
    stage_order,
    stage,
    volume,
    previous_stage_volume,

    previous_stage_volume - volume AS dropoff_volume,

    ROUND(
        100.0 * volume
        / NULLIF(previous_stage_volume, 0), 4
    ) AS stage_progression_pct,

    ROUND(
        100.0 * (previous_stage_volume - volume)
        / NULLIF(previous_stage_volume, 0), 4
    ) AS stage_dropoff_pct,

    ROUND(
        100.0 * volume / NULLIF(initial_volume, 0), 4
    ) AS cumulative_progression_pct

FROM stage_comparison

ORDER BY stage_order;
