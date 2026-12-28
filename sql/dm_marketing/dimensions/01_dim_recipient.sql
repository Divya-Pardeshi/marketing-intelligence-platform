
CREATE TABLE IF NOT EXISTS dm_marketing.dim_recipient (

    recipient_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_email TEXT NOT NULL UNIQUE,
    client_segment TEXT NOT NULL

);


INSERT INTO dm_marketing.dim_recipient (
    client_email,
    client_segment
)

SELECT
    client_email,
    client_segment

FROM gold.recipient_engagement

ORDER BY client_email

ON CONFLICT (client_email)
DO UPDATE SET
    client_segment = EXCLUDED.client_segment;
