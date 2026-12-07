SELECT
    order_id
    , cart_fingerprint
    , COUNT(*) AS events
FROM {{ ref('int_checkout_event') }}
GROUP BY
    order_id
    , cart_fingerprint
HAVING COUNT(*) > 1
