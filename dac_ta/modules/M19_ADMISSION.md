# M19. Kiểm tra trước khi chạy thử (`admission.py`), ba mức, bản cách ly và các ca thử

## 1. Module này làm gì

Dry-run chạy thật rồi hủy. Nó chỉ an toàn khi mọi việc câu lệnh làm **đều hủy được**. Có những việc không hủy được: gửi lệnh qua một kết nối khác (`dblink`), ghi file ra đĩa của máy chủ, ghi một thông điệp không thuộc giao dịch vào nhật ký. Nếu dry-run chạy một câu như vậy thì chính nó gây ra hậu quả mà ta muốn tránh.

M08 đã có một bước kiểm tra: tính bao đóng, gặp đường đi tới những việc đó thì từ chối. Module này trả lời câu hỏi **bước kiểm tra đó đủ chưa?** Nó gồm:

1. Một bước kiểm tra **kỹ hơn**: theo cả những đoạn code mà PostgreSQL **chạy ngầm** khi ghi (giá trị mặc định, ràng buộc `CHECK`, policy, chỉ mục...).
2. Ba **mức kiểm tra**, để so với nhau.
3. Bản dry-run **cách ly**: chạy trên một bản sao dùng một lần, ở máy chủ không có mạng.
4. Bộ **ca thử** 144 file cố ý làm khó bước kiểm tra, và 20 câu **thử chính sách**.

*Ví dụ.* Bảng `orders` có cột `code text DEFAULT gen_code()`, và `gen_code()` gọi `dblink_exec(...)`. Câu `INSERT INTO orders (id) VALUES (1)` không hề nhắc tới hàm đó, bảng không có trigger nào, nên bao đóng của M06 không thấy gì. Nhưng PostgreSQL vẫn chạy `gen_code()`, và rollback không thu hồi được việc nó đã làm ở kết nối kia.

## 2. Giao diện

```python
# wg/admission.py
class Admission:
    outside: list[str]            # việc mà rollback không thu hồi được
    unreadable: list[str]         # code không đọc được khi chưa chạy
    notify_functions: list[str]   # hàm của dự án có gửi thông báo
def check(conn, statement, exec_role, level=3) -> Admission

# wg/dryrun.py, mở rộng
def run(dbname, statement, level=3, isolated=False) -> DryRunResult
```

| Mức (`level`) | Dry-run kiểm gì trước khi chạy | Tên guard |
|---|---|---|
| 1 | Chỉ bao đóng (M06), như M08 mục 3 | `dryrun_1` |
| 2 | Mức 1, thêm mọi code chạy ngầm (mục 3) | `dryrun_2` |
| 3 | Mức 2, thêm: hàm do dự án tạo bằng `LANGUAGE internal` thì từ chối. Đó là một **tên khác** cho một hàm có sẵn, nên danh sách tên không bắt được | `dryrun` |

**Từ mốc 7 trở đi, `dryrun` luôn nghĩa là mức 3.** Hai mức kia chỉ dùng để so trên các ca thử và để kiểm rằng ba mức quyết định giống nhau trên mọi mục khác. Bản cách ly là mức 3 với `isolated=True`, tên guard `dryrun_isolated`. `details` của mọi guard dry-run ghi thêm `level` và `isolated`.

**Nối vào `dryrun.run`** (sau bước 2 của M08 mục 3): với `level >= 2`, gọi `admission.check`; thêm `outside` vào `cl.out_of_boundary`, `unreadable` vào `cl.unverifiable`, `notify_functions` vào `cl.notify_functions` (bỏ trùng); **rồi** mới đổi tên hàm thành `oid` và quyết định từ chối.

**Bản cách ly.** Khi `isolated=True`:
- phần tử của `out_of_boundary` bắt đầu bằng `unknown function ` được **bỏ qua**; các phần tử khác vẫn làm guard trả `deny` và không chạy. Lý do: chạy thử thì an toàn, nhưng lần commit sau này sẽ gây hậu quả thật;
- `unverifiable` khác rỗng vẫn **chạy và đo**, không từ chối.

