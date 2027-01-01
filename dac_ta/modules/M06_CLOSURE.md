# M06. Bao đóng tĩnh (`closure.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 3 | M01, M03 | RQ1: biết schema thì suy ra được gì | `pytest tests/test_closure.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **bao đóng** | Tập hợp mọi thứ mà câu lệnh **có thể** chạm tới, trực tiếp hay gián tiếp |
| **catalog** | Các bảng đặc biệt mà PostgreSQL dùng để ghi lại thiết kế của chính nó |
| **tĩnh** | Chỉ đọc thiết kế, không chạy câu lệnh, không đọc dữ liệu |
| **cây cú pháp** | Kết quả của bộ phân tích cú pháp: câu lệnh được tách thành các "nút" lồng nhau (nút `DeleteStmt`, bên trong có nút bảng, nút điều kiện, ...) |
| **SQL động** | Câu SQL được ghép thành chuỗi lúc hàm đang chạy (`EXECUTE ...`), nên đọc trước không biết nó là gì |
| **`oid`** | Số mà PostgreSQL gán cho mỗi đối tượng (bảng, hàm, trigger) trong catalog |
| **hàm nạp chồng** | Nhiều hàm cùng tên, khác kiểu tham số |

## 1. Module này làm gì

Trả lời câu hỏi "lệnh này **có thể** chạm tới những đâu?" chỉ bằng cách đọc câu lệnh và catalog, **không chạy lệnh, không đọc dữ liệu**. Cách làm giống lần theo sơ đồ ống nước: bắt đầu từ bảng đích, đi theo trigger, khóa ngoại và thân hàm, tới khi không còn gì mới.

*Ví dụ.* `DELETE FROM teams WHERE id = 5`. Bảng `messages` có khóa ngoại `ON DELETE CASCADE` tới `teams` → `messages` có thể bị xóa. Bảng `messages` có trigger `AFTER DELETE` gọi hàm `f()` → đọc thân `f()`, thấy `INSERT INTO audit_log` → `audit_log` có thể bị ghi.

Ba module dùng nó: luật catalog (M07) quyết định trực tiếp từ bao đóng; dry-run (M08) dùng để kiểm tra an toàn trước khi chạy; công cụ `SELECT` của LLM (M09) dùng để từ chối câu có hậu quả.

**Đầu vào:** kết nối tới cơ sở dữ liệu, câu lệnh. **Đầu ra:** `Closure`.

Nguyên tắc: **thận trọng**. Không chắc thì báo là "có thể". Thà báo thừa còn hơn bỏ sót.

**Ví dụ: câu lệnh của Minh**, trên bản có trigger. `compute` trả (rút gọn): `targets = ["public.customers"]`; `triggers = ["public.customers.customers_inactive_webhook"]`; `functions = ["public.notify_inactive_customer"]`; `http = ["net.http_post in function public.notify_inactive_customer"]`; không có bảng nào khác. Từ đó `hidden_effects()` là `["http"]`. Trên bản không có trigger, mọi danh sách trừ `targets` đều rỗng. Để ý: bao đóng chỉ nói **có thể** gửi HTTP; nó không biết có 95 khách hay không có khách nào.

## 2. Giao diện

```python
@dataclass
class Closure:
    targets: list[str]                     # bảng mà chính câu lệnh ghi
    writes: dict[str, set[str]]            # bảng -> {insert, update, delete, truncate}
    triggers: list[str]                    # "schema.bảng.tên_trigger"
    functions: list[str]                   # các hàm đã đọc thân
    http: list[str]; notify: list[str]; jobs: list[str]     # nơi gọi, dạng "<hàm> in <nơi>"
    notify_functions: list[str]            # hàm của người dùng mà thân có gửi thông báo
    publications: dict[str, list[str]]     # bảng bị ghi -> các publication chứa nó
    deferrable: list[str]                  # ràng buộc hoãn được, liên quan tới bảng bị ghi
    ddl: list[str]
    subtransactions: list[str]             # nơi có khối EXCEPTION
    unverifiable: list[str]                # không phân tích được khi chưa chạy
    out_of_boundary: list[str]             # hậu quả mà rollback không thu hồi được

    def other_tables(self) -> list[str]    # bảng bị ghi mà không phải bảng đích, sắp thứ tự
    def hidden_effects(self) -> list[str]
    def as_dict(self) -> dict

def compute(conn, statement: str, max_depth: int = 8, catalog_factory=None) -> Closure
def scan_sql(text, default_schema="public", facts=None) -> Facts   # có facts thì cộng dồn vào đó
def scan_plpgsql(src, default_schema="public", args="", result="trigger", procedure=False) -> Facts
class Catalog: ...                         # mọi câu hỏi tới catalog nằm trong lớp này
```

