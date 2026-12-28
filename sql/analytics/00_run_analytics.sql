
\set ON_ERROR_STOP on
\pset pager off

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

\echo '01 - Marketing KPIs'
\ir 01_marketing_kpis.sql

\echo '02 - Campaign Performance'
\ir 02_campaign_performance.sql

\echo '03 - Funnel Analysis'
\ir 03_funnel_analysis.sql

\echo '04 - Customer Segmentation'
\ir 04_customer_segmentation.sql

\echo '05 - Contact Frequency'
\ir 05_contact_frequency.sql

\echo '06 - Temporal Analysis'
\ir 06_temporal_analysis.sql

\echo '07 - Geography and Device Analysis'
\ir 07_geography_device_analysis.sql

\echo '08 - Duplicate Sensitivity'
\ir 08_duplicate_sensitivity.sql

COMMIT;