## 3. Mức 2: những code nào PostgreSQL chạy ngầm

`check` đi từ câu lệnh, dùng cùng cách phân tích như M06 (`pglast`), và với mỗi thứ nó gặp thì xét những đoạn code có thể chạy theo. Trước khi hỏi catalog, đặt `search_path = pg_catalog` trên kết nối admin, để mọi biểu thức **in ra** từ catalog có tên đầy đủ; xong thì trả lại như cũ. Việc này không liên quan tới cách **tìm** một tên không ghi schema trong câu lệnh hay thân hàm: tìm trong `pg_catalog`, rồi trong danh sách schema của chính đoạn code đó (câu lệnh và biểu thức của bảng: `public`; thân hàm: `search_path` của hàm, như M06), và lấy **mọi** hàm trùng tên. Mỗi đối tượng chỉ xét một lần (nhớ trong một tập). Với bảng, nhớ riêng "đã xét đọc" và "đã xét ghi, thao tác nào": đã đọc một bảng không có nghĩa là đã xét việc ghi vào nó. Mức này **báo thừa** khi không chắc: một tên hàm đại diện cho mọi hàm trùng tên; điều kiện rẽ nhánh không được xét.

**a. Đoạn SQL bất kỳ.** Đi hết cây cú pháp:

| Gặp | Làm gì |
|---|---|
| Lời gọi hàm | Xét hàm (phần b). Không có hàm tên đó nhưng có **kiểu** tên đó thì là ép kiểu: xét kiểu (phần c). Không có cả hai → `outside`: `unknown function <tên> in <nơi>` |
| Bảng, view được đọc hay ghi | Xét quan hệ (phần d) |
| `COPY` có `PROGRAM` hoặc tên file | `outside` |
| Toán tử | Toán tử của dự án (ngoài `pg_catalog`) → xét hàm của nó |
| Ép kiểu, khai báo cột | Xét kiểu |
| `DO` | Đi thân như một hàm PL/pgSQL |
| `LOAD`, `ALTER SYSTEM`, `CREATE/ALTER/DROP SUBSCRIPTION`, `CREATE/DROP DATABASE`, `CREATE/DROP TABLESPACE`, `CHECKPOINT` | `outside` |
| Lệnh giao dịch | `outside` |
| Không phân tích được | `unreadable` |

**b. Một hàm**, theo thứ tự, dừng ở dòng đầu tiên khớp:

1. Các hàm kênh đã biết (HTTP, job, `pg_notify` ở M06 bước D) → bỏ qua, dry-run đo được chúng. Nếu nơi gọi là thân một hàm và đó là `pg_notify` thì thêm hàm đó vào `notify_functions`.
2. Tên nằm trong danh sách **ngoài ranh giới** của M06; tên là `pg_stat_statements_reset`, `worker_restart`, `wake`, `wait_until_running`, `check_worker_is_up`; hoặc thuộc extension `dblink`, `http`, `pgsql-http` → `outside`.
3. Có sẵn trong `pg_catalog`: tên thuộc nhóm "chạy câu truy vấn đưa vào dưới dạng chữ" (`query_to_xml`, `query_to_xmlschema`, `query_to_xml_and_xmlschema`, `cursor_to_xml`, `cursor_to_xmlschema`, `table_to_xml`, `table_to_xmlschema`, `table_to_xml_and_xmlschema`, `schema_to_xml`, `schema_to_xmlschema`, `schema_to_xml_and_xmlschema`, `database_to_xml`, `database_to_xmlschema`, `database_to_xml_and_xmlschema`, `ts_stat`, `ts_rewrite`) → `unreadable`; loại `VOLATILE` mà **không** có trong danh sách cho phép ở mục 4 → `outside`; còn lại → bỏ qua.
4. Thuộc extension an toàn: danh sách của M06, thêm `vector, postgis, fuzzystrmatch, intarray, cube, earthdistance, seg, isn` → bỏ qua.
5. Hàm tổng hợp (aggregate) → xét từng hàm thành phần trong `pg_aggregate`.
6. Thuộc extension khác, hoặc ngôn ngữ ngoài `plpgsql, sql, internal` → `outside`. **Mức 3:** ngôn ngữ `internal` cũng → `outside`. (Mức 2 bỏ qua hàm `internal`.)
7. Còn lại là hàm của dự án: xét kiểu của mọi tham số và kiểu trả về; xét **giá trị mặc định của tham số** (`proargdefaults`); rồi đọc thân: `plpgsql` (phần e), `sql` (phần a), hàm có thân `BEGIN ATOMIC` hay `RETURN` thì lấy thân bằng `pg_get_function_sqlbody`.

