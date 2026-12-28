
-- Project: Customer Marketing Intelligence
-- and Quantitative Campaign Optimization
-- Purpose: Initialize data warehouse schemas

BEGIN;

CREATE SCHEMA IF NOT EXISTS metadata;

CREATE SCHEMA IF NOT EXISTS bronze;

CREATE SCHEMA IF NOT EXISTS silver;

CREATE SCHEMA IF NOT EXISTS gold;

CREATE SCHEMA IF NOT EXISTS dm_marketing;

COMMIT;
