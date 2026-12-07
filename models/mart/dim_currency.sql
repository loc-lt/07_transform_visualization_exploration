SELECT
    FARM_FINGERPRINT(currency_code) AS currency_key
    , currency_code
    , MIN(currency_name) AS currency_name
    , MIN(currency_symbol) AS currency_symbol
FROM {{ ref('int_checkout_line') }}
GROUP BY
    currency_code
