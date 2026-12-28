
CREATE TABLE IF NOT EXISTS dm_marketing.fct_email_campaign (

    email_campaign_key BIGINT
        GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    raw_record_id BIGINT NOT NULL UNIQUE,

    recipient_key BIGINT NOT NULL,
    campaign_key BIGINT NOT NULL,
    geography_key BIGINT NOT NULL,
    device_key BIGINT NOT NULL,

    date_sent DATE NOT NULL,

    emails_sent SMALLINT NOT NULL DEFAULT 1,
    emails_delivered SMALLINT NOT NULL,
    emails_opened SMALLINT NOT NULL,
    emails_clicked SMALLINT NOT NULL,
    emails_converted SMALLINT NOT NULL,
    emails_bounced SMALLINT NOT NULL,
    emails_unsubscribed SMALLINT NOT NULL,
    delivered_unsubscribes SMALLINT NOT NULL,

    funnel_stage TEXT NOT NULL,
    is_exact_duplicate BOOLEAN NOT NULL,
    is_repeated_candidate_key BOOLEAN NOT NULL,

    CONSTRAINT fk_fact_recipient
        FOREIGN KEY (recipient_key)
        REFERENCES dm_marketing.dim_recipient(recipient_key),

    CONSTRAINT fk_fact_campaign
        FOREIGN KEY (campaign_key)
        REFERENCES dm_marketing.dim_campaign(campaign_key),

    CONSTRAINT fk_fact_geography
        FOREIGN KEY (geography_key)
        REFERENCES dm_marketing.dim_geography(geography_key),

    CONSTRAINT fk_fact_device
        FOREIGN KEY (device_key)
        REFERENCES dm_marketing.dim_device(device_key),

    CONSTRAINT chk_fact_sent
        CHECK (emails_sent = 1),

    CONSTRAINT chk_fact_delivered
        CHECK (emails_delivered IN (0, 1)),

    CONSTRAINT chk_fact_opened
        CHECK (emails_opened IN (0, 1)),

    CONSTRAINT chk_fact_clicked
        CHECK (emails_clicked IN (0, 1)),

    CONSTRAINT chk_fact_converted
        CHECK (emails_converted IN (0, 1)),

    CONSTRAINT chk_fact_bounced
        CHECK (emails_bounced IN (0, 1)),

    CONSTRAINT chk_fact_unsubscribed
        CHECK (emails_unsubscribed IN (0, 1)),

    CONSTRAINT chk_fact_delivered_unsubscribes
        CHECK (
            delivered_unsubscribes IN (0, 1)
            AND delivered_unsubscribes <= emails_delivered
            AND delivered_unsubscribes <= emails_unsubscribed
        ),

    CONSTRAINT chk_fact_delivery
        CHECK (
            emails_delivered + emails_bounced = emails_sent
        ),

    CONSTRAINT chk_fact_funnel
        CHECK (
            emails_converted <= emails_clicked
            AND emails_clicked <= emails_opened
            AND emails_opened <= emails_delivered
        )

);


TRUNCATE TABLE dm_marketing.fct_email_campaign
RESTART IDENTITY;


WITH campaign_observations AS (

    SELECT
        raw_record_id,
        client_email,
        campaign_name,
        country,
        date_sent,

        CASE
            WHEN device_status = 'Not Applicable'
                THEN 'Not Applicable'

            WHEN device_status = 'Unknown'
                THEN 'Unknown'

            WHEN device_status = 'Observed'
                THEN device

            ELSE 'Invalid'
        END AS device_name,

        delivered,
        opened,
        clicked,
        conversion,
        bounced,
        unsubscribed,
        funnel_stage,
        is_exact_duplicate,
        is_repeated_candidate_key

    FROM gold.email_campaign_enriched

)

INSERT INTO dm_marketing.fct_email_campaign (
    raw_record_id,
    recipient_key,
    campaign_key,
    geography_key,
    device_key,
    date_sent,
    emails_sent,
    emails_delivered,
    emails_opened,
    emails_clicked,
    emails_converted,
    emails_bounced,
    emails_unsubscribed,
    delivered_unsubscribes,
    funnel_stage,
    is_exact_duplicate,
    is_repeated_candidate_key
)

SELECT
    e.raw_record_id,
    r.recipient_key,
    c.campaign_key,
    g.geography_key,
    dv.device_key,
    e.date_sent,

    1 AS emails_sent,

    CASE WHEN e.delivered THEN 1 ELSE 0 END,
    CASE WHEN e.opened THEN 1 ELSE 0 END,
    CASE WHEN e.clicked THEN 1 ELSE 0 END,
    CASE WHEN e.conversion THEN 1 ELSE 0 END,
    CASE WHEN e.bounced THEN 1 ELSE 0 END,
    CASE WHEN e.unsubscribed THEN 1 ELSE 0 END,

    CASE
        WHEN e.unsubscribed AND e.delivered
            THEN 1
        ELSE 0
    END,

    e.funnel_stage,
    e.is_exact_duplicate,
    e.is_repeated_candidate_key

FROM campaign_observations e

JOIN dm_marketing.dim_recipient r
    ON e.client_email = r.client_email

JOIN dm_marketing.dim_campaign c
    ON e.campaign_name = c.campaign_name

JOIN dm_marketing.dim_geography g
    ON e.country = g.country

JOIN dm_marketing.dim_device dv
    ON e.device_name = dv.device_name

ORDER BY e.raw_record_id;


CREATE INDEX IF NOT EXISTS idx_fact_recipient
ON dm_marketing.fct_email_campaign(recipient_key);

CREATE INDEX IF NOT EXISTS idx_fact_campaign
ON dm_marketing.fct_email_campaign(campaign_key);

CREATE INDEX IF NOT EXISTS idx_fact_geography
ON dm_marketing.fct_email_campaign(geography_key);

CREATE INDEX IF NOT EXISTS idx_fact_device
ON dm_marketing.fct_email_campaign(device_key);

CREATE INDEX IF NOT EXISTS idx_fact_date_sent
ON dm_marketing.fct_email_campaign(date_sent);
