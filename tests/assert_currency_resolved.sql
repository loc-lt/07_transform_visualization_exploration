SELECT
    order_line_key
    , currency_code
FROM {{ ref('fact_sales_order_detail') }}
WHERE currency_code IS NULL
    OR currency_code = 'UNKNOWN'
