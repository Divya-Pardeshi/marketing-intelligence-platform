
WITH sensitivity_scenarios AS (

    SELECT
        1 AS scenario_order,
        'All source observations' AS scenario,

        emails_sent,
        emails_delivered,
        emails_opened,
        emails_clicked,
        emails_converted

    FROM dm_marketing.fct_email_campaign

    UNION ALL

    SELECT
        2,
        'Exclude exact duplicate extras',

        emails_sent,
        emails_delivered,
        emails_opened,
        emails_clicked,
        emails_converted

    FROM dm_marketing.fct_email_campaign

    WHERE NOT is_exact_duplicate

    UNION ALL

    SELECT
        3,
        'Exclude repeated candidate key extras',

        emails_sent,
        emails_delivered,
        emails_opened,
        emails_clicked,
        emails_converted

    FROM dm_marketing.fct_email_campaign

    WHERE NOT is_repeated_candidate_key

),

scenario_summary AS (

    SELECT
        scenario_order,
        scenario,

        SUM(emails_sent) AS sent,
        SUM(emails_delivered) AS delivered,
        SUM(emails_opened) AS opened,
        SUM(emails_clicked) AS clicked,
        SUM(emails_converted) AS converted

    FROM sensitivity_scenarios

    GROUP BY
        scenario_order,
        scenario

),

scenario_metrics AS (

    SELECT
        *,

        100.0 * opened / NULLIF(delivered, 0)
            AS open_rate,

        100.0 * clicked / NULLIF(delivered, 0)
            AS ctr,

        100.0 * converted / NULLIF(delivered, 0)
            AS conversion_rate

    FROM scenario_summary

)

SELECT
    scenario,
    sent,
    delivered,
    opened,
    clicked,
    converted,

    ROUND(open_rate, 4) AS open_rate_pct,
    ROUND(ctr, 4) AS ctr_pct,
    ROUND(conversion_rate, 4) AS conversion_rate_pct,

    FIRST_VALUE(sent) OVER (
        ORDER BY scenario_order
    ) - sent AS excluded_observations,

    ROUND(
        conversion_rate - FIRST_VALUE(conversion_rate) OVER (
            ORDER BY scenario_order
        ), 4
    ) AS conversion_difference_pp

FROM scenario_metrics

ORDER BY scenario_order;
