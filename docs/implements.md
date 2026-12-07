# Từng file Project 07 làm gì

Đọc cùng source trong `project07_submittion`. Không có repo đáp án thứ hai để chép. `uv run dbt build --profiles-dir .` là cách biết một file còn đúng: test của file đó phải xanh, và với mart thì số dòng ở `docs/van_hanh.md` phải khớp.

dbt 1.12 đọc `profiles.yml` ngay trong thư mục này (`--profiles-dir .`). Profile `glamira` dùng OAuth, project `glamira-p05-loclt`, location `asia-southeast1`. Macro `generate_schema_name` ghi dataset đúng bằng `staging` / `core` / `mart`, không thêm tiền tố `dev_`.

---

## 1. `macros/parse_money.sql`

Một giá trên đơn là chuỗi. Macro trả về `NUMERIC` hoặc null.

- Có dấu phẩy: coi dấu chấm là hàng nghìn, dấu phẩy là thập phân. `3.904,00` thành 3904.00. Dấu nháy `'` bị bỏ trước, vì giá Thụy Sĩ viết `1'321.00` nhưng nhánh này không dùng cho số đó.
- Không có dấu phẩy: bỏ `'`, đổi dấu thập phân Ả Rập `٫` thành `.`, rồi `SAFE_CAST`. `1'321.00` thành 1321.00. `339.00` giữ nguyên. `61٫00` thành 61.00.
- Chuỗi rỗng thành null. Có đúng một line như vậy.

Catalog dùng cùng macro. Giá catalog dạng `720.000000` không có phẩy, nên thành 720, không bị đọc nhầm thành 720000.

## 2. `macros/device.sql`

Ba macro đọc `user_agent` và trả về chữ thường: `device_type`, `os_name`, `browser_name`.

Thứ tự `CASE` là phần dễ sai. Android chứa chữ Linux, nên Android đứng trước Linux. Chrome chứa chữ Safari, nên Edge rồi Chrome rồi Firefox rồi Safari. iPad và Tablet là `tablet` trước khi chữ Mobile biến chúng thành `mobile`.

Chuỗi gốc không đi ra cột nào.

## 3. `macros/generate_schema_name.sql`

dbt mặc định tạo dataset `staging_mart` nếu target schema là `staging` và custom schema là `mart`. Macro này trả về đúng custom schema. Vì vậy `ref('fact_sales_order_detail')` là `glamira-p05-loclt.mart.fact_sales_order_detail`.

## 4. Seed

`seeds/currency_rule.csv` map ký hiệu trên giỏ sang mã tiền. Cột `store_country_code`:

- `__ANY__`: ký hiệu đã đủ, không cần nước. `€` luôn là EUR.
- Mã ISO: ký hiệu phụ thuộc cửa hàng. `kr` + SE = SEK, DK = DKK, NO = NOK. `$` + US = USD, AR = ARS, HK = HKD. `￥` + JP = JPY, CN = CNY.
- `__BLANK__`: giỏ không có ký hiệu. Romania, UAE, Nam Phi.

`seeds/host_country.csv` map hậu tố host sang nước. `int_store` chọn hậu tố dài nhất, nên `.com.au` thắng `.com`.

Cả hai seed nằm ở dataset `core`.

## 5. Staging

`models/sources.yml` trỏ ba bảng `raw`. Mô tả của source nhắc `email_address` và `ip` không được thành cột phía dưới.

`stg_checkout_success` chỉ lấy `collection = 'checkout_success'`. Bên trong subquery vẫn đọc `ip`, `email_address`, `user_agent`. `SELECT` ngoài không có ba cột đó.

- Email: `TO_HEX(SHA256(...))` thành `email_hash`. Email rỗng thành null, không hash chuỗi rỗng.
- IP: join `raw.ip_geo`. Chỉ khi `status = 'ok'` mới giữ nước, vùng, thành phố.
- Host cửa hàng: regex trên `current_url`.
- `is_guest`: `customer_id` null, tức `user_id_db` rỗng.
- `cart_products` giữ nguyên JSON để lớp core còn tách line.

`stg_products` đổi tên cho khớp quy ước: `category` thành `category_name`, `collection` thành `collection_name`, `sku` thành `product_code`. `catalog_price_amount` là giá niêm yết, không phải giá đơn.

## 6. Core

`int_store` đếm host theo `store_id`, lấy host nhiều event nhất, rồi gắn nước bằng seed. Một dòng `store_key = -1` cho store id rỗng. Host `stage` hay `dev` chỉ thắng nếu nó thật sự là host phổ biến của store đó. Vì vậy đơn Romania đi qua `stage.glamira.de` vẫn là RON, không thành EUR.

`int_checkout_event` gộp retry:

```sql
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_id, TO_JSON_STRING(cart_products)
    ORDER BY order_at, event_id
) = 1
```

`cart_fingerprint` là SHA256 của JSON giỏ. Test `assert_duplicate_carts_collapsed` fail nếu cùng đơn cùng fingerprint còn hai event.

`int_checkout_line` `UNNEST` giỏ. `order_line_number` bắt đầu từ 1. `product_id` lấy bằng `JSON_VALUE`, nên số `97392` thành chữ `"97392"`. Giá đi qua `parse_money`. Mã tiền join `currency_rule`: dòng khớp đúng nước cửa hàng thắng dòng `__ANY__`. Không khớp thì `UNKNOWN`, và test sẽ bắt.

