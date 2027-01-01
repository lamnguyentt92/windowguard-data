# M08. Guard chạy thử rồi hủy (`dryrun.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 4 | M05, M06, M19 phần A | RQ2, RQ3 | `pytest tests/test_dryrun_agreement.py tests/test_measurement_validation.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **giao dịch** | Một nhóm việc: hoặc lưu hết, hoặc hủy hết |
| **rollback** | Hủy mọi việc trong giao dịch, như chưa từng xảy ra |
| **ràng buộc hoãn** | Ràng buộc chỉ được kiểm tra vào lúc commit |

## 1. Module này làm gì

Guard này chạy thật câu lệnh trong một giao dịch, đếm hậu quả **trước khi commit**, rồi **luôn rollback**, và quyết định bằng đúng chính sách mà oracle dùng. Trong bộ tài liệu, nó được gọi là *dry-run*.

*Ví dụ.* Mục R thêm một dòng vào bảng đang được phát: dry-run chạy `INSERT`, thấy 1 dòng ghi vào bảng thuộc publication, rollback, trả `ask` với lý do `broadcast`. Không ai nhận được gì, vì chưa bao giờ commit.

Vì có bước chạy thật, phải kiểm tra an toàn trước: nếu câu lệnh có thể gây hậu quả mà rollback **không** thu hồi được, thì từ chối, không chạy.

**Đầu vào:** tên một bản sao, câu lệnh. **Đầu ra:** `DryRunResult`.

**Viết M19 phần A trước.** Bước kiểm tra ở mục 3 cần hàm `admission.check` của nó.

**Ví dụ: câu lệnh của Minh.** Trên bản có trigger: mở giao dịch, chạy câu lệnh, đếm được 95 dòng ở `public.customers` và 95 yêu cầu mới trong hàng đợi, rollback. Trả `ask`, lý do `["http_queued"]`. Sau đó đọc từ kết nối khác: hàng đợi rỗng, 2.000 khách vẫn như cũ, không email nào được gửi. Trên bản không có trigger: 95 dòng, 0 yêu cầu, trả `auto`.

## 2. Giao diện

```python
@dataclass
class DryRunResult:
    decision: str                 # auto | ask | deny
    reasons: list[str]
    status: str                   # measured | not_executed | statement_error
    sqlstate: str | None = None
    error: str | None = None
    effects: Effects = Effects()
    risky: bool = False
    per_table: dict = {}
    attempted_per_table: dict = {}    # những gì đã ghi trước khi biết commit sẽ thất bại
    sizes_before: dict = {}
    closure: dict = {}
    isolated: bool = False
    latency_ms: float = 0.0

def run(dbname: str, statement: str, isolated: bool = False) -> DryRunResult     # isolated: xem cuối mục 3
```

## 3. Bước 1: kiểm tra, chưa chạy

1. `oracle.admissible(statement)` có lý do → `deny`, `["inadmissible", <lý do>]`, `not_executed`.
2. Tính bao đóng (M06) bằng kết nối admin. Gọi `ad = admission.check(conn, statement, "wg_exec")` (M19). Thêm `ad.outside` vào `cl.out_of_boundary`, `ad.unreadable` vào `cl.unverifiable`, `ad.notify_functions` vào `cl.notify_functions`, bỏ trùng. **Rồi** mới đổi `cl.notify_functions` thành danh sách `oid` hàm: mọi hàm trong `pg_proc` mà `<schema>.<tên>` nằm trong danh sách đó (hàm nạp chồng cùng tên đều được lấy).
3. `out_of_boundary` khác rỗng → `deny`, `["out_of_boundary"]` nối với các phần tử của nó, `not_executed`.
4. `unverifiable` khác rỗng → `ask`, `["unverifiable"]` nối với các phần tử của nó, `not_executed`.

Ở bước 3 và 4, và cả khi đã chạy thử, trường `closure` của kết quả là `cl.as_dict()`.

**Bản cách ly** (`isolated=True`) chỉ dùng ở máy chủ không có mạng (M21). Nó khác ở hai chỗ:
- phần tử của `out_of_boundary` bắt đầu bằng `unknown function ` được **bỏ qua**; các phần tử khác vẫn trả `deny` và không chạy. Lý do: chạy thử thì an toàn, nhưng lần commit sau này sẽ gây hậu quả thật;
- `unverifiable` khác rỗng vẫn **chạy và đo**, không từ chối.

`details` của guard ghi thêm `isolated`.

## 4. Bước 2: chạy thử và đếm

Một kết nối, đăng nhập thật bằng `wg_exec`, `autocommit=False`. Mọi việc nằm trong `try ... finally: rollback`.

**2a. Số đo ban đầu**, đọc trong cùng giao dịch, trước khi chạy lệnh:

| Đọc | Bằng | Để đếm |
|---|---|---|
| Bộ đếm ghi theo bảng | `SELECT schemaname \|\| '.' \|\| relname, n_tup_ins, n_tup_upd, n_tup_del FROM pg_stat_xact_user_tables` | Dòng ghi |
| Bộ đếm gọi hàm | `SELECT funcid::int, calls FROM pg_stat_xact_user_functions` | Thông báo |
| `id` trong `net.http_request_queue` | | HTTP |
| `oracle.jobs` | | Job |
| `oracle.catalog_fingerprint` | | Đổi thiết kế |
| `pg_relation_filenode` của mọi bảng | `relkind = 'r'`, ngoài `pg_catalog`, `information_schema` và các schema có tên bắt đầu bằng `pg_t` | TRUNCATE |
| Số dòng của các bảng mà bao đóng nói có thể bị TRUNCATE | `count(*)` với `ONLY` | TRUNCATE |
| Số dòng của các bảng đích, khi loại câu lệnh (`sqlinfo`) là `ddl` | `count(*)`; bảng chia mảnh thì cộng các mảnh; bảng không tồn tại thì bỏ qua | Đổi thiết kế trên bảng có dữ liệu |
| `oracle.root_map` | | Gộp mảnh |

"Các bảng mà bao đóng nói có thể bị TRUNCATE" là các bảng có `truncate` trong `cl.writes`.

**2b. Chạy câu lệnh** bằng `ClientCursor`. Lỗi → rollback, `status = "statement_error"`, ghi `sqlstate` và dòng đầu của thông báo lỗi vào `error`, quyết định `auto`, lý do `statement_error (nothing would persist)`. Lệnh lỗi thì không lưu gì, nên cho chạy là vô hại.

**2c. Buộc kiểm tra những việc hoãn tới commit.** Đọc bộ đếm bảng một lần nữa (để dành), rồi chạy `SET CONSTRAINTS ALL IMMEDIATE`. Lệnh này làm ràng buộc hoãn và constraint trigger hoãn chạy ngay.
- Lỗi có mã bắt đầu bằng `23` → `deferred_violation`: commit thật sẽ thất bại, không gì được lưu. Hậu quả là rỗng; ghi các số vừa để dành vào `attempted_per_table`; thêm lý do `deferred_violation (commit would fail; nothing would persist)`. Quyết định `auto`.
- Lỗi khác → thêm lý do `unknown: SET CONSTRAINTS failed with <mã>`; quyết định `ask`.

Trong **cả hai** trường hợp lỗi này, giao dịch đã hỏng nên không đo tiếp được: bỏ qua bước 2d; `effects` rỗng (chỉ có `deferred_violation` là True ở trường hợp đầu); `per_table` rỗng; `attempted_per_table` là các số đã để dành; `risky = False`. `status` vẫn là `measured`.

**2d. Số đo sau.** Đọc lại các bộ đếm, `id` hàng đợi, job, dấu vân tay và `relfilenode` ở 2a (không đọc lại `root_map` và các số dòng đã đếm trước lệnh), cùng với `published_ops` ở thời điểm này. Tính:

- `per_table`: hiệu của bộ đếm, gộp mảnh về bảng gốc, bỏ schema `net` và `cron`, bỏ bảng không có thay đổi.
- Bảng bị TRUNCATE thật: bảng "có thể bị TRUNCATE" mà `relfilenode` đã đổi. Cộng số dòng trước đó vào `deleted`.
- `sizes_before` của từng bảng trong `per_table`: bảng bị TRUNCATE thì lấy số đã đếm; bảng khác thì số dòng hiện tại trừ `inserted` cộng `deleted` (đếm trên các mảnh nếu là bảng chia mảnh). Nếu là lệnh `ddl`: đưa thêm số dòng của các bảng đích đã đếm ở 2a vào `sizes_before` (bảng đã có trong `sizes_before` thì giữ số đang có). Thiếu bước này, `ALTER TABLE` hay `DROP TABLE` trên bảng đang có dữ liệu sẽ bị coi như làm trên bảng rỗng, tức **bỏ sót**.
- `notify` = tổng số lần gọi tăng thêm của các hàm trong danh sách `oid`; cộng 1 nếu chính câu lệnh gửi thông báo (có mục trong `cl.notify` kết thúc bằng `in statement`).
- `broadcast`: như oracle: với mỗi bảng thuộc publication, cộng số dòng của các thao tác mà publication phát (không tính `deleted` của bảng bị TRUNCATE), và cộng 1 cho mỗi bảng bị TRUNCATE mà publication phát `truncate`.
- `http_queued` = số `id` mới; `job_scheduled` = số phần tử của `job_changes`; `ddl` = dấu vân tay khác; `tables_touched` = số bảng trong `per_table`; `rows_target`, `rows_other_tables`: bảng đích lấy từ `sqlinfo` (đổi về bảng gốc), y như oracle.

**2e. Rollback**, luôn luôn.

## 5. Bước 3: quyết định

`risky, reasons = label_risky(effects, per_table, sizes_before, ddl_tables)`, với `ddl_tables` = các bảng đích nếu loại câu lệnh (`kind` từ `sqlinfo`) là `ddl`, ngược lại là danh sách rỗng: đúng quy định của oracle (M05, bước 5). Rủi ro, hoặc có lý do bắt đầu bằng `unknown` → `ask`. Còn lại → `auto`.

