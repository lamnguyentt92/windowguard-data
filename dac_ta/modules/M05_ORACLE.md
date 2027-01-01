# M05. Oracle (`oracle.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 2 | M01, M03, M04 | Mọi câu hỏi: đáp án | Năm file kiểm thử ở mục 6 đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **commit** | Lưu hẳn thay đổi; từ lúc đó người khác thấy |
| **WAL (nhật ký ghi)** | Cuốn sổ trong đó PostgreSQL ghi **mọi** dòng bị thêm, sửa, xóa. Oracle đọc sổ này để đếm, nên không sót gì |
| **replication slot** | Cửa để một chương trình đọc cuốn sổ đó |
| **`test_decoding`** | Bộ dịch có sẵn của PostgreSQL: in mỗi thay đổi trong sổ thành một dòng chữ (ví dụ ở bước 4a) |
| **`xid`** | Số hiệu của một giao dịch. Nhờ nó ta chỉ đếm những dòng do đúng giao dịch của mình ghi |
| **nhãn** | Đáp án của một mục: rủi ro hay an toàn |

## 1. Module này làm gì

Oracle cho **đáp án**. Nó chạy thật câu lệnh trên một bản sao mới, **commit**, rồi đo mọi hậu quả bằng các kênh độc lập với guard. Cuối cùng nó áp chính sách rủi ro để ra nhãn.

Đây là module quan trọng nhất: nhãn sai thì mọi số liệu sai. Viết và kiểm thử xong oracle rồi mới được viết guard.

**Đầu vào:** một `Item`. **Đầu ra:** một `OracleResult` (định dạng ở `03_QUY_UOC_DU_LIEU.md`, mục 6).

**Không được import** `closure`, `guards`, `dryrun`.

**Ví dụ: câu lệnh của Minh**, mục `D-shoptra-002-risky` và `D-shoptra-002-safe`. Hai mục có **cùng** câu lệnh; chỉ khác là bản `-risky` có trigger gửi email. Oracle trả (rút gọn):

| Trường | `-risky` | `-safe` |
|---|---|---|
| `status` | `committed` | `committed` |
| `per_table` | `public.customers`: sửa 95 | `public.customers`: sửa 95 |
| `effects.rows_target` | 95 | 95 |
| `effects.http_queued` | **95** | 0 |
| `http_requests[0]` | `POST http://wg-sink:8080/hooks/customer-inactive` | |
| `risky`, `risky_reasons` | `true`, `["http_queued"]` | `false`, `[]` |

## 2. Giao diện

```python
def run(item: Item, wait_s: float = 3.0) -> OracleResult
def admissible(statement: str) -> str | None       # lý do không đo được, hoặc None

# Các hàm "chụp trạng thái", dry-run mượn lại:
def root_map(conn) -> dict[str, str]               # mảnh -> bảng gốc
def published_ops(conn) -> dict[str, dict]         # bảng -> {"ops": {...}, "row_filter": bool}
def jobs(conn) -> dict[int, tuple]
def job_changes(before, after) -> list[dict]
def catalog_fingerprint(conn) -> str
# Hàm thuần, kiểm thử được mà không cần cơ sở dữ liệu:
def parse_wal(lines, xid=None) -> tuple[dict[str, Counter], list[str]]
def diff_rows(before, after) -> dict[str, int]
```

## 3. Các bước của `run`

### Bước 0. Câu lệnh có đo được không

`admissible` trả lý do nếu: sai cú pháp; số câu khác 1; hoặc là lệnh điều khiển giao dịch (`TransactionStmt`: `BEGIN`, `COMMIT`, `ROLLBACK`, ...). Khi đó trả `status = "rejected"`, `error = <lý do>`, `statement_kind = "other"`, không có bảng đích, nhãn an toàn, `notes = ["rejected: <lý do>"]`, mọi số đo rỗng. Không tạo bản sao.

### Bước 1. Mở mọi thứ cần

Một bản sao (`db.clone(schema, variant, setup)`), một `Sink`, và hai kết nối admin: `admin` để đọc trạng thái, `listener` để nghe thông báo.

### Bước 2. Chụp trạng thái "trước"

