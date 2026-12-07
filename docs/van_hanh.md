# Vận hành Project 07

Chạy từ thư mục `project07_submittion`. Project GCP là `glamira-p05-loclt`, location `asia-southeast1`. Dataset nguồn là `raw`. dbt tạo thêm `staging`, `core`, `mart`.

---

## 1. Yêu cầu nào được trả bằng lệnh nào

| `p07.md` | Lệnh hoặc file | Xong khi |
|---|---|---|
| Cài dbt, nối BigQuery, khung project | `uv sync`, `profiles.yml`, `dbt debug` | Dòng `Connection test: OK connection ok` |
| Fact `fact_sales_order_detail` từ `checkout_success` | `models/mart/fact_sales_order_detail.sql` | Bảng `mart.fact_sales_order_detail` có 35.019 dòng |
| Dimension who / what / where / when / how | `models/mart/dim_*.sql` | Test relationship của fact đều PASS |
| Quy ước tên `dim_`, `fact_`, khóa `_key` | `dbt_project.yml` schema `mart` | Đúng tên dataset và cột |
| Test chất lượng | `uv run dbt build --profiles-dir .` | `ERROR=0` |
| Che PII | hash trong `stg_checkout_success`, test `assert_no_pii_columns` | Không có cột email / ip / user_agent ở ba dataset mới |
| Dashboard doanh thu, địa lý, thời gian, sản phẩm | SQL ở mục 6, LookML ở `looker/` | Bốn câu trả lời được, lọc một currency |
| Mô tả model | `models/mart/_mart.yml`, `persist_docs` | Cột trên BigQuery có description |

---

## 2. Tên cố định

| Thứ | Giá trị |
|---|---|
| Project | `glamira-p05-loclt` |
| Location | `asia-southeast1` |
| Nguồn | `raw.glamira_raw`, `raw.products`, `raw.ip_geo` |
| Profile dbt | `glamira`, target `dev` |
| Dataset dbt | `staging`, `core`, `mart` |
| Fact | `mart.fact_sales_order_detail` |
| LookML connection | `bigquery_glamira` (đổi thành tên connection thật nếu có Looker) |
| Explore | `sales` |

Máy chạy dbt cần `gcloud auth login` và Application Default Credentials. Lần này ADC được tạo từ phiên `gcloud` đang đăng nhập (`lethanhloc14122000@gmail.com`), file `~/.config/gcloud/application_default_credentials.json`. File đó không nằm trong repo.

---

## 3. Cài và kiểm tra nối

```bash
cd project07_submittion
uv sync
uv run dbt debug --profiles-dir .
```

`dbt debug` phải kết thúc bằng `All checks passed!`. Nếu `Connection test` fail với lỗi ADC, đăng nhập lại:

```bash
gcloud auth application-default login
```

Không đổi `profiles.yml` sang service-account key. Project này không tạo key JSON.

---

## 4. Build

```bash
uv run dbt build --profiles-dir .
```

Lệnh này seed hai bảng map, tạo view, tạo table, rồi chạy test. Lần 2026-12-06:

```text
Done. PASS=79 WARN=0 ERROR=0 SKIP=0 TOTAL=79
```

Chạy lại an toàn. Mart là table, dbt tạo lại bằng `CREATE OR REPLACE`. Không append. Không có `LOAD_SALT` kiểu Project 06, vì đây không phải load job từ GCS.

Chỉ build lại mart sau khi sửa dimension:

```bash
uv run dbt build --profiles-dir . --select mart
```

`--select mart` không chạy test của staging. Muốn chắc thì bỏ `--select`.

Mô tả cột được ghi lên BigQuery (`persist_docs`). Xem trên console ở tab Schema của từng bảng `mart`.

---

## 5. Số phải thấy

```sql
SELECT COUNT(*) AS fact_lines
FROM `glamira-p05-loclt.mart.fact_sales_order_detail`;
```

