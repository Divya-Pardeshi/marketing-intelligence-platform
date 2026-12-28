
CREATE TABLE IF NOT EXISTS dm_marketing.dim_geography (

    geography_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    country TEXT NOT NULL UNIQUE,
    country_latitude DOUBLE PRECISION,
    country_longitude DOUBLE PRECISION,

    CONSTRAINT chk_geo_latitude
        CHECK (country_latitude BETWEEN -90 AND 90),

    CONSTRAINT chk_geo_longitude
        CHECK (country_longitude BETWEEN -180 AND 180)

);


WITH country_coordinates AS (

    SELECT
        country,
        MAX(country_latitude) AS country_latitude,
        MAX(country_longitude) AS country_longitude

    FROM gold.email_campaign_enriched

    WHERE country IS NOT NULL

    GROUP BY country

)

INSERT INTO dm_marketing.dim_geography (
    country,
    country_latitude,
    country_longitude
)

SELECT
    country,
    country_latitude,
    country_longitude

FROM country_coordinates

ORDER BY country

ON CONFLICT (country)
DO UPDATE SET
    country_latitude = EXCLUDED.country_latitude,
    country_longitude = EXCLUDED.country_longitude;
