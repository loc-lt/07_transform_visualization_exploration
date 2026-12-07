- dashboard: sales_overview
  title: Glamira sales
  layout: newspaper
  description: >
    Revenue, place, time and product for checkout_success.
    The currency filter defaults to EUR because amounts are not converted.
  filters:
  - name: Currency
    title: Currency
    type: field_filter
    default_value: EUR
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
    model: glamira
    explore: sales
    listens_to_filters: []
    field: sales.currency_code
  elements:
  - title: Orders
    name: orders
    model: glamira
    explore: sales
    type: single_value
    fields: [sales.order_count]
    listen:
      Currency: sales.currency_code
    row: 0
    col: 0
    width: 6
    height: 3
  - title: Revenue
    name: revenue
    model: glamira
    explore: sales
    type: single_value
    fields: [sales.total_sales_amount]
    listen:
      Currency: sales.currency_code
    row: 0
    col: 6
    width: 6
    height: 3
  - title: Units
    name: units
    model: glamira
    explore: sales
    type: single_value
    fields: [sales.total_order_qty]
    listen:
      Currency: sales.currency_code
    row: 0
    col: 12
    width: 6
    height: 3
  - title: Orders by week
    name: orders_by_week
    model: glamira
    explore: sales
    type: looker_column
    fields: [sales.order_week, sales.order_count]
    listen:
      Currency: sales.currency_code
    row: 3
    col: 0
    width: 12
    height: 6
  - title: Orders by customer country
    name: orders_by_country
    model: glamira
    explore: sales
    type: looker_bar
    fields: [dim_location.country_name, sales.order_count]
    sorts: [sales.order_count desc]
    limit: 15
    listen:
      Currency: sales.currency_code
    row: 3
    col: 12
    width: 12
    height: 6
  - title: Product revenue
    name: product_revenue
    model: glamira
    explore: sales
    type: looker_bar
    fields: [dim_product.product_name, sales.total_sales_amount]
    sorts: [sales.total_sales_amount desc]
    limit: 15
    listen:
      Currency: sales.currency_code
    row: 9
    col: 0
    width: 12
    height: 6
  - title: Orders by device
    name: orders_by_device
    model: glamira
    explore: sales
    type: looker_pie
    fields: [dim_device.device_type, sales.order_count]
    listen:
      Currency: sales.currency_code
    row: 9
    col: 12
    width: 12
    height: 6