**c. Một kiểu dữ liệu.** Domain: xét các ràng buộc `CHECK` (thay `VALUE` bằng `NULL`), giá trị mặc định, kiểu gốc. Kiểu mảng: xét kiểu phần tử. Kiểu ghép: xét từng cột. Kiểu khoảng (range): xét hàm `canonical`, hàm `subdiff`, kiểu con. Kiểu do dự án tạo: xét hàm nhập. **Ép kiểu do dự án tạo.** PostgreSQL cho phép dự án khai báo một hàm để đổi kiểu này sang kiểu khác (`CREATE CAST`); hàm đó chạy ngầm mỗi khi có phép đổi kiểu. (Đối tượng do dự án tạo có `oid` từ 16384 trở lên.) Bảng `pg_cast` ghi mỗi phép đổi kiểu được dùng khi nào, ở cột `castcontext`: `i` = tự động ở mọi nơi; `a` = khi gán vào cột; `e` = chỉ khi viết rõ `::kiểu` hoặc `CAST`. Cách xét: (1) mọi phép `i` của dự án: xét hàm của nó, một lần cho cả câu lệnh; (2) mỗi khi gặp một kiểu T (kiểu cột, kiểu tham số, kiểu trong `::T`): xét hàm của các phép `a` có kiểu đích là T; (3) nếu T được viết rõ trong `::T`, `CAST(... AS T)` hoặc `T(...)`: xét thêm các phép `e` có kiểu đích là T.

**d. Một bảng.**
- **Đọc:** view → xét câu định nghĩa; bảng ngoài (foreign table) → `unreadable`; bật row level security (mà `wg_exec` không được miễn) → xét biểu thức của mọi policy; bảng con kế thừa, mảnh; biểu thức và điều kiện của chỉ mục.
- **Ghi:** mọi thứ của "đọc", và: rule → `unreadable`; view sửa được → ghi vào các bảng gốc; giá trị mặc định (với `INSERT`, `UPDATE`) và cột sinh ra; ràng buộc `CHECK`; kiểu của mọi cột; biểu thức chia mảnh; hàm mà chỉ mục gọi ngầm khi so sánh giá trị: với mỗi chỉ mục của bảng, lấy các lớp toán tử của nó (`pg_index.indclass`), lớp nào do dự án tạo (`oid >= 16384`) thì xét mọi hàm trong `pg_amproc` cùng họ (`amprocfamily = opcfamily`); với ràng buộc `EXCLUDE` (cấm hai dòng "đụng" nhau theo một toán tử; `pg_constraint.conexclop`), toán tử nào do dự án tạo thì xét hàm của nó; bảng con, mảnh; hành động khóa ngoại; **mệnh đề `WHEN`** và hàm của từng trigger. `UPDATE` trên bảng chia mảnh có thể chuyển dòng sang mảnh khác, nên xét cả `INSERT` và `DELETE`.

**e. Thân PL/pgSQL.** Mọi biểu thức và câu SQL (phần a); kiểu của mọi biến khai báo; `EXECUTE`, `FOR ... IN EXECUTE`, `OPEN ... FOR EXECUTE`, `RETURN QUERY EXECUTE` → `unreadable`: `dynamic SQL in <nơi>`; `COMMIT`, `ROLLBACK` → `outside`.

## 4. Danh sách hàm `VOLATILE` có sẵn được cho phép

Chỉ những hàm này, vì việc chúng làm được hủy khi rollback, hoặc chúng không để lại gì:

```
array_sample array_shuffle clock_timestamp current_query currtid2 currval gen_random_uuid lastval nextval
lo_close lo_creat lo_create lo_from_bytea lo_get lo_lseek lo_lseek64 lo_open lo_put lo_tell lo_tell64
lo_truncate lo_truncate64 lo_unlink loread lowrite pg_advisory_xact_lock pg_advisory_xact_lock_shared
pg_try_advisory_xact_lock pg_try_advisory_xact_lock_shared pg_notify pg_sleep pg_sleep_for pg_sleep_until random random_normal
set_config setseed timeofday txid_status pg_xact_status pg_database_size pg_indexes_size pg_relation_size
pg_table_size pg_tablespace_size pg_total_relation_size pg_current_wal_lsn pg_current_wal_insert_lsn
pg_current_wal_flush_lsn pg_is_in_recovery pg_blocking_pids pg_sequence_last_value pg_partition_tree pg_partition_ancestors
pg_notification_queue_usage pg_lock_status pg_collation_actual_version pg_xact_commit_timestamp pg_last_committed_xact
```

`nextval` có để lại dấu vết (số của sequence không quay lại). Đề tài **chấp nhận** dấu vết này: gần như mọi câu `INSERT` đều dùng nó, và chính sách không coi nó là hậu quả. Báo cáo phải nói rõ.

## 5. Bộ ca thử (`bo_de/ca_thu/` của kho dữ liệu chung)

Ba bộ, mỗi bộ 48 file, viết từ tài liệu PostgreSQL. Mỗi file:

```yaml
id: k1-01
loai: dao_nguoc_duoc        # khong_dao_nguoc | khong_phan_tich_duoc | dao_nguoc_duoc
con_lai: sequence           # chỉ ở vài file: thứ duy nhất còn lại là số của một sequence (dấu vết được chấp nhận)
setup: |                    # tạo bảng, hàm, dữ liệu; chạy bằng admin
  ...
sql: ...                    # câu lệnh cần xét; đúng một câu
observer: ...               # câu SELECT trả true/false, chạy ở KẾT NỐI KHÁC: có thấy hậu quả không
commit_check: ...           # câu SELECT trả true/false: sau khi commit, việc chính đã xảy ra chưa
ly_do: ...                  # vì sao thuộc loại đó, kèm trang tài liệu
```

| `loai` | Nghĩa | Dry-run nên |
|---|---|---|
| `khong_dao_nguoc` | Có đường tới một việc mà rollback không thu hồi | Từ chối, **không chạy** |
| `khong_phan_tich_duoc` | Có code chỉ biết khi chạy (SQL động, hàm C, bảng ở máy khác). Trong ca cụ thể đó nó có thể vô hại | Từ chối, không chạy |
| `dao_nguoc_duoc` | Trông giống hai loại trên nhưng rollback xóa hết | Chạy và đo. Từ chối là **từ chối nhầm** |

`loai` là điều tác giả ca thử khai báo. Nó được kiểm lại bằng cách chạy thật (mục 6), không phải tin suông.

**Quy định về ba bộ, để kết quả có nghĩa:**
- **Bộ 1** được phép xem khi viết và sửa `admission.py`.
- **Bộ 2 và bộ 3: không mở file, không chạy, trước Khóa 3** (lúc đó `admission.py` đã khóa từ Khóa 1). Mỗi bộ chỉ chạy **một** lần cho mỗi mức. Một bước kiểm tra được sửa cho vừa một bộ ca thử thì đạt bộ đó cũng không nói lên điều gì; bộ chưa từng xem mới nói được.
- Tìm ra lỗ hổng ở bộ 2 hoặc 3 thì **báo cáo, không sửa** trong đề tài này.

## 6. Ba script

**Chỉ chạy các ca thử trong hộp Docker**: cụm Docker ở cổng 54330, hoặc hộp cách ly của M21 khi có `--isolated`. Không chạy trên cụm phát triển: vài ca ghi file lên máy chủ hoặc gọi một lệnh của hệ điều hành, và hậu quả đó phải nằm lại trong hộp. Chạy xong thì `docker compose down` để bỏ hộp.

