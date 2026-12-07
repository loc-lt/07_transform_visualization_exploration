view: fact_sales_order_detail {
  sql_table_name: `glamira-p05-loclt.mart.fact_sales_order_detail` ;;

  dimension: order_line_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.order_line_key ;;
  }

  dimension: date_key {
    hidden: yes
    type: number
    sql: ${TABLE}.date_key ;;
  }

  dimension: customer_key {
    hidden: yes
    type: number
    sql: ${TABLE}.customer_key ;;
  }

  dimension: product_key {
    hidden: yes
    type: number
    sql: ${TABLE}.product_key ;;
  }

  dimension: location_key {
    hidden: yes
    type: number
    sql: ${TABLE}.location_key ;;
  }

  dimension: store_key {
    hidden: yes
    type: number
    sql: ${TABLE}.store_key ;;
  }

  dimension: device_key {
    hidden: yes
    type: number
    sql: ${TABLE}.device_key ;;
  }

  dimension: currency_key {
    hidden: yes
    type: number
    sql: ${TABLE}.currency_key ;;
  }

  dimension: order_id {
    type: string
    sql: ${TABLE}.order_id ;;
  }

  dimension: order_line_number {
    type: number
    sql: ${TABLE}.order_line_number ;;
  }

  dimension_group: order {
    type: time
    timeframes: [raw, date, week, month]
    sql: ${TABLE}.order_at ;;
  }

  dimension: currency_code {
    type: string
    sql: ${TABLE}.currency_code ;;
    description: "Filter on this before summing sales_amount. Currencies are not converted."
  }

  dimension: is_zero_price {
    type: yesno
    sql: ${TABLE}.is_zero_price ;;
  }

  dimension: is_price_missing {
    type: yesno
    sql: ${TABLE}.is_price_missing ;;
  }

  dimension: option_description {
    type: string
    sql: ${TABLE}.option_description ;;
  }

  measure: line_count {
    type: count
  }

  measure: order_count {
    type: count_distinct
    sql: ${order_id} ;;
  }

  measure: total_order_qty {
    type: sum
    sql: ${TABLE}.order_qty ;;
  }

  measure: total_sales_amount {
    type: sum
    sql: ${TABLE}.sales_amount ;;
    value_format: "#,##0.00"
    description: "Sum only inside one currency_code."
  }
}

view: dim_date {
  sql_table_name: `glamira-p05-loclt.mart.dim_date` ;;

  dimension: date_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.date_key ;;
  }

  dimension: date_day {
    type: date
    sql: ${TABLE}.date_day ;;
  }

  dimension: month_name {
    type: string
    sql: ${TABLE}.month_name ;;
  }

  dimension: is_weekend {
    type: yesno
    sql: ${TABLE}.is_weekend ;;
  }
}

view: dim_product {
  sql_table_name: `glamira-p05-loclt.mart.dim_product` ;;

  dimension: product_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.product_key ;;
  }

  dimension: product_id {
    type: string
    sql: ${TABLE}.product_id ;;
  }

  dimension: product_name {
    type: string
    sql: ${TABLE}.product_name ;;
  }

  dimension: category_name {
    type: string
    sql: ${TABLE}.category_name ;;
  }

  dimension: collection_name {
    type: string
    sql: ${TABLE}.collection_name ;;
    description: "Design collection, for example halo. Not an event type."
  }

  dimension: is_in_catalog {
    type: yesno
    sql: ${TABLE}.is_in_catalog ;;
  }
}

view: dim_customer {
  sql_table_name: `glamira-p05-loclt.mart.dim_customer` ;;

  dimension: customer_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.customer_key ;;
  }

  dimension: customer_id {
    type: string
    sql: ${TABLE}.customer_id ;;
  }

  dimension: is_guest {
    type: yesno
    sql: ${TABLE}.is_guest ;;
  }

  dimension: has_email {
    type: yesno
    sql: ${TABLE}.has_email ;;
  }
}

view: dim_location {
  sql_table_name: `glamira-p05-loclt.mart.dim_location` ;;

  dimension: location_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.location_key ;;
  }

  dimension: country_code {
    type: string
    map_layer_name: countries
    sql: ${TABLE}.country_code ;;
  }

  dimension: country_name {
    type: string
    sql: ${TABLE}.country_name ;;
  }

  dimension: region_name {
    type: string
    sql: ${TABLE}.region_name ;;
  }

  dimension: city_name {
    type: string
    sql: ${TABLE}.city_name ;;
  }
}

view: dim_store {
  sql_table_name: `glamira-p05-loclt.mart.dim_store` ;;

  dimension: store_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.store_key ;;
  }

  dimension: store_id {
    type: string
    sql: ${TABLE}.store_id ;;
  }

  dimension: store_host {
    type: string
    sql: ${TABLE}.store_host ;;
  }

  dimension: store_country_name {
    type: string
    sql: ${TABLE}.store_country_name ;;
  }
}

view: dim_device {
  sql_table_name: `glamira-p05-loclt.mart.dim_device` ;;

  dimension: device_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.device_key ;;
  }

  dimension: device_type {
    type: string
    sql: ${TABLE}.device_type ;;
  }

  dimension: os_name {
    type: string
    sql: ${TABLE}.os_name ;;
  }

  dimension: browser_name {
    type: string
    sql: ${TABLE}.browser_name ;;
  }
}

view: dim_currency {
  sql_table_name: `glamira-p05-loclt.mart.dim_currency` ;;

  dimension: currency_key {
    primary_key: yes
    type: number
    sql: ${TABLE}.currency_key ;;
  }

  dimension: currency_code {
    type: string
    sql: ${TABLE}.currency_code ;;
  }

  dimension: currency_name {
    type: string
    sql: ${TABLE}.currency_name ;;
  }

  dimension: currency_symbol {
    type: string
    sql: ${TABLE}.currency_symbol ;;
  }
}
