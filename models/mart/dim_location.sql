SELECT
    FARM_FINGERPRINT(location_business_id) AS location_key
    , MIN(country_code) AS country_code
    , MIN(country_name) AS country_name
    , MIN(region_name) AS region_name
    , MIN(city_name) AS city_name
FROM {{ ref('int_checkout_line') }}
WHERE location_business_id IS NOT NULL
GROUP BY
    location_business_id

UNION ALL

SELECT
    CAST(-1 AS INT64) AS location_key
    , CAST(NULL AS STRING) AS country_code
    , 'Unknown' AS country_name
    , CAST(NULL AS STRING) AS region_name
    , CAST(NULL AS STRING) AS city_name