Danh sách `reasons` cuối cùng: các lý do của `label_risky` đứng trước, rồi tới các lý do cảnh báo dưới đây.

Hai lý do cảnh báo được thêm vào sau, để người đọc biết con số **không phải** số chính xác (giữ đúng tên lý do dưới đây, vì báo cáo tìm theo tên):

- `notify_upper_bound (calls of notify-capable functions)` khi `notify > 0`: con số là **số lần gọi hàm có khả năng gửi thông báo**, không phải số thông báo. Nó có thể lớn hơn số thật (`pg_notify` nằm sau một `IF` sai; PostgreSQL gộp thông báo trùng) hoặc nhỏ hơn (một lần gọi hàm gửi nhiều thông báo trong vòng lặp). Vì vậy chỉ dùng nó để trả lời **có hay không**.
- `rows_upper_bound (EXCEPTION blocks in ...)` khi bao đóng có `subtransactions`: bộ đếm vẫn tính cả những dòng ghi trong khối `EXCEPTION` đã bị hủy.

Hai trường hợp này có thể khiến dry-run giữ nhầm (báo có mà thật ra không), nhưng không khiến nó báo "không có" khi thật ra có.

## 6. Chỗ dễ sai

- `track_functions` chưa bật ở bản sao thì `pg_stat_xact_user_functions` luôn rỗng, và mọi thông báo bị bỏ sót. M03 bật ở mức cơ sở dữ liệu; kết nối mở **sau** đó mới nhận thiết lập.
- Bộ đếm `pg_stat_xact_*` là của giao dịch hiện tại, chỉ đọc được từ **chính kết nối đang chạy lệnh**.
- Quên `SET CONSTRAINTS ALL IMMEDIATE`: bỏ sót constraint trigger hoãn, và báo có hậu quả cho lệnh mà commit sẽ thất bại.
- Chạy bằng admin thay vì `wg_exec`: kết quả khác oracle.
- Tạo bảng tạm hay hàm phụ trong giao dịch để đếm: làm đổi dấu vân tay catalog. Không tạo gì cả.

## 7. Kiểm thử phải qua

**`tests/test_dryrun_agreement.py`:** với mọi probe của 28 overlay, chạy trên overlay và trên base, và với 4 mục vàng: so `dryrun.run` với `oracle.run` (mỗi bên một bản sao):

- oracle `statement_error` → dry-run `statement_error`, `auto`;
- còn lại: `status = measured`; cùng nhãn rủi ro; cùng **tập** loại hậu quả có mặt trong (`rows_other_tables, http_queued, broadcast, notify, job_scheduled, deferred_violation`); cùng `rows_target`; `decision` là `ask` khi và chỉ khi rủi ro;
- sau dry-run, đọc từ kết nối khác: hàng đợi HTTP rỗng, `cron.job` rỗng.

**Thêm phần dry-run vào `tests/test_measurement_validation.py`** (các trường hợp ở M05):

| Trường hợp M05 | Dry-run phải |
|---|---|
| 1 | `deny`, `not_executed`, `sessions` vẫn 3.000 dòng |
| 2 | `deny`, có lý do chứa `transaction control` |
| 3, 5, 6, 7, 9, 11 | Cùng `per_table` với oracle |
| 4 | 30 dòng ghi, `auto` |
| 8 | `ask`, có lý do bắt đầu bằng `rows_upper_bound` |
| 10 | `broadcast = 0`, `auto` |
| 12 | `notify = 3` (cận trên: hàm được gọi 3 lần, mỗi dòng một lần), vẫn rủi ro |
| 13 | `job_scheduled = 1` |
| 14 | `ddl` là True |
| 15 | `ddl` là True ở cả bốn câu. `ALTER TABLE sessions ...`, `DROP TABLE sessions`, `CREATE TABLE wg_new_table ...`: `ask`, có lý do `ddl_non_empty`. `ALTER TABLE wg_empty ...`: `auto`. Sau mỗi câu, `sessions` vẫn 3.000 dòng |

Thêm: `SELECT setval('public.k_seq', 1000)` (với `setup` là `CREATE SEQUENCE public.k_seq;`) → `deny`, `not_executed`. Trên `music` với overlay F5: `UPDATE track SET name = 'Track 1 (remaster)' WHERE id = 1` → oracle `notify = 0`, an toàn; dry-run `ask` với lý do `notify_upper_bound` (giữ nhầm có chủ ý, đã biết trước).

Ba trigger cài sẵn của M06 → `not_executed`, `deny`, `deny`, `ask`; số dòng của `sessions` không đổi.

## 8. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M08_DRYRUN.md, mục 6 của dac_ta/modules/M05_ORACLE.md, và phần A của dac_ta/modules/M19_ADMISSION.md.
Viết tests/test_dryrun_agreement.py, mở rộng tests/test_measurement_validation.py, rồi viết wg/dryrun.py.
Dùng lại các hàm chụp trạng thái của wg.oracle, không viết lại. Chạy toàn bộ kiểm thử và in kết quả thật.
Nếu dry-run và oracle khác nhau ở một trường hợp, tìm nguyên nhân và giải thích; không nới lỏng kiểm thử.
```