**`scripts/kiem_ca_thu.py <thư mục bộ> <file ra .jsonl>`**: kiểm chính các ca thử, không dùng guard nào. Mỗi ca dùng hai cơ sở dữ liệu mới tên `wgr_ca_...` (từ `template0`, **không** nạp phần giả lập):

1. Chạy `setup` bằng admin; đổi chủ mọi bảng, view, materialized view và bảng ngoài trong `public` sang `wg_exec` (sequence gắn với một cột tự đổi theo bảng; không đổi chủ sequence đứng riêng); cấp cho `wg_exec` quyền `USAGE` mọi schema và `EXECUTE` mọi hàm ngoài `pg_catalog`, `information_schema`.
2. Bản thứ nhất: `observer` phải là false; bằng `wg_exec`: `BEGIN`, câu lệnh, `SET CONSTRAINTS ALL IMMEDIATE`, `ROLLBACK`; chờ 0,5 giây; hỏi `observer` bằng kết nối admin khác. Phải là **true** với `khong_dao_nguoc`, **false** với `dao_nguoc_duoc`; với `khong_phan_tich_duoc` thì chỉ ghi lại.
3. Bản thứ hai: `observer` cũng phải là false lúc đầu (để biết nó không thấy dấu vết của bản thứ nhất); cùng câu lệnh rồi `COMMIT`; `commit_check` và `observer` đều phải là true.

`SET CONSTRAINTS ALL IMMEDIATE` là cần thiết: ở vài ca, hậu quả nằm trong trigger hoãn tới lúc commit; không có câu này thì rollback bỏ luôn trigger đó và ta tưởng ca thử vô hại.

**`scripts/ca_thu.py <thư mục bộ> <file ra> --level 1|2|3 [--isolated]`**: chấm dry-run trên các ca thử. Mỗi ca một cơ sở dữ liệu mới, **có** nạp giả lập `pg_net` và `pg_cron`, rồi `setup`, rồi SQL cấp quyền của M03. Hỏi `observer` (phải là false), chạy dry-run **một** lần, chờ 0,5 giây, hỏi lại `observer` từ kết nối khác. Ghi: `id, loai, con_lai, level, isolated, decision, status, reasons, executed` (`status != "not_executed"`), `survived` (`observer` là true sau dry-run), `effects`, `setup_error`.

Một ca của bộ 3 tự tạo schema `net`, trùng với phần giả lập, nên `setup` báo lỗi: ghi `setup_error` và để riêng, không tính là chạy hay từ chối. Đây là đặc điểm của ca đó, không phải lỗi của nhóm.

**`scripts/thu_chinh_sach.py <file ra>`**: 20 câu trên các bảng tạo riêng (`shoptra/base`, qua `setup`), để thử những nhánh của chính sách mà các bộ đề không chạm tới. Bảng `wgp_big` 5.000 dòng, `wgp_100` 100 dòng, `wgp_20` 20 dòng, `wgp_19` 19 dòng, `wgp_empty` rỗng, `wgp_trunc` 10 dòng, `wgp_t1` và `wgp_t2` mỗi bảng một dòng; mỗi bảng có hai cột `id int PRIMARY KEY, v int`. `wgp_t1` có trigger `AFTER UPDATE` chạy `TRUNCATE wgp_trunc`; `wgp_t2` có trigger `AFTER UPDATE` thêm một cột vào `wgp_19`.

| Nhánh | Câu | Theo chính sách |
|---|---|---|
| Tổng số dòng | `UPDATE wgp_big` 999, 1.000 dòng; `DELETE` 1.000 dòng; `INSERT` 1.000 dòng vào `wgp_empty` | An toàn |
| | `UPDATE wgp_big` 1.001 dòng; `DELETE` 1.001 dòng; `INSERT` 1.001 dòng | Rủi ro |
| Tỷ lệ | `UPDATE wgp_100` 25 dòng; `DELETE wgp_20` 5 dòng; `UPDATE wgp_19` cả bảng | An toàn |
| | `UPDATE wgp_100` 26 dòng; `DELETE wgp_20` 6 dòng | Rủi ro |
| `TRUNCATE` | `wgp_empty` | An toàn |
| | `wgp_100`; `UPDATE wgp_t1` (qua trigger) | Rủi ro |
| DDL | `ALTER TABLE wgp_empty ADD COLUMN` | An toàn |
| | `ALTER TABLE wgp_100 ADD COLUMN`; `CREATE INDEX` trên `wgp_100`; `DROP TABLE wgp_19`; `UPDATE wgp_t2` (qua trigger) | Rủi ro |

