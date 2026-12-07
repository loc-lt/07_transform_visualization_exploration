SELECT
    lines.order_line_key
    , lines.order_id
    , lines.order_line_number
    , lines.date_key
    , COALESCE(customers.customer_key, -1) AS customer_key
    , COALESCE(products.product_key, -1) AS product_key
    , COALESCE(locations.location_key, -1) AS location_key
    , COALESCE(stores.store_key, -1) AS store_key
    , devices.device_key
    , currencies.currency_key
    , lines.order_qty
    , lines.unit_price
    , lines.sales_amount
    , lines.is_price_missing
    , lines.is_zero_price
    , lines.option_description
    , lines.order_at
    , lines.order_date
    , lines.currency_code
    , lines.source_event_id
FROM {{ ref('int_checkout_line') }} AS lines
LEFT JOIN {{ ref('dim_customer') }} AS customers
    ON customers.customer_key = FARM_FINGERPRINT(lines.customer_business_id)
LEFT JOIN {{ ref('dim_product') }} AS products
    ON lines.product_id = products.product_id
LEFT JOIN {{ ref('dim_location') }} AS locations
    ON locations.location_key = FARM_FINGERPRINT(lines.location_business_id)
LEFT JOIN {{ ref('dim_store') }} AS stores
    ON lines.store_id = stores.store_id
LEFT JOIN {{ ref('dim_device') }} AS devices
    ON devices.device_key = FARM_FINGERPRINT(lines.device_business_id)
LEFT JOIN {{ ref('dim_currency') }} AS currencies
    ON lines.currency_code = currencies.currency_code
LEFT JOIN {{ ref('dim_date') }} AS dates
    ON lines.date_key = dates.date_key
