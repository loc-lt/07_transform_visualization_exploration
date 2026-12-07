WITH lines AS (
    SELECT
        events.event_id
        , events.order_id
        , events.order_at
        , events.order_date
        , events.customer_id
        , events.device_id
        , events.is_guest
        , events.email_hash
        , events.geo_status
        , events.country_code
        , events.country_name
        , events.region_name
        , events.city_name
        , events.device_type
        , events.os_name
        , events.browser_name
        , events.cart_fingerprint
        , stores.store_key
        , events.store_id
        , stores.store_country_code
        , line_offset + 1 AS order_line_number
        , JSON_VALUE(line, '$.product_id') AS product_id
        , SAFE_CAST(JSON_VALUE(line, '$.amount') AS INT64) AS order_qty
        , {{ parse_money("JSON_VALUE(line, '$.price')") }} AS unit_price
        , CASE
            WHEN JSON_VALUE(line, '$.currency') IS NULL
                OR JSON_VALUE(line, '$.currency') = ''
                THEN '__BLANK__'
            ELSE JSON_VALUE(line, '$.currency')
        END AS currency_symbol_key
        , (
            SELECT STRING_AGG(
                JSON_VALUE(opt, '$.value_label')
                , ' / '
                ORDER BY opt_offset
            )
            FROM UNNEST(JSON_QUERY_ARRAY(line, '$.option')) AS opt WITH OFFSET AS opt_offset
        ) AS option_description
    FROM {{ ref('int_checkout_event') }} AS events
    LEFT JOIN {{ ref('int_store') }} AS stores
        ON events.store_id = stores.store_id
    , UNNEST(JSON_QUERY_ARRAY(events.cart_products)) AS line WITH OFFSET AS line_offset
)

, priced AS (
    SELECT
        lines.event_id
        , lines.order_id
        , lines.order_at
        , lines.order_date
        , lines.customer_id
        , lines.device_id
        , lines.is_guest
        , lines.email_hash
        , lines.country_code
        , lines.country_name
        , lines.region_name
        , lines.city_name
        , lines.device_type
        , lines.os_name
        , lines.browser_name
        , lines.cart_fingerprint
        , lines.store_key
        , lines.store_id
        , lines.order_line_number
        , lines.product_id
        , lines.order_qty
        , lines.unit_price
        , lines.option_description
        , COALESCE(rules.currency_code, 'UNKNOWN') AS currency_code
        , rules.currency_name
        , rules.display_symbol AS currency_symbol
    FROM lines
    LEFT JOIN {{ ref('currency_rule') }} AS rules
        ON rules.currency_symbol = lines.currency_symbol_key
        AND (
            rules.store_country_code = '__ANY__'
            OR rules.store_country_code = lines.store_country_code
        )
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY lines.event_id, lines.order_line_number
        ORDER BY
            IF(rules.store_country_code = '__ANY__', 1, 0)
            , rules.currency_code
    ) = 1
)

SELECT
    FARM_FINGERPRINT(event_id || '-' || CAST(order_line_number AS STRING)) AS order_line_key
    , event_id AS source_event_id
    , order_id
    , order_line_number
    , order_at
    , order_date
    , CAST(FORMAT_DATE('%Y%m%d', order_date) AS INT64) AS date_key
    , CASE
        WHEN customer_id IS NOT NULL THEN 'user:' || customer_id
        WHEN device_id IS NOT NULL THEN 'guest:' || device_id
        ELSE NULL
    END AS customer_business_id
    , customer_id
    , COALESCE(is_guest, TRUE) AS is_guest
    , email_hash
    , CASE
        WHEN country_code IS NOT NULL
            THEN country_code || '|' || IFNULL(region_name, '') || '|' || IFNULL(city_name, '')
        ELSE NULL
    END AS location_business_id
    , country_code
    , country_name
    , region_name
    , city_name
    , COALESCE(store_key, -1) AS store_key
    , store_id
    , device_type || '|' || os_name || '|' || browser_name AS device_business_id
    , device_type
    , os_name
    , browser_name
    , currency_code
    , currency_symbol
    , currency_name
    , product_id
    , order_qty
    , unit_price
    , CAST(unit_price * order_qty AS NUMERIC) AS sales_amount
    , unit_price IS NULL AS is_price_missing
    , IFNULL(unit_price = 0, FALSE) AS is_zero_price
    , option_description
    , cart_fingerprint
FROM priced
