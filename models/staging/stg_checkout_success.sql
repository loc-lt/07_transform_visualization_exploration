SELECT
    events.event_id
    , events.order_id
    , events.order_at
    , events.order_date
    , events.customer_id
    , events.device_id
    , events.customer_id IS NULL AS is_guest
    , events.email_hash
    , events.store_id
    , events.store_host
    , geo.status AS geo_status
    , IF(geo.status = 'ok', geo.country_code, NULL) AS country_code
    , IF(geo.status = 'ok', geo.country_name, NULL) AS country_name
    , IF(geo.status = 'ok', geo.region, NULL) AS region_name
    , IF(geo.status = 'ok', geo.city, NULL) AS city_name
    , events.device_type
    , events.os_name
    , events.browser_name
    , events.cart_products
FROM (
    SELECT
        _id AS event_id
        , order_id
        , TIMESTAMP_SECONDS(time_stamp) AS order_at
        , DATE(TIMESTAMP_SECONDS(time_stamp)) AS order_date
        , NULLIF(user_id_db, '') AS customer_id
        , NULLIF(device_id, '') AS device_id
        , TO_HEX(SHA256(CAST(NULLIF(TRIM(email_address), '') AS BYTES))) AS email_hash
        , NULLIF(store_id, '') AS store_id
        , REGEXP_EXTRACT(current_url, r'https?://([^/]+)') AS store_host
        , ip
        , {{ device_type('user_agent') }} AS device_type
        , {{ os_name('user_agent') }} AS os_name
        , {{ browser_name('user_agent') }} AS browser_name
        , cart_products
    FROM {{ source('raw', 'glamira_raw') }}
    WHERE collection = 'checkout_success'
) AS events
LEFT JOIN (
    SELECT
        _id AS ip
        , status
        , country_code
        , country_name
        , region
        , city
    FROM {{ source('raw', 'ip_geo') }}
) AS geo
    ON events.ip = geo.ip
