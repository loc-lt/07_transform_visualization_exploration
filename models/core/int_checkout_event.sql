SELECT
    event_id
    , order_id
    , order_at
    , order_date
    , customer_id
    , device_id
    , is_guest
    , email_hash
    , store_id
    , store_host
    , geo_status
    , country_code
    , country_name
    , region_name
    , city_name
    , device_type
    , os_name
    , browser_name
    , cart_products
    , TO_HEX(SHA256(CAST(TO_JSON_STRING(cart_products) AS BYTES))) AS cart_fingerprint
FROM {{ ref('stg_checkout_success') }}
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_id, TO_JSON_STRING(cart_products)
    ORDER BY order_at, event_id
) = 1
