SELECT
    FARM_FINGERPRINT(customer_business_id) AS customer_key
    , ANY_VALUE(customer_id) AS customer_id
    , LOGICAL_AND(is_guest) AS is_guest
    , LOGICAL_OR(email_hash IS NOT NULL) AS has_email
    , MIN(email_hash) AS email_hash
FROM {{ ref('int_checkout_line') }}
WHERE customer_business_id IS NOT NULL
GROUP BY
    customer_business_id

UNION ALL

SELECT
    CAST(-1 AS INT64) AS customer_key
    , CAST(NULL AS STRING) AS customer_id
    , TRUE AS is_guest
    , FALSE AS has_email
    , CAST(NULL AS STRING) AS email_hash
