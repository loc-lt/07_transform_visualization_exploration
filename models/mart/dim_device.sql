SELECT
    FARM_FINGERPRINT(device_business_id) AS device_key
    , MIN(device_type) AS device_type
    , MIN(os_name) AS os_name
    , MIN(browser_name) AS browser_name
FROM {{ ref('int_checkout_line') }}
GROUP BY
    device_business_id