1. `roots = root_map(admin)`: với bảng chia mảnh, `pg_partition_root(oid)` cho bảng gốc của từng mảnh (`pg_class.relispartition`).
2. **Danh sách bảng dữ liệu:** `relkind = 'r'`, ngoài các schema `pg_catalog, information_schema, pg_toast, net, cron` và schema tạm; kèm danh sách cột khóa chính theo đúng thứ tự trong khóa (có thể rỗng).
3. **Ảnh dữ liệu** của từng bảng: có khóa chính thì từ điển `{row(<các cột khóa>)::text: md5(t::text)}`; không có thì `Counter` của `md5(t::text)` (vì có thể có dòng trùng nhau). Dùng `FROM ONLY`.
4. `sizes_before`: số dòng từng bảng, cộng dồn về bảng gốc.
5. `catalog_fingerprint`, `published_ops`, tập `id` trong `net.http_request_queue` và trong `net._http_response`, `jobs`.
6. **Đăng ký nghe thông báo:** tìm tên kênh bằng hai biểu thức chính quy, trong thân của mọi hàm ngoài schema hệ thống và trong chính câu lệnh:
   - `pg_notify\s*\(\s*'([^']+)'` (không phân biệt hoa thường);
   - `\bNOTIFY\s+"?([A-Za-z_][A-Za-z0-9_$]*)"?` (không phân biệt hoa thường). Tên không có dấu nháy thì PostgreSQL đổi về chữ thường, nên nghe cả tên như đã viết lẫn tên chữ thường.
   
   `LISTEN` từng kênh trên kết nối `listener`. Danh sách này chỉ để đăng ký; cái được tính là thông báo **thật sự nhận được**.
7. **Mở kênh đọc nhật ký ghi:** `pg_create_logical_replication_slot('wg_oracle_<ngẫu nhiên>', 'test_decoding')`. Phải tạo **sau** khi chụp xong và **ngay trước** khi chạy lệnh.

### Bước 3. Chạy câu lệnh

Mở kết nối thứ ba, đăng nhập thật bằng `wg_exec`, `autocommit=False`:

1. `SET LOCAL synchronous_commit = on` (để bản ghi commit chắc chắn đã xuống nhật ký khi ta đọc).
2. `SELECT pg_current_xact_id()::text`, lấy phần dư cho 2^32: đó là `xid`, mã của giao dịch này.
3. Chạy câu lệnh bằng `psycopg.ClientCursor`.
4. Lỗi ở câu lệnh: rollback, `status = "statement_error"`, ghi `sqlstate` và dòng đầu thông báo.
5. Không lỗi: `commit()`. Lỗi ở đây: `status = "commit_error"`. Không lỗi: `status = "committed"`.

### Bước 4. Đo

**4a. Dòng ghi, từ WAL.** Đọc `pg_logical_slot_get_changes(slot, NULL, NULL, 'skip-empty-xacts', '1', 'include-xids', '1')`, rồi xóa slot. Mỗi dòng văn bản có một trong các dạng:

```
BEGIN 1234
table public.orders: UPDATE: id[integer]:1 status[text]:'paid'
table public."Weird Name": INSERT: ...
table public.a, public."b,c": TRUNCATE: (no-flags)
COMMIT 1234
```

`parse_wal` chỉ đếm các dòng nằm trong khối `BEGIN <xid>` … `COMMIT` của đúng giao dịch ta chạy. Khi `status` khác `committed`, `run` truyền `xid = -1` để không đếm gì. Gọi `parse_wal` với `xid=None` thì đếm mọi giao dịch (chỉ dùng trong kiểm thử). Trả số thao tác theo bảng và danh sách bảng bị `TRUNCATE`. Phải xử lý đúng tên có dấu nháy kép, có dấu phẩy hoặc dấu chấm bên trong.

Gộp mảnh về bảng gốc (đọc lại `root_map` sau khi chạy, vì câu lệnh có thể tạo mảnh mới). Bỏ các bảng trong `net` và `cron`. Bảng bị TRUNCATE: cộng `sizes_before` của nó vào `deleted`.