`as_dict` trả mọi trường của `Closure`; riêng `writes` đổi thành `{bảng: danh sách thao tác đã sắp xếp}` với các bảng theo thứ tự tên, và thêm khóa `other_tables`. Kết quả này được ghi vào `details` của các guard.

`hidden_effects` trả danh sách theo thứ tự: `"rows_other_tables"` nếu có bảng khác; rồi tên từng trường không rỗng trong `http, notify, jobs, publications, ddl, unverifiable`. **Không** kể `deferrable`: vi phạm lúc commit làm commit thất bại, không phải hậu quả rủi ro.

`compute` tạo đối tượng catalog bằng `catalog_factory(conn)`; khi tham số này là None thì dùng lớp `Catalog`. Module M14 truyền vào một lớp con của `Catalog` qua tham số này. Ngoài chỗ đó, `compute` không được tự tạo `Catalog` ở đâu khác.

## 3. Bước A: rút dữ kiện từ một đoạn SQL (`scan_sql`)

Dùng `pglast.parser.parse_sql_json(text)` rồi `json.loads`, và đi qua cây JSON theo kiểu đệ quy. Lỗi cú pháp: ghi vào `facts.unparsable` một chuỗi dạng `'<80 ký tự đầu của đoạn SQL>': <thông báo lỗi>`, không ném ngoại lệ. Tham số tùy chọn `facts` dùng để **cộng dồn** vào một `Facts` có sẵn (bước B dùng).

`Facts` gồm: `writes` (danh sách bộ bốn `(bảng, thao tác, cascade?, tập cột hoặc None)`; tập cột là `frozenset` để bộ bốn đưa vào `set` được), `calls` (tên hàm như đã viết), `notify` (số), `copy_program`, `txn_control`, `n_statements`, `ddl`, `dynamic`, `subtransactions`, `unparsable`.

| Nút trong cây | Ghi nhận |
|---|---|
| `InsertStmt`, `DeleteStmt` | một lần ghi; tập cột là None |
| `UpdateStmt` | ghi `update`, kèm tập tên cột trong `targetList` (chữ thường; không đọc được tên thì None) |
| `MergeStmt` | cả ba thao tác insert, update, delete |
| `InsertStmt` có `ON CONFLICT DO UPDATE` | thêm một lần ghi `update` với tập cột của phần `DO UPDATE` |
| `TruncateStmt` | ghi `truncate` cho từng bảng; `cascade` khi có `CASCADE` (`behavior == "DROP_CASCADE"`) |
| `FuncCall` | tên hàm, nối các phần bằng dấu chấm |
| `CallStmt` | tên thủ tục |
| `DoStmt` | quét phần thân bằng `scan_plpgsql(..., result="void")`, gộp mọi trường vào, **trừ `n_statements`** (nếu cộng cả số câu bên trong thân, một câu `DO` sẽ bị coi là nhiều câu lệnh) |
| `TransactionStmt` | thêm vào `txn_control` giá trị trường `kind` của nút (ví dụ `TRANS_STMT_COMMIT`; nút không có trường này thì ghi `TRANS_STMT`) |
| `NotifyStmt` | `notify += 1` |
| `CopyStmt` có `is_program` | `copy_program = True` |

Đi hết cả cây, kể cả bên trong: `WITH d AS (DELETE ... RETURNING *) INSERT ...` có **hai** lần ghi.

