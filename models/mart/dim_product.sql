WITH product_ids AS (
    SELECT product_id
    FROM {{ ref('stg_products') }}

    UNION DISTINCT

    SELECT product_id
    FROM {{ ref('int_checkout_line') }}
    WHERE product_id IS NOT NULL
)

SELECT
    FARM_FINGERPRINT(product_ids.product_id) AS product_key
    , product_ids.product_id
    , COALESCE(catalog.product_name, 'Unknown product') AS product_name
    , catalog.category_name
    , catalog.product_type
    , catalog.collection_name
    , catalog.gender_name
    , catalog.attribute_set_name
    , catalog.product_code
    , catalog.catalog_price_amount
    , catalog.catalog_currency_code
    , catalog.image_url
    , catalog.product_url
    , catalog.product_id IS NOT NULL AS is_in_catalog
    , COALESCE(catalog.is_not_found, FALSE) AS is_not_found
FROM product_ids
LEFT JOIN {{ ref('stg_products') }} AS catalog
    ON product_ids.product_id = catalog.product_id

UNION ALL

SELECT
    CAST(-1 AS INT64) AS product_key
    , CAST(NULL AS STRING) AS product_id
    , 'Unknown product' AS product_name
    , CAST(NULL AS STRING) AS category_name
    , CAST(NULL AS STRING) AS product_type
    , CAST(NULL AS STRING) AS collection_name
    , CAST(NULL AS STRING) AS gender_name
    , CAST(NULL AS STRING) AS attribute_set_name
    , CAST(NULL AS STRING) AS product_code
    , CAST(NULL AS NUMERIC) AS catalog_price_amount
    , CAST(NULL AS STRING) AS catalog_currency_code
    , CAST(NULL AS STRING) AS image_url
    , CAST(NULL AS STRING) AS product_url
    , FALSE AS is_in_catalog
    , FALSE AS is_not_found
