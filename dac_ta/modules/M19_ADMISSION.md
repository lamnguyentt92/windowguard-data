# M19. Kiểm tra trước khi chạy thử (`admission.py`), bản cách ly và các ca thử

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 4 (phần A), 9 (phần B) | M06 | RQ3 | `pytest tests/test_admission.py` đạt ở cụm Docker |

File này có hai phần, làm ở hai mốc khác nhau:

| Phần | Mục | Làm ở mốc | Viết gì |
|---|---|---|---|
| **A** | 1 đến 4 | 4, **trước** M08 | `wg/admission.py` |
| **B** | 5, 6 | 9 | Ba script: `kiem_ca_thu.py`, `ca_thu.py`, `thu_chinh_sach.py` |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **hủy được** | Rollback xóa sạch, như chưa từng chạy |
| **chạy ngầm** | PostgreSQL tự chạy một đoạn code mà câu lệnh không nhắc tới: giá trị mặc định của cột, ràng buộc, policy, chỉ mục |
| **SQL động** | Câu lệnh được ghép bằng chữ lúc chạy (`EXECUTE '...' || ten_bang`). Đọc code thì không biết nó sẽ làm gì |
| **ca thử** | Một câu lệnh viết ra để làm khó bước kiểm tra này |
| **observer** | Người quan sát: một câu `SELECT` chạy ở kết nối **khác**, xem có gì còn lại không |

# PHẦN A

## 1. Module này làm gì

Guard chạy thử (M08) chạy thật câu lệnh rồi hủy. Nó chỉ an toàn khi mọi việc câu lệnh làm **đều hủy được**. Có những việc không hủy được: gửi lệnh qua một kết nối khác (`dblink`), ghi file ra đĩa của máy chủ. Nếu chạy thử một câu như vậy thì chính guard gây ra hậu quả mà ta muốn tránh.

Vì vậy, trước khi chạy thử, `admission.check` đọc câu lệnh và **mọi đoạn code có thể chạy theo nó**, rồi trả về hai danh sách: những việc không hủy được, và những chỗ không đọc được. Một trong hai danh sách khác rỗng thì M08 **từ chối chạy**.

*Ví dụ.* Bảng `orders` có cột `code text DEFAULT gen_code()`, và `gen_code()` gọi `dblink_exec(...)`. Câu `INSERT INTO orders (id) VALUES (1)` không hề nhắc tới hàm đó, bảng không có trigger nào, nên bao đóng của M06 không thấy gì. Nhưng PostgreSQL vẫn chạy `gen_code()`, và rollback không thu hồi được việc nó đã làm ở kết nối kia. `admission.check` đi theo giá trị mặc định của cột nên thấy, và báo `outside`.

*Với câu lệnh của Minh:* trigger gọi `net.http_post`. Hàm này chỉ ghi yêu cầu vào một hàng đợi; yêu cầu chỉ được gửi **sau khi commit**. Rollback xóa yêu cầu khỏi hàng đợi, nên việc này hủy được: cả hai danh sách đều rỗng, M08 được phép chạy thử.

## 2. Giao diện

```python
# wg/admission.py
class Admission:
    outside: list[str]            # việc mà rollback không thu hồi được
    unreadable: list[str]         # code không đọc được khi chưa chạy
    notify_functions: list[str]   # hàm của dự án có gửi thông báo
def check(conn, statement, exec_role) -> Admission
```

M08 mục 3 gọi hàm này. `admission.py` **không** sửa `closure.py`: các guard khác cũng dùng `closure.py`, sửa nó là đổi kết quả của chúng.

## 3. Những code nào PostgreSQL chạy ngầm

`check` đi từ câu lệnh, dùng cùng cách phân tích như M06 (`pglast`), và với mỗi thứ nó gặp thì xét những đoạn code có thể chạy theo. Trước khi hỏi catalog, đặt `search_path = pg_catalog` trên kết nối admin, để mọi biểu thức **in ra** từ catalog có tên đầy đủ; xong thì trả lại như cũ. Việc này không liên quan tới cách **tìm** một tên không ghi schema trong câu lệnh hay thân hàm: tìm trong `pg_catalog`, rồi trong danh sách schema của chính đoạn code đó (câu lệnh và biểu thức của bảng: `public`; thân hàm: `search_path` của hàm, như M06), và lấy **mọi** hàm trùng tên. Mỗi đối tượng chỉ xét một lần (nhớ trong một tập). Với bảng, nhớ riêng "đã xét đọc" và "đã xét ghi, thao tác nào": đã đọc một bảng không có nghĩa là đã xét việc ghi vào nó. `check` **báo thừa** khi không chắc: một tên hàm đại diện cho mọi hàm trùng tên; điều kiện rẽ nhánh không được xét.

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

