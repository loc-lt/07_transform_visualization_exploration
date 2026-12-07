WITH bounds AS (
    SELECT
        MIN(order_date) AS start_date
        , MAX(order_date) AS end_date
    FROM {{ ref('int_checkout_line') }}
)

SELECT
    CAST(FORMAT_DATE('%Y%m%d', date_day) AS INT64) AS date_key
    , date_day
    , EXTRACT(YEAR FROM date_day) AS year_number
    , EXTRACT(QUARTER FROM date_day) AS quarter_number
    , EXTRACT(MONTH FROM date_day) AS month_number
    , FORMAT_DATE('%B', date_day) AS month_name
    , EXTRACT(ISOWEEK FROM date_day) AS iso_week_number
    , EXTRACT(DAYOFWEEK FROM date_day) AS day_of_week_number
    , FORMAT_DATE('%A', date_day) AS day_name
    , EXTRACT(DAYOFWEEK FROM date_day) IN (1, 7) AS is_weekend
FROM bounds
, UNNEST(GENERATE_DATE_ARRAY(start_date, end_date)) AS date_day
