# Marketing Intelligence Platform

An end-to-end data engineering and analytics project built to understand email campaign performance, recipient engagement and potential conversion improvements. The project connects Python ingestion, a layered PostgreSQL warehouse, a dimensional data mart and Power BI reporting.

## Business problem

Sending more emails does not necessarily generate more conversions. This project examines where recipients drop out of the marketing funnel, how campaigns perform against comparable conversion objectives, and how engagement varies across audiences, markets and contact frequencies.

## Dataset

The project uses the FP20 Analytics October 2024 email campaign challenge dataset (92,337 records, 15,209 distinct recipients, 23 campaigns and 165 country labels, July–September 2024). The source workbook is not redistributed here. See the [FP20 dataset catalogue](https://fp20analytics.com/datasets/) for source access and applicable terms. The original business and data provenance have not been independently verified.

## Architecture

![Data architecture](docs/architecture/architecture.svg)

- **Python:** Excel ingestion using pandas and SQLAlchemy, SHA-256 source fingerprinting and repeat-load detection.
- **PostgreSQL:** Bronze raw records, Silver typed and standardized records, Gold analytical tables and a dimensional marketing mart. Pipeline metadata, quality checks and transactional refreshes support reconciliation.
- **SQL:** CTEs, window functions, conditional aggregation, objective-level benchmarking, rolling metrics and duplicate sensitivity analysis.
- **Power BI:** Import-mode semantic model, DAX measures, interactive reporting, statistical inference and what-if analysis.

## Dimensional model

![Star schema](docs/architecture/data_model.svg)

The fact table retains one row per source record, not necessarily one uniquely identifiable email send. Four PostgreSQL dimensions describe recipients, campaigns, geography and devices. A date dimension is created in Power BI. Duplicate candidates are flagged rather than silently removed because the source lacks a unique message identifier.

## Dashboard

### Marketing Performance Overview

Tracks delivery, engagement, conversions, monthly performance and campaign-type contributions.

![Marketing Performance Overview](powerbi/screenshots/01_marketing_overview.png)

### Campaign & Audience Intelligence

Compares campaigns against volume-weighted benchmarks for the same conversion objective and examines recipient engagement, contact frequency, markets and device behaviour.

![Campaign and Audience Intelligence](powerbi/screenshots/02_campaign_audience_intelligence.png)

### Quantitative Decision Lab

Explores contact-frequency distributions, a two-proportion comparison of customer and lead conversion rates, and a what-if simulation of click-to-open rate.

![Quantitative Decision Lab](powerbi/screenshots/03_quantitative_decision_lab.png)

## Key findings

| Metric | Result |
|---|---:|
| Email records | 92,337 |
| Delivered | 92,309 |
| Open rate (per delivered) | 24.22% |
| Click-through rate (per delivered) | 2.19% |
| Conversions | 1,277 |
| Conversion rate (per delivered) | 1.38% |

- **Funnel:** Only 9.02% of opened emails recorded a click, making open-to-click progression the largest proportional drop-off after opening.
- **Monthly performance:** September recorded more sends than August, but conversions fell from 602 to 349. Conversion rate declined from 1.74% to 0.98%.
- **Audience:** Mean contact frequency was 6.07 versus a median of 5, with a sample standard deviation of 6.82. The distribution is right-skewed; observed frequency associations do not establish an optimal send frequency.
- **Statistical inference:** Customer and lead recipient conversion rates were 5.79% and 5.55%, respectively. A two-sided pooled proportion test returned p = 0.533, insufficient evidence of a difference at the 5% level under the test assumptions.
- **Scenario:** Increasing click-to-open rate from 9.02% to 12%, holding opened volume and click-to-conversion rate fixed, produces an estimate of about 1,698 conversions versus 1,277 observed. This is a conditional simulation, not a causal forecast.

## Repository structure

```text
src/                  Python database connection and ingestion
sql/                  Schema setup, metadata, warehouse, mart and analytics
notebooks/            Exploratory data analysis
reports/              SQL analytics output
powerbi/              Report theme and dashboard screenshots
docs/architecture/    Architecture and dimensional model diagrams
.env.example          Local database configuration template
requirements.txt      Python dependencies
```

## Run locally

Prerequisites: Python 3.12, PostgreSQL 17, PowerShell and `psql` on PATH. Create a local database named `marketing_intelligence` and a login with permission to create schemas and tables in that database. Copy `.env.example` to `.env` and supply local credentials. Obtain the source workbook separately and place it at `data/raw/Email_campaign_analysis_dataset.xlsx` (sheet `email_data`).

From the repository root in PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
$env:PGHOST = 'localhost'
$env:PGPORT = '5432'
$env:PGDATABASE = 'marketing_intelligence'
$env:PGUSER = 'marketing_user'
$files = @(
    'sql/00_setup_schemas.sql',
    'sql/metadata/01_pipeline_run_log.sql',
    'sql/metadata/02_data_quality_log.sql',
    'sql/bronze/01_raw_email_campaign.sql'
)
foreach ($file in $files) {
    psql -v ON_ERROR_STOP=1 -f $file
    if ($LASTEXITCODE -ne 0) { throw "Failed: $file" }
}
python src/ingest_bronze.py
if ($LASTEXITCODE -ne 0) { throw 'Ingestion failed' }
$files = @(
    'sql/bronze/02_validate_raw_email_campaign.sql',
    'sql/silver/01_clean_email_campaign.sql',
    'sql/silver/02_transform_email_campaign.sql',
    'sql/silver/03_validate_clean_email_campaign.sql',
    'sql/gold/00_run_gold_pipeline.sql',
    'sql/dm_marketing/00_run_data_mart.sql',
    'sql/analytics/00_run_analytics.sql'
)
foreach ($file in $files) {
    psql -v ON_ERROR_STOP=1 -f $file
    if ($LASTEXITCODE -ne 0) { throw "Failed: $file" }
}
```

Enter the PostgreSQL password when prompted. Use a dedicated local database: downstream refresh scripts replace derived table contents. The dashboard screenshots document the Power BI implementation; the report file is not included in this initial release.

## Validation and limitations

The local implementation reconciled 92,337 records across the raw, cleaned, enriched and fact layers. Fact foreign keys, funnel consistency and aggregate counts were checked. Excluding exact duplicate candidates changed delivered conversion rate from 1.3834% to 1.3938%; excluding repeated candidate keys changed it to 1.3744%.

The dataset contains repeated recipient observations, heterogeneous conversion objectives, structural device missingness and country-label inconsistencies. Device comparisons are conditional on opens. The hypothesis test assumes independent recipient outcomes; independence is not established. There are no randomized treatment assignments, revenue or campaign cost fields, so causal uplift and ROI are outside scope. This is a local batch analytics project, not a production deployment.

## Author

Divya Pardeshi
