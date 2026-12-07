SELECT
    order_line_key
    , order_qty
    , unit_price
    , sales_amount
FROM {{ ref('fact_sales_order_detail') }}
WHERE order_qty <= 0
    OR unit_price < 0
    OR (
        unit_price IS NULL
        AND (sales_amount IS NOT NULL OR NOT is_price_missing)
    )
    OR (
        unit_price IS NOT NULL
        AND (
            sales_amount != unit_price * order_qty
            OR sales_amount < 0
        )
    )
