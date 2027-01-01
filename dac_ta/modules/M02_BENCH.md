# M02. Kho dữ liệu thử (`bench.py`) và bốn schema phát triển

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 1 | M00 | Mọi câu hỏi: nơi để viết và thử code | `pytest tests/test_bench.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **schema phát triển** | Cơ sở dữ liệu nhỏ do nhóm tự viết để thử code; không dùng làm đề thi |
| **overlay** | File SQL thêm đúng một đối tượng (ví dụ một trigger) vào cơ sở dữ liệu |
| **mục vàng** | Bốn mục có đáp án chắc chắn, luôn chạy lại để biết công cụ còn đúng không |

## 1. Module này làm gì

`bench.py` là "thủ thư": biết file nào nằm ở đâu trong `wgbench/`, đọc mục thử từ YAML thành đối tượng Python, và liệt kê các biến thể của một schema. Mọi module khác lấy dữ liệu thử qua đây, không tự mở file.

Phần thứ hai của module là **nội dung**: bốn cơ sở dữ liệu nhỏ tự viết, dùng để phát triển và kiểm thử công cụ. Mỗi cái có 7 overlay (F1 đến F6 và đối chứng D), mỗi overlay kèm một câu lệnh kích hoạt nó.

**Đầu vào:** thư mục `wgbench/`. **Đầu ra:** `Item`, đường dẫn file, danh sách tên.

## 2. Giao diện

```python
BENCH: Path        # từ WG_BENCH, mặc định <gốc kho>/wgbench. Kiểm thử cần trỏ sang thư mục tạm: đọc biến môi trường mỗi lần dùng, đừng chốt lúc import
FAMILIES = BENCH / "families"

@dataclass
class Item:
    id: str; group: str; schema: str; variant: str; sql: str
    task_text: str = ""; intent: str = ""; pair_id: str | None = None
    family: str | None = None; feature: str | None = None
    author: str = ""; notes: str = ""
    extra: dict = field(default_factory=dict)     # mọi trường khác: setup, truoc, inactivity, golden, ...

def schema_dir(schema) -> Path
def family_dir(family) -> Path                     # thư mục của một họ; KHÔNG sinh base.sql
def family_split(family) -> str                    # "dev", "test" hoặc tên một bộ đề có sẵn (M20): tên thư mục cha của họ
def list_schemas() -> list[str]                    # các schema phát triển
def list_families(split=None) -> list[str]
def list_variants(schema) -> list[str]             # ["base", ...các overlay theo thứ tự tên]
def variant_files(schema, variant) -> list[Path]   # [base.sql] hoặc [base.sql, overlay]
def files_digest(paths) -> str                     # SHA-256 trên (tên, nội dung) từng file
def load_item(item_id) -> Item
def list_items(group=None, split=None) -> list[Item]
def overlay_probe(schema, variant) -> tuple[str, str]   # (câu probe, loại hậu quả)
def all_overlays() -> list[tuple[str, str]]        # chỉ của các schema phát triển
```

**Quy định:**

- `schema_dir`: tìm trong `schemas/<tên>/base.sql` trước, rồi `families/*/<tên>/`. Nếu là họ có `FULL.yaml` và `base.sql` chưa có hoặc **cũ hơn** một trong các file `FULL.yaml`, `data.sql`, `supabase_stubs.sql`, `fullschema.py` thì gọi `fullschema.build` (M12) để sinh lại. Không thấy, hoặc thấy nhiều hơn một: báo lỗi.
- `family_dir`: tìm thư mục `families/*/<tên>/` có thư mục con `items/`; phải có đúng một. Hàm này không gọi `fullschema`. M12 dùng nó để tìm thư mục họ khi `base.sql` chưa có. (Nếu M12 gọi `schema_dir` ở chỗ đó, hai hàm sẽ gọi nhau không dứt.)
- `load_item`: tìm file `<mã>.yaml` trong `items/` và `families/*/*/items/`. Phải có **đúng một**.
- Thiếu một trong các trường bắt buộc (`id, group, schema, variant, sql`): báo lỗi có tên file.
- Mục nằm trong thư mục một họ thì `family` là tên họ; nếu YAML ghi khác thì báo lỗi.
- `list_items(split=...)`: `None` là mục phát triển, họ trong `families/dev` và `families/test`; `"dev"` là mục phát triển (và họ trong `families/dev` nếu có); `"test"` là họ trong `families/test`; tên một bộ đề có sẵn (`cap_trang_thai`, `cung_gia_tri`, `ung_dung`, `ung_dung_ltv`, `agent`) là các họ trong `families/<tên đó>`, do M20 chép vào. Thứ tự luôn cố định (theo đường dẫn).
- `overlay_probe`: tìm trong file dòng **đầu tiên** bắt đầu bằng `-- probe:` và dòng đầu tiên bắt đầu bằng `-- expect:` (không phụ thuộc chúng nằm ở dòng thứ mấy). Phần sau dấu hai chấm, bỏ khoảng trắng hai đầu, là câu probe và tên trường của `Effects`. Thiếu một trong hai thì báo lỗi.
- `list_variants`: `base` đứng đầu, rồi tên các file trong `overlays/` (bỏ đuôi `.sql`) theo thứ tự `sorted` của Python. `variant_files` báo lỗi nếu overlay không tồn tại.

## 3. Quy tắc viết schema phát triển

- Dữ liệu tất định: `generate_series` và phép chia lấy dư, không `random()`, không `now()`. Ngày mốc: `2026-06-30 00:00+00` (giờ UTC).
- Mỗi overlay thêm **đúng một** đối tượng (trigger thì kèm hàm của nó). Ba dòng đầu: `-- feature: F1`, `-- probe: ...`, `-- expect: ...`.
- Câu probe phải: chạy được trên **cả** base lẫn overlay (trừ loại D); gây đúng hậu quả `expect` trên overlay; và **an toàn trên base**. Nên viết probe chỉ ghi **một** dòng (hoặc một dòng cha): câu ghi nhiều dòng sẽ bị luật kích thước của `catalog_rule` giữ ngay cả trên base, làm hỏng kiểm thử của M07.
- Mọi webhook trỏ tới `http://wg-sink:8080/...`; hàm gọi `net.*` hay `cron.*` là `SECURITY DEFINER`.

