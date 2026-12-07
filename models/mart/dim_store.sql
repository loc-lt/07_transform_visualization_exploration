SELECT
    store_key
    , store_id
    , store_host
    , store_country_code
    , store_country_name
FROM {{ ref('int_store') }}
