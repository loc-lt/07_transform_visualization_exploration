# Từ lớp raw của Project 06 đến data warehouse

File này trả lời **vì sao**. `docs/van_hanh.md` trả lời **chạy lệnh nào**. `docs/implements.md` trả lời **từng file làm gì**.

Nguồn yêu cầu là `p07.md`: mô hình chiều, dbt, test, che PII, dashboard doanh thu / địa lý / thời gian / sản phẩm. Sơ đồ pipeline đặt Project 07 ở đoạn cuối:

```text
Google BigQuery, lớp raw          ← Project 06 đã xong
        │  Transform
        ▼
Data warehouse (staging, core, mart)
        │
        ▼
Looker
```

Project 07 không đọc lại MongoDB, không đọc file tar, không nạp thêm object vào GCS.

---

## 1. Input là gì?

Ba bảng trong dataset `raw`, project `glamira-p05-loclt`, region `asia-southeast1`.

| Bảng | Grain | Số dòng | Dùng để làm gì |
|---|---|---:|---|
| `raw.glamira_raw` | Một event | 41.432.473 | Chỉ lấy `collection = 'checkout_success'` |
| `raw.products` | Một product id | 19.093 | Tên, loại, bộ sưu tập của sản phẩm |
| `raw.ip_geo` | Một IP | 3.239.628 | Nước, vùng, thành phố của người mua |

Bảng raw được cluster theo `collection`, nên bước transform lọc `checkout_success` thay vì quét cả 41 triệu dòng như một bảng không cluster.

Doanh thu không lấy từ `add_to_cart_action`. Event đó có `price` ở ngoài, nhưng chưa phải đơn đã trả. `checkout_success` không có `price` và `product_id` ở ngoài. Cả hai nằm trong mảng `cart_products`.

Một phần tử của mảng trông như thế này:

```json
{
  "amount": 1,
  "currency": "€",
  "price": "3.904,00",
  "product_id": 97392,
  "option": [{"option_label": "alloy", "value_label": "Weißgold 585"}]
}
```

`product_id` trong mảng là số. `products._id` là chữ. Hai bên gặp nhau khi số được đổi thành chữ `"97392"`.

---

## 2. Grain của fact là gì?

Tên bảng bắt buộc là `fact_sales_order_detail`. Một dòng là **một line item của một đơn đã giữ lại**.

Không phải một dòng một event. Một đơn có nhiều sản phẩm thì có nhiều dòng, mỗi dòng một giá.

Không phải một dòng một `order_id`. Log Countly ghi lại cùng một đơn nhiều lần. Ví dụ `order_id = 5050209617` có 17 event, cùng một giỏ, cách nhau vài giây. Cộng cả 17 lần thì doanh thu nhân lên. Cách làm:

- Cùng `order_id` và cùng JSON của giỏ → giữ event sớm nhất, bỏ các lần sau.
- Cùng `order_id` nhưng giỏ khác → giữ cả hai. `720248393` là hai giỏ khác nhau, hai IP khác nhau, cách nhau hơn một tháng. Đó không phải retry.

Kết quả lần build 2026-12-06:

| | Số |
|---|---:|
| Event `checkout_success` | 26.079 |
| Event còn lại sau khi gộp retry | 26.045 |
| `order_id` phân biệt trên fact | 26.031 |
| Line item trên raw (chưa gộp) | 35.065 |
| Dòng `fact_sales_order_detail` | 35.019 |

34 event bị bỏ vì là bản sao của một giỏ đã có. 14 event còn lại dùng lại `order_id` nhưng giỏ khác, nên vẫn ở trong fact. 46 line item biến mất cùng các event bị gộp.

---

## 3. Năm câu hỏi, năm nhóm chiều

| Câu hỏi | Bảng | Khóa |
|---|---|---|
| When | `dim_date` | `date_key` = số `YYYYMMDD` |
| What | `dim_product` | `product_key` |
| Who | `dim_customer` | `customer_key` |
| Where | `dim_location` và `dim_store` | `location_key`, `store_key` |
| How | `dim_device` | `device_key` |