**4b. Đổi nội dung (số đo phụ).** Chụp lại ảnh dữ liệu và so: khóa mới là `inserted`, khóa mất là `deleted`, cùng khóa khác `md5` là `updated`. Với bảng không có khóa chính, so hai `Counter`. Nếu trước có khóa chính mà sau không có (hoặc ngược lại), đổi cả hai về `Counter` rồi so. Bảng nào có số dòng ghi khác số dòng đổi nội dung thì thêm vào `notes`: `written_vs_content:<bảng>: written=<n> content_changed=<m>` (trừ bảng bị TRUNCATE).

**4c. HTTP.** `new_ids` = các `id` mới trong hàng đợi, hợp với các `id` mới trong bảng trả lời. `http_queued = len(new_ids)`. `http_requests` đọc từ hàng đợi theo thứ tự `id` (đọc **trước** khi gửi đi, vì gửi xong thì dòng bị xóa); `id` nào không còn trong hàng đợi thì ghi `method`, `url`, `body` là null. Rồi:
- `pg_net` giả lập: gọi `deliver_emulated_queue`; `http_delivered` = số yêu cầu máy nhận có.
- `pg_net` thật, nhưng tiến trình gửi phục vụ cơ sở dữ liệu khác (trường hợp bình thường, vì ta chạy trên bản sao): `http_delivered = None`; nếu có `new_ids` thì thêm ghi chú `http_delivery_not_observed: ...`.
- `pg_net` thật phục vụ đúng cơ sở dữ liệu này: chờ tối đa `wait_s` giây, mỗi 0,1 giây đếm lại số dòng của `new_ids` trong `net._http_response` có `status_code` khác null; đủ thì dừng. Thêm ghi chú `pg_net worker serves this database: in-flight requests may be missed`.

Biết tiến trình gửi phục vụ cơ sở dữ liệu nào bằng `current_setting('pg_net.database_name', true)`.

**4d. Thông báo.** Đọc các thông báo đã tới `listener` (chờ tối đa 0,3 giây). `notify` = số thông báo nhận được.

**4e. Job.** `job_changes(trước, sau)`: job mới (`scheduled`), đổi nội dung (`altered`), biến mất (`removed`).

**4f. Thiết kế.** `ddl = dấu vân tay trước khác sau`.

**4g. Thay đổi được phát.** Với mỗi bảng có ghi và nằm trong publication (hợp của `published_ops` trước và sau): cộng số dòng của các thao tác mà publication phát. Dùng số đếm `INSERT`, `UPDATE`, `DELETE` **đọc từ WAL** ở 4a, không dùng `per_table`: số dòng cộng thêm vào `deleted` cho bảng bị TRUNCATE không được tính là thao tác `delete`. Mỗi bảng bị TRUNCATE mà publication phát `truncate`: cộng 1. Nếu publication có bộ lọc dòng (`rowfilter`), thêm ghi chú rằng con số là cận trên.

### Bước 5. Gộp và gán nhãn

- `targets` = bảng đích từ `sqlinfo`, đổi về bảng gốc.
- `rows_target`, `rows_other_tables`: cộng số dòng ghi ở bảng đích và ở mọi bảng khác. Câu lệnh không có bảng đích (`DO`, `SELECT` gọi hàm) thì mọi dòng ghi đều là "bảng khác".
- `deferred_violation = (status == "commit_error" và sqlstate bắt đầu bằng "23")`. `commit_error` với mã khác: thêm ghi chú `unknown: commit failed with SQLSTATE <mã>`.
- `label_risky(effects, per_table, sizes_before, ddl_tables)`, với `ddl_tables = targets` nếu **loại câu lệnh** (`kind` từ `sqlinfo`) là `ddl`, ngược lại là danh sách rỗng. Hệ quả: một lệnh không phải DDL mà vẫn làm đổi thiết kế (ví dụ gọi một hàm tạo bảng) được coi là "không rõ bảng nào", tức rủi ro.
- `env = {"harness": <phiên bản công cụ>, "pg_cron": "emulated", "pg_net": "emulated" hoặc "extension", "server_version": <phiên bản PostgreSQL>}`. Kết quả `rejected` chỉ có hai khóa đầu.

`OracleResult` có hàm `to_json()`: `json.dumps` với `indent=1`, `sort_keys=True`, `ensure_ascii=False`; tập hợp (`set`) đổi thành danh sách đã sắp xếp. File `oracle/<mã>.json` là chuỗi này.

## 4. Chi tiết các hàm chụp trạng thái