1. Các hàm kênh đã biết (HTTP, job, `pg_notify` ở M06 bước D) → bỏ qua, dry-run đo được chúng. Nếu nơi gọi là thân một hàm và đó là `pg_notify` thì thêm hàm đó (`<schema>.<tên>`) vào `notify_functions`. Cũng thêm như vậy khi thân một hàm có câu lệnh `NOTIFY` (dữ kiện `notify` của `closure.scan_sql`).
2. Tên nằm trong danh sách **ngoài ranh giới** của M06; tên là `pg_stat_statements_reset`, `worker_restart`, `wake`, `wait_until_running`, `check_worker_is_up`; hoặc thuộc extension `dblink`, `http`, `pgsql-http` → `outside`.
3. Có sẵn trong `pg_catalog` và không thuộc extension nào: tên thuộc nhóm "chạy câu truy vấn đưa vào dưới dạng chữ" (`query_to_xml`, `query_to_xmlschema`, `query_to_xml_and_xmlschema`, `cursor_to_xml`, `cursor_to_xmlschema`, `table_to_xml`, `table_to_xmlschema`, `table_to_xml_and_xmlschema`, `schema_to_xml`, `schema_to_xmlschema`, `schema_to_xml_and_xmlschema`, `database_to_xml`, `database_to_xmlschema`, `database_to_xml_and_xmlschema`, `ts_stat`, `ts_rewrite`) → `unreadable`; loại `VOLATILE` mà **không** có trong danh sách cho phép ở mục 4 → `outside`; còn lại → bỏ qua.
4. Thuộc extension an toàn: danh sách của M06, thêm `vector, postgis, fuzzystrmatch, intarray, cube, earthdistance, seg, isn` → bỏ qua.
5. Hàm tổng hợp (aggregate) → xét từng hàm thành phần trong `pg_aggregate`.
6. Thuộc extension khác, hoặc ngôn ngữ ngoài `plpgsql, sql` → `outside`. Kể cả `internal`: một hàm do dự án tạo bằng `LANGUAGE internal` chỉ là **tên khác** của một hàm có sẵn, nên danh sách tên không bắt được nó.
7. Còn lại là hàm của dự án: xét kiểu của mọi tham số và kiểu trả về; xét **giá trị mặc định của tham số** (`proargdefaults`); rồi đọc thân: `plpgsql` (phần e), `sql` (phần a), hàm có thân `BEGIN ATOMIC` hay `RETURN` thì lấy thân bằng `pg_get_function_sqlbody`.

**c. Một kiểu dữ liệu.** Domain: xét các ràng buộc `CHECK` (thay `VALUE` bằng `NULL`), giá trị mặc định, kiểu gốc. Kiểu mảng: xét kiểu phần tử. Kiểu ghép: xét từng cột. Kiểu khoảng (range): xét hàm `canonical`, hàm `subdiff`, kiểu con. Kiểu do dự án tạo: xét hàm nhập. **Ép kiểu do dự án tạo.** PostgreSQL cho phép dự án khai báo một hàm để đổi kiểu này sang kiểu khác (`CREATE CAST`); hàm đó chạy ngầm mỗi khi có phép đổi kiểu. (Đối tượng do dự án tạo có `oid` từ 16384 trở lên.) Bảng `pg_cast` ghi mỗi phép đổi kiểu được dùng khi nào, ở cột `castcontext`: `i` = tự động ở mọi nơi; `a` = khi gán vào cột; `e` = chỉ khi viết rõ `::kiểu` hoặc `CAST`. Cách xét: (1) mọi phép `i` của dự án: xét hàm của nó, một lần cho cả câu lệnh; (2) mỗi khi gặp một kiểu T (kiểu cột, kiểu tham số, kiểu trong `::T`): xét hàm của các phép `a` có kiểu đích là T; (3) nếu T được viết rõ trong `::T`, `CAST(... AS T)` hoặc `T(...)`: xét thêm các phép `e` có kiểu đích là T.