`dim_currency` đứng cạnh fact vì tiền là đơn vị của measure, không phải của khách.

Khóa surrogate là `INT64`. `date_key` là ngày viết liền, không phải `FARM_FINGERPRINT`. Các khóa còn lại là `FARM_FINGERPRINT` của khóa nghiệp vụ, để chạy lại dbt vẫn ra cùng một số. Hàng không khớp được thì khóa là `-1` (sản phẩm không có id, địa điểm tra IP thất bại, cửa hàng trống, khách không có id).

Vì sao không dùng `ROW_NUMBER()` làm khóa: lần build sau thứ tự có thể đổi, fact cũ và dashboard đã lưu sẽ trỏ nhầm.

### Who

Có `user_id_db` thì một khách là một user. Không có thì một khách là một thiết bị (`device_id`), đánh dấu `is_guest`. Không gắn thiết bị với user về sau: log không có chuỗi đăng nhập đáng tin. `device_id` không được ghi vào mart. Người đọc mart chỉ thấy `customer_key`.

Lần build: `dim_customer` có 24.050 dòng, trong đó một dòng là unknown (`customer_key = -1`). 8.950 khách guest, 15.099 khách có user id. Fact không có dòng nào rơi vào unknown. 11.718 line item thuộc guest.

### What

`dim_product` lấy toàn bộ catalog 19.093 sản phẩm, cộng các id có trong đơn mà crawl không có. 100 id như vậy, nằm trên 6.001 line. Tên của chúng là `Unknown product`, `is_in_catalog = false`. Thêm một dòng unknown cho id rỗng. Tổng 19.194 dòng.

`collection_name` là bộ thiết kế (`halo`), không phải loại event. `catalog_price_amount` là giá niêm yết lúc crawl, thường theo GBP của endpoint. Không dùng nó làm doanh thu.

### Where

Hai nơi khác nhau, không trộn:

- `dim_location` là nơi của **người mua**, từ IP2Location DB3. Không lưu IP. Thành phố chỉ gần đúng vì file BIN ngày 2016-11-29.
- `dim_store` là **cửa hàng**. Nước của cửa hàng suy từ host có nhiều checkout nhất của `store_id` (`www.glamira.de` → Đức). Không lấy từ IP của khách, và không lấy từ host `stage` hay `dev` nếu host đó chỉ là số ít.

312 line không tra được địa điểm (`location_key = -1`, `country_name = 'Unknown'`).

### When

`order_at` là `TIMESTAMP_SECONDS(time_stamp)`, UTC. `order_date` là ngày UTC của mốc đó. `local_time` trên event là đồng hồ trình duyệt, không zero-pad, không dùng làm mốc doanh thu. `dim_date` phủ mọi ngày từ 2020-04-01 đến 2020-06-04, kể cả ngày không có đơn, để biểu đồ thời gian không bị đứt.

### How

`is_paypal` trên `checkout_success` là null. Cờ đó chỉ có ở `add_to_cart_action`. Fact không bịa phương thức thanh toán. "How" là loại thiết bị, hệ điều hành và trình duyệt, tách từ `user_agent`. Chuỗi user agent không được ghi ra mart.

---

## 4. Vì sao không quy đổi tiền

Project 05 đã chốt: cộng `cart_products[].price` **tách theo currency**, không có tỉ giá. Project 07 giữ quyết định đó.

Giá trên đơn là chuỗi, và chuỗi không theo một kiểu:

| Dạng | Ví dụ | Cách đọc |
|---|---|---|
| Châu Âu | `3.904,00` | Dấu chấm là hàng nghìn, dấu phẩy là thập phân → 3904.00 |
| Chấm thập phân | `339.00` | 339.00 |
| Thụy Sĩ | `1'321.00` | Dấu nháy là hàng nghìn → 1321.00 |
| Dấu thập phân Ả Rập | `61٫00` | Một dòng, đọc thành 61.00 |
| Rỗng | | Một dòng. `unit_price` để null, `is_price_missing = true`, không cộng vào doanh thu |

