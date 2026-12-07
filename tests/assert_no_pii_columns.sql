-- depends_on: {{ ref('stg_checkout_success') }}
-- depends_on: {{ ref('stg_products') }}
-- depends_on: {{ ref('int_checkout_line') }}
-- depends_on: {{ ref('fact_sales_order_detail') }}

WITH columns AS (
    SELECT
        'staging' AS table_schema
        , table_name
        , column_name
    FROM `glamira-p05-loclt.staging.INFORMATION_SCHEMA.COLUMNS`

    UNION ALL

    SELECT
        'core' AS table_schema
        , table_name
        , column_name
    FROM `glamira-p05-loclt.core.INFORMATION_SCHEMA.COLUMNS`

    UNION ALL

    SELECT
        'mart' AS table_schema
        , table_name
        , column_name
    FROM `glamira-p05-loclt.mart.INFORMATION_SCHEMA.COLUMNS`
)

SELECT
    table_schema
    , table_name
    , column_name
FROM columns
WHERE REGEXP_CONTAINS(LOWER(column_name), r'(^email_address$|^email$|^ip$|user_agent)')