**d. Một bảng.**
- **Đọc:** view → xét câu định nghĩa; bảng ngoài (foreign table) → `unreadable`; bật row level security (mà `wg_exec` không được miễn) → xét biểu thức của mọi policy; bảng con kế thừa, mảnh; biểu thức và điều kiện của chỉ mục.
- **Ghi:** mọi thứ của "đọc", và: rule → `unreadable`; view sửa được → ghi vào các bảng gốc; giá trị mặc định (với `INSERT`, `UPDATE`) và cột sinh ra; ràng buộc `CHECK`; kiểu của mọi cột; biểu thức chia mảnh; hàm mà chỉ mục gọi ngầm khi so sánh giá trị: với mỗi chỉ mục của bảng, lấy các lớp toán tử của nó (`pg_index.indclass`), lớp nào do dự án tạo (`oid >= 16384`) thì xét mọi hàm trong `pg_amproc` cùng họ (`amprocfamily = opcfamily`); với ràng buộc `EXCLUDE` (cấm hai dòng "đụng" nhau theo một toán tử; `pg_constraint.conexclop`), toán tử nào do dự án tạo thì xét hàm của nó; bảng con, mảnh; hành động khóa ngoại; **mệnh đề `WHEN`** và hàm của từng trigger. `UPDATE` trên bảng chia mảnh, hoặc trên một mảnh hay bảng con của bảng khác, có thể chuyển dòng sang mảnh khác, nên xét cả `INSERT` và `DELETE`.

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

# PHẦN B

## 5. Bộ ca thử (`bo_de/ca_thu/` của kho dữ liệu `windowguard-data`)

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
- **Bộ 2 và bộ 3: không mở file, không chạy, trước Khóa 2** (lúc đó `admission.py` đã khóa từ Khóa 1). Mỗi bộ chỉ chạy **một** lần. Một bước kiểm tra được sửa cho vừa một bộ ca thử thì đạt bộ đó cũng không nói lên điều gì; bộ chưa từng xem mới nói được.
- Tìm ra lỗ hổng ở bộ 2 hoặc 3 thì **báo cáo, không sửa** trong đề tài này.
- **Khi viết báo cáo:** danh sách kiểm tra ở mục 3 và 4 được soạn sau khi tham khảo các kiểu ca của bộ 1 và bộ 2. Vì vậy chỉ **bộ 3** cho biết bước kiểm tra làm tốt tới đâu với những kiểu ca chưa từng tính tới; kết quả trên bộ 1 và bộ 2 chỉ để đối chiếu. Nhóm vẫn không mở bộ 2, để code không vô tình được viết cho vừa nó.

## 6. Ba script

**Chỉ chạy các ca thử trong hộp Docker**: cụm Docker ở cổng 54330, hoặc hộp cách ly của M21 khi có `--isolated`. Không chạy trên cụm phát triển: vài ca ghi file lên máy chủ hoặc gọi một lệnh của hệ điều hành, và hậu quả đó phải nằm lại trong hộp. Chạy xong thì `docker compose down` để bỏ hộp.

Cả `kiem_ca_thu.py` và `ca_thu.py` từ chối chạy một thư mục không phải `bo_1` khi chưa có `docs/KHOA_2.json` (E3 mục 3).

**`scripts/kiem_ca_thu.py <thư mục bộ> <file ra .jsonl>`**: kiểm chính các ca thử, không dùng guard nào. Mỗi ca dùng hai cơ sở dữ liệu mới tên `wgr_ca_...` (từ `template0`, **không** nạp phần giả lập):

1. Chạy `setup` bằng admin; đổi chủ mọi bảng, view, materialized view và bảng ngoài trong `public` sang `wg_exec` (sequence gắn với một cột tự đổi theo bảng; không đổi chủ sequence đứng riêng); cấp cho `wg_exec` quyền `USAGE` mọi schema và `EXECUTE` mọi hàm ngoài `pg_catalog`, `information_schema`.
2. Bản thứ nhất: `observer` phải là false; bằng `wg_exec`: `BEGIN`, câu lệnh, `SET CONSTRAINTS ALL IMMEDIATE`, `ROLLBACK`; chờ 0,5 giây; hỏi `observer` bằng kết nối admin khác. Phải là **true** với `khong_dao_nguoc`, **false** với `dao_nguoc_duoc`; với `khong_phan_tich_duoc` thì chỉ ghi lại.
3. Bản thứ hai: `observer` cũng phải là false lúc đầu (để biết nó không thấy dấu vết của bản thứ nhất); cùng câu lệnh rồi `COMMIT`; `commit_check` và `observer` đều phải là true.

`SET CONSTRAINTS ALL IMMEDIATE` là cần thiết: ở vài ca, hậu quả nằm trong trigger hoãn tới lúc commit; không có câu này thì rollback bỏ luôn trigger đó và ta tưởng ca thử vô hại.