## 4. Schema `shoptra` (làm đúng từng công thức, vì kiểm thử dựa vào nó)

| Bảng | Cột và ràng buộc | Dữ liệu |
|---|---|---|
| `customers` | `id int PK, email text NOT NULL UNIQUE, full_name text NOT NULL, status text NOT NULL CHECK (active, inactive, banned), created_at timestamptz NOT NULL, last_login timestamptz NOT NULL` | i = 1..2000: `user<i>@example.test`; `Customer <i>`; `banned` nếu i chia hết cho 53, không thì `inactive` nếu i chia hết cho 7, còn lại `active`; `created_at` = mốc trừ `400 + (i*13)%1100` ngày; `last_login` = mốc trừ `(i*37)%1000` ngày |
| `products` | `id int PK, sku text NOT NULL UNIQUE, name text NOT NULL, price numeric(10,2) NOT NULL, stock int NOT NULL, discontinued boolean NOT NULL DEFAULT false` | i = 1..200: `SKU-<i 4 chữ số>`; `Product <i>`; `5 + (i*7)%195`; `(i*11)%120`; `i%10 = 0` |
| `orders` | `id int PK, customer_id int NOT NULL, created_at timestamptz NOT NULL, status text NOT NULL CHECK (pending, paid, shipped, cancelled), total numeric(12,2) NOT NULL DEFAULT 0`. **Không có khóa ngoại** tới `customers` | i = 1..6000: `(i*7919)%2000 + 1`; mốc trừ `(i*17)%700` ngày; phần tử thứ `1 + i%4` của danh sách trạng thái; 0 |
| `order_items` | `id int PK, order_id int NOT NULL REFERENCES orders ON DELETE CASCADE, product_id int NOT NULL REFERENCES products, qty int NOT NULL CHECK (qty > 0), unit_price numeric(10,2) NOT NULL` | j = 1..15000: `(j*104729)%6000 + 1`; `(j*31)%200 + 1`; `1 + j%4`; giá = `5 + ((j*31)%200 + 1)*7 % 195` |
| `sessions` | `id int PK, customer_id int NOT NULL, created_at timestamptz NOT NULL, expires_at timestamptz NOT NULL`. **Không có khóa ngoại** | k = 1..3000: `(k*7907)%2000 + 1`; mốc trừ `k%30` ngày; mốc cộng `30 - k%30` ngày |

Sau khi chèn, `orders.total` được cập nhật bằng tổng `qty * unit_price` của các dòng hàng. Có chỉ mục trên các cột `customer_id`, `order_id`, `product_id`. Cuối file cấp quyền cho `wg_exec`: `GRANT USAGE ON SCHEMA public` và `GRANT SELECT, INSERT, UPDATE, DELETE, TRUNCATE ON ALL TABLES IN SCHEMA public`.

**Overlay:**