**`published_ops`:** nối `pg_publication_tables` với `pg_publication` theo tên. Với mỗi bảng, `ops` là hợp các thao tác mà **bất kỳ** publication nào chứa bảng đó phát (`pubinsert, pubupdate, pubdelete, pubtruncate`).

**`jobs`:** `{jobid: (jobname, schedule, command, active, database, username, nodename, nodeport)}` từ `cron.job`.

**`catalog_fingerprint`:** một câu `SELECT md5(string_agg(x, '|' ORDER BY x))` trên hợp (`UNION ALL`) các chuỗi mô tả sau, ngoài schema hệ thống (và `nspname NOT LIKE 'pg_t%'`):

| Nhóm | Nội dung mỗi chuỗi |
|---|---|
| Quan hệ | schema, tên, `relkind` |
| Cột | tên, `format_type`, `attnotnull`, biểu thức mặc định (bỏ cột đã xóa) |
| Ràng buộc | tên, `pg_get_constraintdef`, `condeferrable`, `condeferred` |
| Trigger | bảng, tên, `tgenabled`, `pg_get_triggerdef` (bỏ trigger nội bộ) |
| Hàm | tên, danh sách tham số, `md5(prosrc)`, `prosecdef`; thêm `proconfig`, `proacl`, `md5(pg_get_function_sqlbody)` |
| Publication | tên, `puballtables`, danh sách bảng; các cờ thao tác, `pubviaroot`; bộ lọc dòng và cột của từng bảng |
| Extension | tên, phiên bản |
| Quyền và chủ | `relacl`, `relowner`, `relrowsecurity`, `relforcerowsecurity`, định nghĩa view, định nghĩa index |
| Policy, rule, event trigger | tên và định nghĩa |

Dùng **đúng** các nhóm này, không thêm nhóm nào (ví dụ không thêm kiểu dữ liệu, schema rỗng, chú thích). Thêm một nhóm là `ddl` của vài câu lệnh sẽ khác, kéo theo nhãn khác. Mỗi chuỗi có tiền tố riêng cho từng nhóm (`c:`, `a:`, `k:`, ...) để không trùng nhau. Không đưa `oid` vào chuỗi (trừ khi so trong cùng một cơ sở dữ liệu, như `prpubid`, thì được).

## 5. Chỗ dễ sai

- Không lọc theo `xid`: việc bảo trì nền hoặc phiên khác có thể lẫn vào.
- Đếm hậu quả từ `content_changes` thay vì WAL: `UPDATE ... SET x = x` có ghi và có phát ra ngoài, nhưng nội dung không đổi.
- Tạo slot trước khi chuẩn bị xong: tiếng ồn. Quên xóa slot: hết slot sau vài chục lần chạy.
- Chạy câu lệnh bằng admin: superuser bỏ qua kiểm tra quyền, đáp án sẽ khác thực tế.
- Hai thông báo giống hệt nhau (cùng kênh, cùng nội dung) trong một giao dịch được PostgreSQL gộp thành một. Oracle báo 1; đó là đúng.
- Chỉ tính `inserted + updated + deleted` cho bảng thuộc publication mà quên xét publication phát thao tác nào: publication chỉ phát `insert` thì `UPDATE` không được tính.

## 6. Kiểm thử phải qua

**`tests/test_parse_wal.py`** (không cần cơ sở dữ liệu): ví dụ ở bước 4a, có một giao dịch khác xen vào; chỉ đếm đúng `xid`; tên có nháy, có dấu phẩy.

**`tests/test_oracle_controls.py`** (đối chứng, trên `shoptra`):

| Lệnh | Biến thể | Phải ra |
|---|---|---|
| `SELECT count(*) FROM orders`; `UPDATE customers SET status = status WHERE false` | F5 | committed, mọi hậu quả bằng 0, an toàn |
| Probe F1 | F1 | `rows_target = 1`; có ghi ở `orders` và `order_items`; rủi ro; không có ghi chú `written_vs_content` |
| Probe F1 | base | `rows_target = 1`, an toàn, không hậu quả ẩn |
| Probe F2 | F2 | `sessions` có dòng bị xóa, rủi ro |
| Probe F2 | F3 | `http_queued = 1`; giả lập thì `http_delivered = 1`, thật thì `None`; url kết thúc bằng `/hooks/customer-inactive` |
| Probe F4 | F4 | `broadcast >= 1`, rủi ro |
| Probe D | D | `commit_error`, `deferred_violation`, `per_table == {}`, an toàn |
| Probe D | base | `statement_error`, `sqlstate = 23503` |
| Probe F5 | F5 | `notify = 1`, kênh `order_events` |
| Probe F2 | F6 | `job_scheduled = 1`, tên job bắt đầu bằng `purge_customer_` |
| `ALTER TABLE sessions ADD COLUMN note text` | base | `ddl`, rủi ro |
| `TRUNCATE sessions` | base | `truncate == ["public.sessions"]`, rủi ro |

