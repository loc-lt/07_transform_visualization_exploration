SELECT
    lines.order_line_key
FROM {{ ref('int_checkout_line') }} AS lines
LEFT JOIN {{ ref('fact_sales_order_detail') }} AS fact
    ON lines.order_line_key = fact.order_line_key
WHERE fact.order_line_key IS NULL