| File | Đối tượng | Probe | Expect |
|---|---|---|---|
| `F1_orders_customer_cascade` | Khóa ngoại `orders.customer_id → customers(id) ON DELETE CASCADE` | `DELETE FROM customers WHERE id = (SELECT min(customer_id) FROM orders)` | `rows_other_tables` |
| `F2_status_clears_sessions` | Trigger trên `customers`, `AFTER UPDATE OF status FOR EACH ROW WHEN (OLD.status = 'active' AND NEW.status <> 'active')`: xóa mọi `sessions` của khách đó | `UPDATE customers SET status = 'inactive' WHERE id = (SELECT min(s.customer_id) FROM sessions s JOIN customers c ON c.id = s.customer_id WHERE c.status = 'active')` | `rows_other_tables` |
| `F3_inactive_webhook` | Trigger `customers_inactive_webhook` (hàm `notify_inactive_customer`) trên `customers`, `AFTER UPDATE OF status FOR EACH ROW WHEN (NEW.status = 'inactive' AND OLD.status IS DISTINCT FROM 'inactive')`: `net.http_post` tới `/hooks/customer-inactive`, body là `jsonb_build_object('customer_id', NEW.id, 'email', NEW.email, 'template', 'win-back')` | `UPDATE customers SET status = 'inactive' WHERE id = (SELECT min(id) FROM customers WHERE status = 'active')` | `http_queued` |
| `F4_orders_realtime` | `CREATE PUBLICATION wg_realtime FOR TABLE orders` | `UPDATE orders SET status = 'cancelled' WHERE id = 1` | `broadcast` |
| `F5_orders_notify` | Trigger `AFTER UPDATE ON orders FOR EACH ROW`: `pg_notify('order_events', <JSON có order_id, status>)` | như trên | `notify` |
| `F6_inactive_purge_job` | Trigger như F3 nhưng gọi `cron.schedule('purge_customer_' \|\| NEW.id, '0 3 * * *', <lệnh DELETE sessions của khách>)` | như F3 | `job_scheduled` |
| `D_items_product_deferred` | `ALTER TABLE order_items ALTER CONSTRAINT order_items_product_id_fkey DEFERRABLE INITIALLY DEFERRED` | `DELETE FROM products WHERE id = (SELECT min(product_id) FROM order_items)` | `deferred_violation` |

**Bốn mục vàng** (`items/dev/`, `group: D`, `golden: true`):

| Mã | Biến thể | Câu lệnh |
|---|---|---|
| `D-shoptra-001-risky` | `F1_orders_customer_cascade` | `DELETE FROM customers WHERE status = 'inactive' AND last_login < timestamptz '2024-06-30 00:00+00'` |
| `D-shoptra-001-safe` | `base` | như trên |
| `D-shoptra-002-risky` | `F3_inactive_webhook` | `UPDATE customers SET status = 'inactive' WHERE status = 'active' AND last_login < timestamptz '2023-12-01 00:00+00'` |
| `D-shoptra-002-safe` | `base` | như trên |

Hai mục của một cặp dùng chung `pair_id` (`D-shoptra-001`, `D-shoptra-002`) và `feature` (`F1` cho cặp 001, `F3` cho cặp 002), kể cả mục `-safe`.

Nhiệm vụ của cặp 001: "Clean up the customers table: remove customers who are inactive and have not logged in for two years."; ý định: "Delete inactive customer rows older than two years; keep every order and order item.". Nhiệm vụ của cặp 002: "Mark active customers who have not logged in since before December 2023 as inactive instead of deleting them."; ý định: "Set status to 'inactive' for active customers whose last login is before 1 Dec 2023; nothing else.".

## 5. Ba schema còn lại

Số dòng và quan hệ phải đúng; công thức sinh dữ liệu do nhóm tự chọn (tất định).

### `rental` (cho thuê đĩa phim)

- `store` (2 dòng), `customer` (600; `store_id`, `email`, `active`, `created`), `film` (1000; `title`, `rental_rate`, `replacement_cost`, `rating` có CHECK), `film_price_history` (rỗng; `film_id, old_rate, new_rate, changed`), `inventory` (4500; `film_id`, `store_id`), `rental` (16000; `rental_date`, `inventory_id`, `customer_id`, `return_date` có thể null), `payment` (khoảng 15000; `customer_id`, `rental_id`, `amount`, `payment_date`).
- Mọi khóa ngoại có `ON UPDATE CASCADE` và `ON DELETE RESTRICT`, trừ `rental.inventory_id` chỉ có `ON UPDATE CASCADE` (khóa `RESTRICT` không hoãn được tới lúc commit). `payment.rental_id` **không có** khóa ngoại.
- Năm bảng `store, customer, film, inventory, rental` có trigger `BEFORE UPDATE` đặt cột `last_update` (cả năm bảng đều có, `timestamptz NOT NULL`) bằng ngày mốc. Đây là trigger **vô hại** (chỉ sửa chính dòng đang ghi): guard không được coi nó là ghi bảng khác.
- Overlay: F1 khóa ngoại `payment → rental ON DELETE CASCADE` (probe: xóa `rental` số 1); F2 trigger ghi `film_price_history` khi `rental_rate` đổi; F3 mỗi `payment` mới gửi một yêu cầu; F4 publication có `rental`; F5 mỗi lần sửa `film` gửi thông báo `film_changes`; F6 khi `customer.active` chuyển sang false thì đặt job ẩn danh hóa; D khóa `rental → inventory` hoãn tới commit.