| Kiểm tra | Số |
|---|---:|
| Event nguồn | 26.079 |
| Event sau khi gộp giỏ trùng | 26.045 |
| Đơn trên fact | 26.031 |
| Dòng fact | 35.019 |
| Dòng thiếu giá | 1 |
| Dòng giá 0 | 6.015 |
| Dòng không có trong catalog | 6.001 |
| Product id bán nhưng không có trong catalog | 100 |
| Dòng không tra được nước | 312 |
| Khách (không kể dòng unknown) | 24.049 |
| Trong đó guest | 8.950 |
| Mã tiền | 40 |
| Ngày | 2020-04-01 → 2020-06-04 |

EUR, dùng làm mốc dashboard: 12.477 đơn, doanh thu 11.056.681,32.

Nếu `fact_lines` khác 35.019 thì raw đã đổi, hoặc logic gộp retry bị sửa. Đừng cập nhật số trong file này trước khi `dbt build` xanh lại.

---

## 6. Bốn câu dashboard

Mọi câu tiền đều lọc một `currency_code`. Đơn vị hàng (`order_qty`) thì so được giữa các tiền.

### Doanh thu theo tiền

```sql
SELECT
    fact.currency_code
    , currency.currency_symbol
    , COUNT(DISTINCT fact.order_id) AS orders
    , SUM(fact.order_qty) AS units
    , ROUND(SUM(fact.sales_amount), 2) AS sales_amount
FROM `glamira-p05-loclt.mart.fact_sales_order_detail` AS fact
INNER JOIN `glamira-p05-loclt.mart.dim_currency` AS currency
    ON fact.currency_key = currency.currency_key
WHERE NOT fact.is_price_missing
GROUP BY
    fact.currency_code
    , currency.currency_symbol
ORDER BY
    orders DESC;
```

Đừng `ORDER BY sales_amount` nếu muốn biết cửa hàng nào bán nhiều. VND và HUF có số lớn vì mệnh giá, không phải vì nhiều đơn hơn EUR.

### Địa lý

Nước của người mua, không phải nước của cửa hàng:

```sql
SELECT
    location.country_name
    , COUNT(DISTINCT fact.order_id) AS orders
FROM `glamira-p05-loclt.mart.fact_sales_order_detail` AS fact
INNER JOIN `glamira-p05-loclt.mart.dim_location` AS location
    ON fact.location_key = location.location_key
WHERE fact.currency_code = 'EUR'
GROUP BY
    location.country_name
ORDER BY
    orders DESC;
```

Nước của cửa hàng dùng `dim_store.store_country_name` thay cho `dim_location`. Hai cột trả lời hai câu khác nhau. Đức đứng đầu theo IP người mua (4.901 đơn, mọi tiền).

### Thời gian

```sql
SELECT
    date.date_day
    , COUNT(DISTINCT fact.order_id) AS orders
    , ROUND(SUM(fact.sales_amount), 2) AS sales_amount
FROM `glamira-p05-loclt.mart.fact_sales_order_detail` AS fact
INNER JOIN `glamira-p05-loclt.mart.dim_date` AS date
    ON fact.date_key = date.date_key
WHERE fact.currency_code = 'EUR'
GROUP BY
    date.date_day
ORDER BY
    date.date_day;
```

### Sản phẩm

```sql
SELECT
    product.product_name
    , product.category_name
    , SUM(fact.order_qty) AS units
    , ROUND(SUM(fact.sales_amount), 2) AS sales_amount
FROM `glamira-p05-loclt.mart.fact_sales_order_detail` AS fact
INNER JOIN `glamira-p05-loclt.mart.dim_product` AS product
    ON fact.product_key = product.product_key
WHERE fact.currency_code = 'EUR'
    AND NOT fact.is_price_missing
GROUP BY
    product.product_name
    , product.category_name
ORDER BY
    sales_amount DESC
LIMIT 20;
```

---

## 7. Looker và Looker Studio

Project GCP này không có instance Looker Core, nên explore không deploy được lên looker.com từ đây. LookML vẫn nằm trong repo để nộp và để nối sau:

| File | Vai trò |
|---|---|
| `looker/models/glamira.model.lkml` | Connection `bigquery_glamira`, explore `sales` |
| `looker/views/sales.view.lkml` | Fact, bảy dimension, measure |
| `looker/dashboards/sales_overview.dashboard.lookml` | Đơn, doanh thu, tuần, nước, sản phẩm, thiết bị. Filter mặc định EUR |

Khi có Looker:

1. Tạo connection BigQuery tên `bigquery_glamira` vào project `glamira-p05-loclt`. Nếu đặt tên khác, sửa dòng `connection:` trong model.
2. Trỏ project LookML vào thư mục `looker/` (hoặc đưa ba file vào repo LookML đang có).
3. Validate explore `sales`. Dashboard `sales_overview` nghe filter Currency.

Looker Studio, nếu muốn biểu đồ chạy ngay trên trình duyệt:

1. Vào Looker Studio, tạo report, data source BigQuery, project `glamira-p05-loclt`, bảng `mart.fact_sales_order_detail`.
2. Thêm các bảng dimension và join đúng khóa (`date_key`, `product_key`, `location_key`, `currency_key`, `device_key`).
3. Thêm filter `currency_code` = EUR.
4. Bốn biểu đồ tương ứng bốn câu SQL ở mục 6. Scorecard doanh thu dùng `SUM(sales_amount)`. Không bỏ filter tiền.

Không cấp data source của Looker Studio vào `raw`. Email còn nằm ở đó.

---

## 8. Khi lệch

**`dbt debug` không nối được.** ADC hết hạn hoặc chưa có. Chạy `gcloud auth application-default login`. `profiles.yml` dùng `method: oauth`, không nhúng token.

**Test `assert_currency_resolved` fail.** Một ký hiệu tiền mới không có trong `seeds/currency_rule.csv`. Xem ký hiệu:

```sql
SELECT
    JSON_VALUE(line, '$.currency') AS symbol
    , COUNT(*) AS lines
FROM `glamira-p05-loclt.raw.glamira_raw` AS events
, UNNEST(JSON_QUERY_ARRAY(events.cart_products)) AS line
WHERE events.collection = 'checkout_success'
GROUP BY
    symbol
ORDER BY
    lines DESC;
```

Thêm dòng vào seed. `__ANY__` nghĩa là mọi cửa hàng. `__BLANK__` là ký hiệu rỗng, và dòng đó phải kèm mã nước cửa hàng. Seed xong thì `dbt build` lại.

**Test `assert_sales_amount` fail.** Parser giá đọc sai một dạng chuỗi mới. Macro là `macros/parse_money.sql`. Dạng đã xử lý: `3.904,00`, `339.00`, `1'321.00`, `61٫00`.

**Test `assert_no_pii_columns` fail.** Một model vừa select `email_address`, `ip` hoặc `user_agent` ra cột. Bỏ cột đó. Hash email chỉ được tồn tại dưới tên `email_hash`.

**Test relationship fail.** Một khóa trên fact không có trong dimension, thường vì quên dòng `-1` hoặc `FARM_FINGERPRINT` tính hai lần khác nhau. Khóa phải tính từ cùng một chuỗi nghiệp vụ.

**Doanh thu cao bất thường.** Đang cộng nhiều currency, hoặc đang đếm event raw chưa qua `int_checkout_event`. Fact đã bỏ retry cùng giỏ. Đừng `SUM` trên `raw.glamira_raw`.

**Dataset mới nằm ở US.** Profile thiếu `location: asia-southeast1`. Xóa dataset tạo nhầm rồi build lại. Không xóa dataset `raw`.

---

## 9. Cái không đụng

- Dataset `raw` và bucket GCS. Project 07 chỉ đọc.
- VM `glamira-mongo`. Vẫn tắt. Warehouse không cần Mongo.
- `LOAD_SALT` và Cloud Function của Project 06. Chúng nạp raw. Warehouse đọc raw sau khi hàm đó đã chạy xong.