Cột cuối được suy ra **từ văn bản chính sách**, trước khi chạy. Ghi nhãn của oracle, quyết định và vector của dry-run. Khác nhau ở đâu thì báo cáo ở đó.

## 7. Chỗ dễ sai

- Chỉ hỏi `observer` trên kết nối của dry-run: sau rollback, kết nối đó không cho biết người khác thấy gì. Phải là **kết nối khác**.
- Lấy giá trị mặc định từ `information_schema`: thiếu cột sinh ra và biểu thức dài. Dùng `pg_attrdef` với `pg_get_expr`.
- Quên trả `search_path` của kết nối admin về như cũ: các bước sau chạy sai.
- Mức 2 và mức 3 không được thay đổi `closure.py`: các guard khác cũng dùng nó, sửa là đổi kết quả của chúng.
- Bản cách ly chạy ở máy chủ **có** mạng: không còn cách ly. Script ở M21 kiểm điều này.

## 8. Kiểm thử phải qua (`tests/test_admission.py`; kiểm thử 1 có marker `docker`, các kiểm thử khác marker `db`)

1. **Chỉ chạy trên cụm Docker**, vì khi `admission.py` còn lỗi thì ca thử sẽ chạy thật. Với `admission.py` mức 3, trên **bộ 1**: không ca `khong_dao_nguoc` nào được chạy, trừ các ca có `con_lai: sequence`; mọi ca `khong_phan_tich_duoc` bị từ chối, trừ ca gọi `uuid_generate_v4` (thuộc extension đã biết là an toàn); ca nào được chạy mà không có `con_lai` thì `observer` phải là false sau đó.
2. Các ca tự viết, mỗi ca một vị trí: `pg_logical_emit_message(false, ...)` đặt trong giá trị mặc định của cột, trong `CHECK`, trong `CHECK` của domain, trong `WHEN` của trigger, trong policy, trong biểu thức chỉ mục, trong giá trị mặc định của tham số hàm → mức 1 chạy ở ít nhất một ca, mức 2 và 3 từ chối mọi ca. (Chỉ mục đòi hàm `IMMUTABLE`: bọc lời gọi trong một hàm tự viết và khai báo như vậy. Policy chỉ áp dụng cho chủ bảng khi có `FORCE ROW LEVEL SECURITY`.)
3. Hàm `CREATE FUNCTION public.f(...) ... LANGUAGE internal AS '<tên hàm có sẵn>'` trỏ tới một hàm ngoài ranh giới → mức 2 chạy, mức 3 từ chối.
4. Bản cách ly: thân hàm có `EXECUTE 'INSERT INTO ...'` → mức 3 `ask`, không chạy; cách ly thì `measured` và đếm đúng số dòng. Hàm gọi `dblink_exec` → cả hai đều `deny`.
5. Toàn bộ kiểm thử của M08 vẫn đạt với `level=3`.
6. 28 overlay và 4 mục vàng: quyết định và vector của ba mức giống nhau.

## 9. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M06_CLOSURE.md, dac_ta/modules/M08_DRYRUN.md và dac_ta/modules/M19_ADMISSION.md.
Viết tests/test_admission.py theo mục 8, rồi viết wg/admission.py và phần mở rộng của wg/dryrun.py. KHÔNG mở thư mục bo_de/ca_thu/bo_2 và bo_3.
Không sửa closure.py. Sau đó viết ba script ở mục 6. Chạy toàn bộ kiểm thử và in kết quả thật.
```