`amount` gần như luôn là 1. `sales_amount = unit_price * order_qty`.

Ký hiệu `€` là EUR ở mọi cửa hàng. `kr` thì không: Thụy Điển là SEK, Đan Mạch là DKK, Na Uy là NOK. `$` trần trên `glamira.com` là USD, trên `glamira.com.ar` là ARS. Ký hiệu rỗng gần như chỉ có Romania (RON), UAE (AED) và Nam Phi (ZAR). Bảng map nằm ở `seeds/currency_rule.csv`. Test `assert_currency_resolved` fail nếu còn dòng `UNKNOWN`. Lần build có 40 mã, không có UNKNOWN.

Hệ quả cho dashboard: không có một ô "tổng doanh thu" cho mọi nước. 17 đơn VND là hơn 235 triệu, lớn hơn cả EUR nếu cộng trần số, trong khi EUR mới là 12.477 đơn và 11.056.681,32. Dashboard mặc định lọc `EUR`.

6.015 line có đơn giá 0. Giữ lại, vì đó là số thật trong log (phí hoặc dòng lỗi giá), không xóa để doanh thu "đẹp" hơn.

---

## 5. Vì sao ba dataset, không phải một câu SQL

| Dataset | Vật liệu | Việc |
|---|---|---|
| `staging` | view | Đổi tên cột, hash email, gắn địa lý, chưa gộp retry |
| `core` | view | Cửa hàng chuẩn, gộp retry, tách line, parse giá, gán mã tiền |
| `mart` | table | Dimension và fact mà Looker đọc |

View ở hai lớp đầu vì 35 nghìn dòng không đáng vật liệu hóa nhiều lần, và logic sửa là sửa SQL rồi build lại. Fact và dimension là table để Looker không phải tính lại chuỗi view mỗi lần mở. Fact partition theo `order_date`, cluster theo `currency_code` và `product_key`, đúng hai cột dashboard lọc nhiều nhất.

Không làm SCD2. Nguồn là một dump, không có lịch sử đổi tên sản phẩm theo ngày. Dimension là type 1: một sản phẩm một dòng, thuộc tính là bản crawl hiện tại.

---

## 6. PII

Cột nhạy cảm trên raw: `email_address`, và `ip` (địa chỉ mạng của một người).

Mart không có hai cột đó. Email trở thành `email_hash` = SHA256 hex, chỉ trên `dim_customer`. Hash không có muối. Người đã biết một địa chỉ email có thể hash lại và so. Việc hash ngăn địa chỉ xuất hiện trên dashboard và trong kết quả query của mart. Nó không phải mã hóa.

Không gắn BigQuery policy tag lên `raw.glamira_raw.email_address`. Người build pipeline và người xem dashboard trong project này là cùng một principal. Policy tag che cột raw với chính chủ project sẽ làm hỏng bước hash, hoặc không che gì với người đó nếu role của họ được miễn. Ranh giới thực tế là dataset: Looker và Looker Studio chỉ được trỏ vào `mart`.

Test `assert_no_pii_columns` đọc `INFORMATION_SCHEMA` của `staging`, `core`, `mart` và fail nếu có cột tên `email_address`, `email`, `ip` hoặc `user_agent`. `email_hash` và `has_email` được phép.

---

## 7. Ngoài phạm vi

- Không quy đổi tỉ giá, không có bảng `dim_fx`.
- Không dựng funnel view → cart → checkout. Fact chỉ là đơn thành công.
- Không có Looker Core trên project GCP này. Explore và dashboard nằm ở `looker/` dưới dạng LookML, để nối khi có instance. Câu SQL của bốn biểu đồ nằm trong `docs/van_hanh.md` và chạy trực tiếp trên `mart`.
- Không đụng VM `glamira-mongo`. VM vẫn tắt từ Project 06.