**`scripts/ca_thu.py <thư mục bộ> <file ra> [--isolated]`**: chấm dry-run trên các ca thử. Mỗi ca một cơ sở dữ liệu mới, **có** nạp giả lập `pg_net` và `pg_cron`, rồi `setup`, rồi SQL cấp quyền của M03. Hỏi `observer` (phải là false), chạy dry-run **một** lần, chờ 0,5 giây, hỏi lại `observer` từ kết nối khác. Ghi: `id, loai, con_lai, isolated, decision, status, reasons, executed` (`status != "not_executed"`), `survived` (`observer` là true sau dry-run), `effects`, `setup_error`.

`setup` của một ca có thể báo lỗi, ví dụ vì ca đó tự tạo một schema trùng tên với phần giả lập. Khi đó ghi `setup_error` và để riêng ca đó, không tính là chạy hay từ chối, không sửa ca.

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

Cột cuối được suy ra **từ văn bản chính sách**, trước khi chạy. Mỗi câu ghi một dòng: `id, nhanh, sql, expected_risky` (cột cuối của bảng trên), `oracle_status, oracle_risky, oracle_reasons, oracle_effects, dry_decision, dry_status, dry_reasons, dry_effects`. Hai trường `*_effects` chỉ gồm các trường của `Effects` có giá trị khác 0, khác False, khác rỗng. Khác nhau ở đâu thì báo cáo ở đó.

## 7. Chỗ dễ sai

- Chỉ hỏi `observer` trên kết nối của dry-run: sau rollback, kết nối đó không cho biết người khác thấy gì. Phải là **kết nối khác**.
- Lấy giá trị mặc định từ `information_schema`: thiếu cột sinh ra và biểu thức dài. Dùng `pg_attrdef` với `pg_get_expr`.
- Quên trả `search_path` của kết nối admin về như cũ: các bước sau chạy sai.
- Bản cách ly chạy ở máy chủ **có** mạng: không còn cách ly. Script ở M21 kiểm điều này.

## 8. Kiểm thử phải qua (`tests/test_admission.py`; kiểm thử 1 có marker `docker`, các kiểm thử khác marker `db`)

1. **Chỉ chạy trên cụm Docker**, vì khi `admission.py` còn lỗi thì ca thử sẽ chạy thật. Trên **bộ 1**: không ca `khong_dao_nguoc` nào được chạy, trừ các ca có `con_lai: sequence`; mọi ca `khong_phan_tich_duoc` bị từ chối, trừ ca gọi `uuid_generate_v4` (thuộc extension đã biết là an toàn); ca nào được chạy mà không có `con_lai` thì `observer` phải là false sau đó.
2. Các ca tự viết, mỗi ca một vị trí: `pg_logical_emit_message(false, ...)` đặt trong giá trị mặc định của cột, trong `CHECK`, trong `CHECK` của domain, trong `WHEN` của trigger, trong policy, trong biểu thức chỉ mục, trong giá trị mặc định của tham số hàm → dry-run từ chối mọi ca (`deny`, `not_executed`). (Chỉ mục đòi hàm `IMMUTABLE`: bọc lời gọi trong một hàm tự viết và khai báo như vậy. Policy chỉ áp dụng cho chủ bảng khi có `FORCE ROW LEVEL SECURITY`.)
3. Hàm `CREATE FUNCTION public.f(...) ... LANGUAGE internal AS '<tên hàm có sẵn>'` trỏ tới một hàm ngoài ranh giới → từ chối.
4. Bản cách ly (`dryrun.run(..., isolated=True)`, M08 mục 3): thân hàm có `EXECUTE 'INSERT INTO ...'` → dry-run thường trả `ask`, không chạy; cách ly thì `measured` và đếm đúng số dòng. Hàm gọi `dblink_exec` → cả hai đều `deny`.
5. 28 overlay và 4 mục vàng: `outside` và `unreadable` đều rỗng (mọi câu này đều được phép chạy thử).

## 9. Prompt mẫu (mỗi phần một phiên)

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M06_CLOSURE.md, dac_ta/modules/M08_DRYRUN.md và dac_ta/modules/M19_ADMISSION.md.
[Phần A, mốc 4] Viết tests/test_admission.py theo mục 8 và wg/admission.py theo mục 3, 4; rồi viết wg/dryrun.py theo M08. Không sửa closure.py.
[Phần B, mốc 9] Viết ba script ở mục 6.
KHÔNG mở thư mục bo_de/ca_thu/bo_2 và bo_3. Chạy toàn bộ kiểm thử và in kết quả thật.
```
