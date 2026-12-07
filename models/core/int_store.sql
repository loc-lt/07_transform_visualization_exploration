WITH host_counts AS (
    SELECT
        store_id
        , store_host
        , COUNT(*) AS event_count
    FROM {{ ref('stg_checkout_success') }}
    WHERE store_id IS NOT NULL
        AND store_host IS NOT NULL
    GROUP BY
        store_id
        , store_host
)

, canonical AS (
    SELECT
        store_id
        , store_host
    FROM host_counts
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY store_id
        ORDER BY event_count DESC, store_host
    ) = 1
)

, located AS (
    SELECT
        canonical.store_id
        , canonical.store_host
        , countries.country_code
        , countries.country_name
    FROM canonical
    LEFT JOIN {{ ref('host_country') }} AS countries
        ON ENDS_WITH(canonical.store_host, countries.host_suffix)
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY canonical.store_id
        ORDER BY LENGTH(countries.host_suffix) DESC
    ) = 1
)

SELECT
    FARM_FINGERPRINT(store_id) AS store_key
    , store_id
    , store_host
    , country_code AS store_country_code
    , country_name AS store_country_name
FROM located

UNION ALL

SELECT
    CAST(-1 AS INT64) AS store_key
    , CAST(NULL AS STRING) AS store_id
    , CAST(NULL AS STRING) AS store_host
    , CAST(NULL AS STRING) AS store_country_code
    , CAST(NULL AS STRING) AS store_country_name
