-- 1. Bronze-to-Silver reconciliation
SELECT
    (SELECT COUNT(*)
     FROM bronze.raw_email_campaign) AS bronze_rows,

    (SELECT COUNT(*)
     FROM silver.clean_email_campaign) AS silver_rows;


-- 2. Recipient and campaign cardinality
SELECT
    COUNT(DISTINCT client_email) AS unique_recipients,
    COUNT(DISTINCT campaign_name) AS unique_campaigns,
    COUNT(DISTINCT campaign_type) AS campaign_types,
    COUNT(DISTINCT conversion_target) AS conversion_targets
FROM silver.clean_email_campaign;


-- 3. Standardized conversion targets
SELECT
    conversion_target,
    COUNT(*) AS total_records
FROM silver.clean_email_campaign
GROUP BY conversion_target
ORDER BY total_records DESC;


-- 4. Device availability
SELECT
    device_status,
    COUNT(*) AS total_records
FROM silver.clean_email_campaign
GROUP BY device_status
ORDER BY total_records DESC;


-- 5. Duplicate indicators
SELECT
    COUNT(*) FILTER (
        WHERE is_exact_duplicate
    ) AS exact_duplicates,

    COUNT(*) FILTER (
        WHERE is_repeated_candidate_key
    ) AS repeated_candidate_keys
FROM silver.clean_email_campaign;


-- 6. Engagement outcome reconciliation
SELECT
    COUNT(*) FILTER (WHERE opened) AS opened,
    COUNT(*) FILTER (WHERE clicked) AS clicked,
    COUNT(*) FILTER (WHERE bounced) AS bounced,
    COUNT(*) FILTER (WHERE unsubscribed) AS unsubscribed,
    COUNT(*) FILTER (WHERE conversion) AS conversions
FROM silver.clean_email_campaign;


-- 7. Funnel consistency
SELECT
    COUNT(*) FILTER (
        WHERE clicked AND NOT opened
    ) AS clicks_without_opening,

    COUNT(*) FILTER (
        WHERE conversion AND NOT clicked
    ) AS conversions_without_clicking,

    COUNT(*) FILTER (
        WHERE bounced AND (opened OR clicked OR conversion)
    ) AS bounced_with_engagement
FROM silver.clean_email_campaign;


-- 8. Data quality findings for the latest Silver run
SELECT
    check_name,
    severity,
    affected_rows,
    description
FROM metadata.data_quality_log
WHERE run_id = (
    SELECT run_id
    FROM metadata.pipeline_run_log
    WHERE pipeline_name =
        'email_campaign_silver_transformation'
      AND status = 'SUCCESS'
    ORDER BY started_at DESC
    LIMIT 1
)
ORDER BY quality_log_id;


-- 9. Pipeline execution history
SELECT
    pipeline_name,
    status,
    rows_read,
    rows_inserted,
    ROUND(
        EXTRACT(EPOCH FROM (completed_at - started_at)),
        2
    ) AS duration_seconds
FROM metadata.pipeline_run_log
ORDER BY started_at DESC;