SELECT
    _id AS product_id
    , name AS product_name
    , category AS category_name
    , product_type
    , collection AS collection_name
    , gender AS gender_name
    , attribute_set AS attribute_set_name
    , sku AS product_code
    , {{ parse_money('price') }} AS catalog_price_amount
    , NULLIF(currency, '') AS catalog_currency_code
    , image_url
    , source_url AS product_url
    , COALESCE(not_found, FALSE) AS is_not_found
FROM {{ source('raw', 'products') }}
WHERE _id IS NOT NULL