`option_description` nối `value_label` của mảng option bằng ` / `. Option rỗng hoặc là chuỗi thì để null. Không bung mỗi option thành một dòng fact, vì grain đã là line item, không phải từng lựa chọn đá.

`customer_business_id` là `user:<id>` hoặc `guest:<device_id>`. Cột này ở core để tính khóa, không đưa lên mart. `location_business_id` là `country|region|city`.

`sales_amount` là `unit_price * order_qty`. Giá null thì amount null và `is_price_missing` true.

## 7. Mart

Mỗi dimension một table. Fact join vào chúng bằng `ref`, nên `dbt build` dựng dimension trước fact.

| Model | Khóa | Cách ra khóa |
|---|---|---|
| `dim_date` | `date_key` | `YYYYMMDD` trên mọi ngày từ đơn đầu đến đơn cuối |
| `dim_product` | `product_key` | `FARM_FINGERPRINT(product_id)`, `-1` nếu không có id |
| `dim_customer` | `customer_key` | fingerprint của `customer_business_id`, `-1` nếu không có |
| `dim_location` | `location_key` | fingerprint của `location_business_id`, `-1` nếu IP không `ok` |
| `dim_store` | `store_key` | lấy từ `int_store` |
| `dim_device` | `device_key` | fingerprint của `device_type\|os\|browser` |
| `dim_currency` | `currency_key` | fingerprint của mã tiền |
| `fact_sales_order_detail` | `order_line_key` | fingerprint của `event_id` và số thứ tự line |

`dim_customer` gộp theo khách: `is_guest` là AND của các dòng, `has_email` là OR, `email_hash` là MIN để lần build sau không đổi hash khi một khách có một email.

`dim_product` là catalog UNION các id bán được mà catalog không có. `is_in_catalog` phân biệt hai nguồn. Tên thiếu thành `Unknown product`.

Fact lấy khóa từ dimension bằng join, không tính fingerprint một lần nữa rồi hy vọng trùng. `COALESCE(..., -1)` chỉ cho khách, sản phẩm, địa điểm, cửa hàng. Thiết bị và tiền luôn có khóa; test `not_null` bắt nếu join trượt. `dim_date` được join để fact phụ thuộc dimension này trong DAG. `currency_code` lặp lại trên fact để cluster và để một câu doanh thu không buộc phải join.

`dbt_project.yml` partition fact theo `order_date` (ngày) và cluster `currency_code`, `product_key`.

`_mart.yml` là mô tả cột và test: unique, not_null, relationship, `accepted_values` của `device_type`. dbt 1.12 đòi `arguments:` bọc tham số của generic test. `persist_docs` đẩy description lên BigQuery.

## 8. Test singular

| File | Fail khi |
|---|---|
| `tests/assert_sales_amount.sql` | Tiền âm, số lượng không dương, hoặc `sales_amount` khác `unit_price * order_qty`. Dòng thiếu giá được phép null cả hai |
| `tests/assert_currency_resolved.sql` | Còn `UNKNOWN` hoặc mã null |
| `tests/assert_duplicate_carts_collapsed.sql` | Còn hai event cùng đơn cùng fingerprint |
| `tests/assert_fact_keeps_every_line.sql` | Một line ở core không có trong fact |
| `tests/assert_no_pii_columns.sql` | `INFORMATION_SCHEMA` của ba dataset có cột email, ip hoặc user_agent |

Test PII có `depends_on` tới fact để không chạy trước khi dataset tồn tại. Nó đọc `dataset.INFORMATION_SCHEMA.COLUMNS`, không đọc `region-asia-southeast1`, vì tài khoản này không có quyền list ở mức region.

## 9. LookML

`looker/views/sales.view.lkml` khai báo fact và các dimension. Khóa join để `hidden`. Measure là `line_count`, `order_count`, `total_order_qty`, `total_sales_amount`. Measure tiền ghi rõ phải lọc currency.

`looker/models/glamira.model.lkml` tạo explore `sales`. Join many-to-one từ fact sang từng dimension.

`looker/dashboards/sales_overview.dashboard.lookml` là dashboard: số đơn, doanh thu, số lượng, cột theo tuần, thanh theo nước, thanh theo sản phẩm, tròn theo thiết bị. Filter Currency mặc định EUR và được `listen` bởi mọi ô.

LookML không được validate bằng Looker API trong project này vì không có instance. SQL tương ứng, đã chạy trên BigQuery, nằm ở `docs/van_hanh.md` mục 6.

## 10. Cố ý không viết

- Model funnel từ `view_product_detail` hay `add_to_cart_action`. Fact chỉ là đơn thành công.
- Bảng tỉ giá. Không có nguồn FX trong raw.
- Incremental. 35 nghìn dòng, full refresh trong vòng một phút, và logic gộp retry dễ sai nếu chỉ cộng batch mới.
- Policy tag trên cột raw. Lý do ở `docs/qua_trinh.md` mục 6.
- SCD2. Dump không có nhiều phiên bản của một sản phẩm theo thời gian.
