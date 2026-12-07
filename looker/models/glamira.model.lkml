connection: "bigquery_glamira"

include: "/views/sales.view.lkml"

explore: sales {
  from: fact_sales_order_detail
  label: "Sales order detail"
  description: "One row per checkout line. Always filter currency before reading revenue."

  join: dim_date {
    type: left_outer
    sql_on: ${sales.date_key} = ${dim_date.date_key} ;;
    relationship: many_to_one
  }

  join: dim_product {
    type: left_outer
    sql_on: ${sales.product_key} = ${dim_product.product_key} ;;
    relationship: many_to_one
  }

  join: dim_customer {
    type: left_outer
    sql_on: ${sales.customer_key} = ${dim_customer.customer_key} ;;
    relationship: many_to_one
  }

  join: dim_location {
    type: left_outer
    sql_on: ${sales.location_key} = ${dim_location.location_key} ;;
    relationship: many_to_one
  }

  join: dim_store {
    type: left_outer
    sql_on: ${sales.store_key} = ${dim_store.store_key} ;;
    relationship: many_to_one
  }

  join: dim_device {
    type: left_outer
    sql_on: ${sales.device_key} = ${dim_device.device_key} ;;
    relationship: many_to_one
  }

  join: dim_currency {
    type: left_outer
    sql_on: ${sales.currency_key} = ${dim_currency.currency_key} ;;
    relationship: many_to_one
  }
}