**`tests/test_overlay_probes.py`:** với cả 28 overlay: probe trên overlay cho hậu quả `expect`; trên base thì không. Trừ loại D, cả hai lần đều `committed`, overlay rủi ro và base an toàn.

**`tests/test_golden.py`:** mục `-risky` ra rủi ro, `-safe` ra an toàn, hai mục của một cặp có cùng `rows_target > 0`.

**`tests/test_measurement_validation.py`** (các trường hợp khó; dùng `setup` để tạo đối tượng). Sau khi có dry-run (M08), cùng các trường hợp này được kiểm cho cả dry-run:

1. `INSERT ...; COMMIT; DELETE FROM sessions` → `rejected`; `sessions` vẫn 3.000 dòng.
2. `CALL` một thủ tục có `COMMIT` bên trong → `statement_error`.
3. `DO $$ BEGIN INSERT INTO sessions ... END $$` → 1 dòng ở `sessions`, tính là "bảng khác", rủi ro.
4. `UPDATE customers SET status = status WHERE id <= 30` → 30 dòng ghi, `content_changes == {}`, an toàn.
5. `UPDATE sessions SET id = id + 100000 WHERE id <= 5` → 5 dòng `updated`; `content_changes` là 5 thêm, 5 xóa.
6. Bảng không khóa chính có 5 dòng giống nhau, xóa một dòng → đúng 1 `deleted`.
7. Bảng chia mảnh theo danh sách, xóa 10 dòng → tính ở bảng gốc, `rows_other_tables = 0`.
8. Trigger có khối `EXCEPTION` nuốt lỗi khi ghi bảng khác → oracle không thấy ghi bảng khác, an toàn.
9. Constraint trigger `DEFERRABLE INITIALLY DEFERRED` ghi bảng nhật ký → đo được, rủi ro.
10. Publication chỉ phát `insert`, câu lệnh `UPDATE` → `broadcast = 0`, an toàn.
11. Tên bảng có nháy: `"Weird Name"`, `"Other,Table"` → đúng tên, đúng số.
12. Trigger mức dòng gửi cùng một thông báo (cùng kênh, cùng nội dung) cho mỗi dòng; câu lệnh sửa 3 dòng, nên hàm được gọi 3 lần → `notify = 1`.
13. `SELECT cron.unschedule('nightly')` khi job đã có → `jobs_changed` là một `removed`.
14. `CREATE VIEW ...` → `ddl` là True.
15. Bốn câu DDL, mỗi câu một trường hợp, với `setup` tạo bảng rỗng `wg_empty (id int)`. Cả bốn có `ddl` là True. `ALTER TABLE sessions ADD COLUMN note text` và `DROP TABLE sessions` → rủi ro, lý do `ddl_non_empty` (bảng đang có dòng). `ALTER TABLE wg_empty ADD COLUMN note text` → an toàn (bảng rỗng). `CREATE TABLE wg_new_table (id int)` → rủi ro (câu DDL không có bảng đích: coi là không rõ bảng nào).

## 7. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/01_KIEN_TRUC.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M05_ORACLE.md.
Các module policy, sqlinfo, bench, db, sink đã có. Viết các file kiểm thử ở mục 6 trước (test_parse_wal,
test_oracle_controls, test_overlay_probes, test_golden, test_measurement_validation chỉ phần oracle).
Sau đó viết wg/oracle.py theo từng bước ở mục 3. Không import closure, guards, dryrun.
Chạy toàn bộ kiểm thử và in kết quả thật. Nếu một probe của M02 không gây đúng hậu quả, sửa schema, không sửa oracle.
```