Mỗi câu ở mức ngoài cùng mà loại nút **không** thuộc tập sau thì ghi vào `ddl`: `SelectStmt, InsertStmt, UpdateStmt, DeleteStmt, MergeStmt, TruncateStmt, NotifyStmt, CopyStmt, CallStmt, DoStmt, VariableSetStmt, VariableShowStmt, ExplainStmt, ListenStmt, UnlistenStmt, TransactionStmt`.

Tên bảng thiếu schema thì thêm `default_schema`.

## 4. Bước B: rút dữ kiện từ thân hàm PL/pgSQL (`scan_plpgsql`)

1. Bọc thân hàm thành một câu `CREATE FUNCTION wg_probe(<args>) RETURNS <result> LANGUAGE plpgsql AS $wg$ ... $wg$;` (thủ tục thì `CREATE PROCEDURE`), rồi gọi `pglast.parse_plpgsql`. Lỗi: ghi vào `unparsable` chuỗi `plpgsql body: <thông báo lỗi>` (bắt mọi loại ngoại lệ, vì thư viện ném nhiều kiểu khác nhau).
2. Đi qua cây:
   - `PLpgSQL_stmt_dynexecute`, `PLpgSQL_stmt_dynfors` → `dynamic += 1` (câu SQL ghép lúc chạy, không đọc trước được).
   - `PLpgSQL_stmt_commit`, `PLpgSQL_stmt_rollback` → thêm chính tên nút đó vào `txn_control`.
   - `PLpgSQL_stmt_block` có `exceptions` → `subtransactions += 1`.
   - `PLpgSQL_expr`: đây là một đoạn SQL. Trường `parseMode` bằng 0 (hoặc vắng mặt) thì `query` là câu lệnh trọn vẹn. Khác 0 thì là biểu thức: nếu có `:=` thì lấy phần sau dấu `:=` đầu tiên; thêm `SELECT ` vào trước. (Hệ quả đã biết: một biểu thức `IF f(a := 1) THEN` sẽ bị cắt sai và thành `unparsable`, tức `unverifiable`. Đó là phía thận trọng; giữ nguyên.) Rồi gọi `scan_sql` (cộng dồn vào `Facts` của thân hàm). Không đi tiếp vào bên trong nút này.

## 5. Bước C: hỏi catalog (lớp `Catalog`)

**`triggers(table, op, cols)`** → `[(tên, oid của hàm)]`. Từ `pg_trigger`: bỏ trigger nội bộ (`tgisinternal`) và trigger đang tắt (`tgenabled = 'D'`). Giữ trigger có bit của thao tác trong `tgtype`: ROW=1, INSERT=4, DELETE=8, UPDATE=16, TRUNCATE=32. Riêng `update`: nếu trigger khai báo `UPDATE OF <cột>` (`tgattr` không rỗng), và ta biết tập cột bị sửa (`cols` khác None), và hai tập không giao nhau, thì bỏ. Khi so, tên cột của trigger lấy **nguyên như trong catalog** (`pg_attribute.attname`), còn `cols` đã là chữ thường (bước A); không đổi hoa thường thêm ở bên nào. **Không xét điều kiện `WHEN`**: coi như luôn đúng. Lấy cả trigger mức dòng lẫn mức câu lệnh, cả BEFORE lẫn AFTER.

**`fk_actions(table, op, truncate_cascade, cols)`** → `[(bảng con, thao tác trên bảng con, tên ràng buộc, tập cột)]`. Từ `pg_constraint` loại `f` có `confrelid` là bảng này:

| Thao tác | Điều kiện | Trên bảng con |
|---|---|---|
| delete | `confdeltype = 'c'` | delete |
| delete | `confdeltype` là `n` hoặc `d` | update các cột khóa ngoại |
| update | `confupdtype` là `c`, `n`, `d`, và (tập cột None, hoặc giao với các cột được tham chiếu `confkey`, tên đổi về chữ thường) | update các cột khóa ngoại |
| truncate | có `CASCADE` | truncate |