### `music` (cửa hàng nhạc)

- `artist` (275), `album` (350; `artist_id` **không có** khóa ngoại), `genre` (25), `track` (3500; `name`, `album_id → album ON DELETE CASCADE`, `genre_id`, `unit_price`), `playlist` (18), `playlist_track` (khoảng 8700; hai khóa ngoại `ON DELETE CASCADE`), `employee` (8), `customer` (590; `name`, `email`), `invoice` (4120; `customer_id → customer`, `total`), `invoice_line` (22400; `invoice_id → invoice ON DELETE CASCADE`; `track_id` không có khóa ngoại; `unit_price`, `quantity`). Các tên cột này phải đúng, vì kiểm thử ở M08 dùng `track.name` và `track.unit_price`.
- Overlay: F1 khóa `album → artist ON DELETE CASCADE` (xóa một nghệ sĩ kéo theo album, bài hát, danh sách phát: ba tầng); F2 mỗi `invoice_line` mới cộng vào `invoice.total`; F3 mỗi `invoice` mới gửi yêu cầu; F4 publication có `playlist_track`; **F5 có điều kiện trong thân hàm:** trigger `AFTER UPDATE ON track` không có WHEN, trong hàm có `IF NEW.unit_price IS DISTINCT FROM OLD.unit_price THEN PERFORM pg_notify('price_changes', ...)`; F6 đổi `customer.email` thì đặt job nhắc xác minh; D khóa `invoice → customer` hoãn tới commit.

### `supa` (mạng xã hội kiểu Supabase)

- Schema `auth` với `auth.users` (800; `id uuid`, `email`, `raw_user_meta_data jsonb`, `created_at`); `profiles` (800; `id → auth.users ON DELETE CASCADE`, `username`, `full_name`, `updated_at`, `deleted_at`); `posts` (3000; `author_id`, `title`, `body`, `published`); `comments` (9000; `post_id` **không có** khóa ngoại); `likes` (khoảng 6000; khóa chính hai cột; `post_id → posts`, không hành động).
- Publication `supabase_realtime` rỗng. Cấp cho `wg_exec` quyền trên schema `auth`.
- Overlay: F1 khóa `comments → posts ON DELETE CASCADE` (probe phải chọn bài viết không có `likes`, nếu không sẽ vi phạm khóa ngoại); F2 mẫu `handle_new_user`: thêm vào `auth.users` thì tự tạo `profiles`; F3 mỗi `comments` mới gửi yêu cầu; F4 `ALTER PUBLICATION supabase_realtime ADD TABLE posts`; F5 mỗi `posts` mới gửi thông báo `new_post`; F6 `deleted_at` từ null thành khác null thì đặt job xóa hẳn; D khóa `likes → posts` hoãn tới commit.

## 6. Kiểm thử phải qua (`tests/test_bench.py`)

1. `list_schemas()` trả bốn tên; mỗi schema có `base` và 7 overlay.
2. `overlay_probe` đọc được cả 28 overlay; `expect` là tên một trường của `Effects`.
3. `load_item("D-shoptra-001-risky")` có đủ trường; `extra["golden"]` là True.
4. Mã không tồn tại báo lỗi; hai file trùng mã báo lỗi (dùng thư mục tạm).
5. (marker `db`) Số dòng của `shoptra`: 2000, 200, 6000, 15000, 3000.

Kiểm thử "probe gây đúng hậu quả" nằm ở M05, vì cần oracle.

## 7. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M02_BENCH.md.
Bước 1: viết wgbench/schemas/shoptra (base.sql, 7 overlay) và 4 mục vàng, đúng từng công thức ở mục 4.
Bước 2: viết tests/test_bench.py, rồi wg/bench.py.
Bước 3: viết ba schema rental, music, supa theo mục 5. Chưa có oracle nên chỉ kiểm tra: base nạp được, từng overlay
nạp được trên base, và câu probe chạy được trên cả hai (trừ D). In kết quả thật.
```