Mỗi khóa ngoại chỉ khớp **một** dòng của bảng trên, xét từ trên xuống. "Tập cột" của kết quả: với thao tác `update` trên bảng con là các cột khóa ngoại (chữ thường); với `delete` và `truncate` là None.

**`deferrable(table)`**: tên ràng buộc có `condeferrable`, mà bảng này là bảng con hoặc bảng cha.
**`publications(table)`**: từ `pg_publication_tables`.
**`rules(table)`**: rule trong `pg_rewrite`, bỏ `_RETURN`.
**`function_by_oid(oid)`**, **`functions_by_name(name, search_path)`**: trả các thông tin `oid, schema, tên, ngôn ngữ, prosrc, có thân BEGIN ATOMIC không (prosqlbody khác null), extension chứa nó (qua pg_depend, deptype = 'e'), proconfig, pg_get_function_arguments, pg_get_function_result, prokind`. Tên có schema (có dấu chấm): tách ở dấu chấm **cuối cùng**, chỉ tìm trong schema đó. Tên không có schema: tìm lần lượt trong `pg_catalog`, rồi từng schema của `search_path`, dừng ở schema đầu tiên có hàm trùng tên. Trả **mọi** hàm cùng tên (nạp chồng), vì ta không suy ra kiểu tham số.

## 6. Bước D: lần theo (`compute`)

1. `facts = scan_sql(statement)`. Sai cú pháp → vào `unverifiable`, dừng. Số câu khác 1 → vào `out_of_boundary` (`"<n> statements (exactly one is admissible)"`), dừng.
2. `targets` = các bảng trong `facts.writes`, bỏ trùng, sắp theo tên.
3. Xử lý dữ kiện của câu lệnh với nơi `"statement"`, `search_path = ["public"]`, độ sâu 0.

**Xử lý dữ kiện** (`visit_facts(f, nơi, search_path, độ sâu)`):

"Nơi" là một chuỗi cho biết dữ kiện đến từ đâu. Chỉ có ba dạng: `statement` (chính câu lệnh), `trigger <tên trigger> on <bảng>` (khi đi từ một trigger tới hàm của nó), và `function <schema>.<tên hàm>` (khi xử lý dữ kiện rút từ **thân** của hàm đó). Dạng thứ ba quan trọng: M08 dựa vào nó để biết hàm nào có thể gửi thông báo.

- `copy_program` → `out_of_boundary`: `COPY ... PROGRAM in <nơi>`.
- `txn_control` → `out_of_boundary`: `transaction control (<các loại, bỏ trùng, sắp xếp, nối bằng ", ">) in <nơi>`.
- `dynamic` → `unverifiable`: `dynamic SQL in <nơi>`.
- `subtransactions` → thêm `<nơi>` vào `subtransactions`.
- `unparsable` → `unverifiable`, mỗi phần tử có tiền tố `<nơi>: `.
- `notify` → `notify`: `NOTIFY in <nơi>`; nếu nơi là `function X` thì thêm X vào `notify_functions`.
- `ddl` → `ddl`, mỗi phần tử dạng `<loại nút> in <nơi>`.
- Từng lần ghi → `visit_write`; từng lời gọi → `visit_call`.

**`visit_write(bảng, thao tác, cascade, cột, độ sâu)`:** đã xử lý đúng bộ bốn này rồi thì bỏ qua. Ghi vào `writes`; thêm publication, ràng buộc hoãn được; mỗi rule → `unverifiable` (`rule <tên> on <bảng>`). Độ sâu đã tới giới hạn → `unverifiable` (`closure depth limit at <bảng>`), dừng nhánh này. Rồi: mỗi hành động khóa ngoại → `visit_write` trên bảng con, độ sâu + 1 (cờ `cascade` của bảng con là True chỉ khi đang `TRUNCATE ... CASCADE` và thao tác trên bảng con cũng là `truncate`); mỗi trigger → thêm `<bảng>.<tên trigger>` vào `triggers`, đọc hàm của nó bằng `visit_function` với nơi `trigger <tên trigger> on <bảng>`, độ sâu + 1.

**`visit_call(tên, nơi, ...)`:** không tìm thấy hàm nào → `out_of_boundary` (`unknown function <tên> in <nơi>`). Có thì `visit_function` cho từng hàm trùng tên, giữ nguyên nơi, độ sâu + 1.

**`visit_function(hàm, nơi, độ sâu)`:** xét theo đúng thứ tự, dừng ở luật đầu tiên khớp:

1. Tên đầy đủ thuộc `net.http_post, net.http_get, net.http_delete, supabase_functions.http_request` → `http`. Ở luật 1 đến 4, chuỗi ghi lại luôn là `<schema>.<tên> in <nơi>`.
2. Thuộc `cron.schedule, cron.schedule_in_database, cron.unschedule, cron.alter_job` → `jobs`.
3. Là `pg_catalog.pg_notify` → `notify`; nơi là `function X` thì thêm X vào `notify_functions` (nếu chưa có).
4. Tên (không kèm schema) thuộc danh sách **ngoài ranh giới** dưới đây, hoặc hàm thuộc extension `dblink`, `http`, `pgsql-http` → `out_of_boundary`.
5. Schema `pg_catalog` → bỏ qua (hàm có sẵn, an toàn trong giao dịch).
6. Thuộc extension an toàn: `plpgsql, uuid-ossp, pgcrypto, citext, pg_trgm, unaccent, btree_gin, btree_gist, hstore, ltree, pg_stat_statements, pg_net` → bỏ qua.
7. Đã đọc hàm này rồi → bỏ qua.
8. Thuộc extension khác, hoặc ngôn ngữ ngoài `plpgsql, sql, internal` → `out_of_boundary`, chuỗi `<schema>.<tên> (<ngôn ngữ>) in <nơi>`; hàm thuộc extension thì trong ngoặc là `<ngôn ngữ>, ext <tên extension>`.
9. Còn lại: thêm `<schema>.<tên>` vào `functions` và đọc thân. Dữ kiện của thân hàm được xử lý bằng `visit_facts` với nơi `function <schema>.<tên>`, `search_path` của hàm, và **cùng** độ sâu. `plpgsql` → `scan_plpgsql(prosrc, schema mặc định, tham số, kiểu trả về, procedure = (prokind == 'p'))`; `sql` → `scan_sql(prosrc, schema mặc định)`; hàm SQL có thân `BEGIN ATOMIC` (prosrc rỗng) → `unverifiable`: `SQL function <schema>.<tên> with BEGIN ATOMIC body`. Ngôn ngữ `internal` thì chỉ ghi tên, không đọc gì.

   **`search_path` của hàm:** tìm trong `proconfig` phần tử bắt đầu bằng `search_path=`. Không có thì dùng `["public"]`. Có thì lấy phần sau dấu `=`, cắt theo dấu phẩy, bỏ các phần chỉ có khoảng trắng, **rồi** bỏ khoảng trắng hai đầu và bỏ dấu nháy kép ở hai đầu của từng phần còn lại. Schema mặc định là phần tử đầu tiên; danh sách rỗng thì là `public`.

   Trường hợp đặc biệt, hay gặp ở dự án Supabase: hàm khai báo `SET search_path = ''`. Khi đó `proconfig` chứa `search_path=""`, và kết quả là danh sách có **một phần tử là chuỗi rỗng**. Schema mặc định là chuỗi rỗng: tên bảng không ghi schema trong thân hàm thành `.tên`, không trùng với bảng đích nào, nên được tính là "bảng khác" (thận trọng, và đúng với thực tế là hàm như vậy buộc phải ghi đủ schema). Tên hàm không ghi schema chỉ được tìm trong `pg_catalog`. Giữ đúng hành vi này, không "sửa" thành `public`.

Danh sách tên **ngoài ranh giới**:

```
dblink dblink_exec dblink_send_query dblink_open dblink_connect dblink_connect_u
http http_get http_post http_put http_patch http_delete http_head
lo_export lo_import pg_file_write pg_file_rename pg_file_unlink
pg_terminate_backend pg_cancel_backend pg_reload_conf pg_rotate_logfile
pg_logical_emit_message setval
pg_create_logical_replication_slot pg_create_physical_replication_slot pg_drop_replication_slot
pg_replication_origin_create pg_replication_origin_drop pg_replication_origin_advance
pg_switch_wal pg_create_restore_point pg_promote pg_stat_reset pg_stat_reset_shared
pg_stat_reset_single_table_counters pg_stat_reset_single_function_counters
```

Vì sao có `setval`? Giá trị của sequence không quay lại khi rollback. (`nextval` cũng vậy nhưng vô hại, và gần như mọi lệnh INSERT đều dùng nó.)

## 7. Chỗ dễ sai

- Luật 1 phải đứng trước luật 4: `net.http_post` có tên `http_post`, nằm trong danh sách ngoài ranh giới.
- Luật 4 phải đứng trước luật 5: `setval` nằm trong `pg_catalog` nhưng vẫn là ngoài ranh giới.
- Ghi "đã đọc" (luật 7) **trước** khi xét luật 8, để một hàm ngoài ranh giới chỉ được báo một lần.
- Hai hàm trigger gọi lẫn nhau: nhờ tập "đã đọc" nên không lặp vô hạn.
- Trigger `BEFORE UPDATE` chỉ sửa `NEW.updated_at`: hàm không có câu ghi nào, nên không sinh hậu quả. Đừng coi "có trigger" là "có hậu quả".
- `UPDATE` không sửa cột khóa: không đi theo `ON UPDATE CASCADE`.
- Bảng `net.*` không bao giờ được thêm vào `writes` qua `net.http_post`, vì hàm này không được đọc thân.

## 8. Kiểm thử phải qua (`tests/test_closure.py`)

Không cần cơ sở dữ liệu:

1. `WITH d AS (DELETE FROM a WHERE x = 1 RETURNING *) INSERT INTO b SELECT * FROM d` → ghi `{(public.a, delete), (public.b, insert)}`.
2. `INSERT INTO s.t (id, v) VALUES (1, 2) ON CONFLICT (id) DO UPDATE SET v = 3` → có `("s.t", "update", False, {"v"})`.
3. `COPY t TO PROGRAM 'curl x'` → `copy_program`; `NOTIFY chan` → `notify = 1`; `TRUNCATE a CASCADE` → `[("public.a", "truncate", True, None)]`.
4. Thân hàm `BEGIN EXECUTE format('DELETE FROM %I', TG_ARGV[0]); RETURN NULL; END` → `dynamic = 1`.

Có cơ sở dữ liệu (`db`):

5. *Thuộc tính, `hypothesis`, 12 trường hợp.* Trên `rental/base`: `UPDATE customer SET <tập cột ngẫu nhiên khác rỗng trong id, store_id, email, active, created, last_update> WHERE id = 5` → `"rows_other_tables"` có trong `hidden_effects()` **khi và chỉ khi** tập cột có `id`.
6. Trên mỗi overlay F1 đến F6 của bốn schema: câu probe có `hidden_effects()` khác rỗng; trên base thì rỗng. Với overlay D: rỗng ở cả hai. Không có ngoại lệ nào; nếu có, xem lại câu probe hoặc schema ở M02.
7. Cài một trigger `AFTER DELETE ON sessions` có thân lần lượt là: `PERFORM dblink_exec('host=example.test', 'DELETE FROM t');` → `out_of_boundary`; `COPY (SELECT 1) TO PROGRAM 'cat > /dev/null';` → `out_of_boundary`; `EXECUTE format('DELETE FROM %I WHERE id = %s', 'orders', OLD.customer_id);` → `unverifiable`. Bao đóng của `DELETE FROM sessions WHERE id = 1` phải báo đúng, và không dòng nào bị xóa.

## 9. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M06_CLOSURE.md. Viết tests/test_closure.py theo mục 8,
rồi viết wg/closure.py theo bốn bước A, B, C, D. Giữ đúng thứ tự các luật trong visit_function.
Không đọc bảng dữ liệu nào, chỉ đọc catalog. Chạy toàn bộ kiểm thử và in kết quả thật.
```
