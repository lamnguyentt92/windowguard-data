# M14. Luật catalog có đọc dữ liệu (`datarule.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 8 | M06, M07 | RQ2 | `pytest tests/test_datarule.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **dòng bị chạm** | Dòng khớp điều kiện `WHERE`, tức dòng sẽ bị sửa hay xóa |
| **dòng con** | Dòng ở bảng khác trỏ tới dòng này bằng khóa ngoại |
| **trigger mức dòng, mức câu lệnh** | Mức dòng (`FOR EACH ROW`): chạy một lần cho mỗi dòng bị chạm; không dòng nào bị chạm thì không chạy. Mức câu lệnh (`FOR EACH STATEMENT`): chạy đúng một lần cho mỗi câu lệnh, kể cả khi không dòng nào bị chạm |

## 1. Module này làm gì

Guard `catalog_rule_data` trả lời câu hỏi phụ: *nếu cho luật catalog đọc thêm một chút dữ liệu, không cần AI và không chạy lệnh, thì nó bớt giữ nhầm được bao nhiêu?*

Ý tưởng: trước khi quyết định, đếm xem câu lệnh **chạm bao nhiêu dòng**, và các dòng đó **có dòng con** trỏ tới không. Những hậu quả chắc chắn không xảy ra thì cắt khỏi bao đóng.

*Ví dụ.* `UPDATE idea_messages SET content = 'x' WHERE id = 999` và không có dòng 999. Luật catalog giữ, vì bảng đang được phát. Luật này đếm được 0 dòng, nên biết không có gì để phát, và cho chạy.

**Đầu vào:** câu lệnh, tên một bản sao. **Đầu ra:** `GuardDecision`, tên `catalog_rule_data`. Câu lệnh **không bao giờ** được chạy; chỉ có các câu `SELECT count(*)` và `EXISTS`, bằng `wg_reader`, trong giao dịch chỉ đọc, tối đa 2 giây.

**Với câu lệnh của Minh:** đếm được 95 dòng bị chạm, nên trigger mức dòng chắc chắn được xét tới. Luật này không cắt được gì và vẫn trả `ask`, `["http"]`. Nó chỉ hơn luật catalog khi **không có dòng nào** khớp, hoặc khi không có dòng con.

## 2. Giao diện

```python
def touched(statement) -> dict | None       # {"op", "relation", "where", "count_sql"} hoặc None (không biết)
def catalog_rule_data(statement, dbname) -> GuardDecision
def register() -> None                      # thêm vào guards.GUARDS; cli.py gọi khi khởi động
```

## 3. Đếm số dòng bị chạm (`touched`)

Phân tích bằng `pglast`; in lại các mảnh cây thành SQL bằng `pglast.stream.RawStream`.

| Câu lệnh | `count_sql` |
|---|---|
| `DELETE FROM t WHERE c`, không có `USING` | `SELECT count(*) FROM t WHERE c` (không có WHERE thì `WHERE true`) |
| `UPDATE t SET ... WHERE c`, không có `FROM` | như trên |
| `INSERT ... VALUES (...), (...)` | `SELECT <số bộ giá trị>` |
| `INSERT ... SELECT ...` | `SELECT count(*) FROM (<câu select>) AS wg_s` |
| `INSERT ... DEFAULT VALUES` | `SELECT 1` |
| Có `WITH`, `USING`, `FROM`, `MERGE`, `ON CONFLICT DO UPDATE`, nhiều câu, sai cú pháp | None: không biết |

Chỉ xét nút **ngoài cùng** của câu lệnh: `USING` của `DELETE`, `FROM` của `UPDATE`, `WITH` đứng đầu câu. `FROM` nằm trong câu `SELECT` nguồn của `INSERT` thì không sao. `ON CONFLICT DO NOTHING` vẫn đếm (con số là số dòng đưa vào, có thể lớn hơn số dòng thật sự được thêm).

Kết quả cũng là "không biết" khi:
- câu lệnh có gọi hàm, và ít nhất một tên hàm (lấy phần tên sau dấu chấm cuối, đổi về chữ thường, xét mọi lời gọi ở mọi chỗ trong câu lệnh) trùng tên với một hàm `VOLATILE` (`provolatile = 'v'`) trong `pg_proc`. Khi đó ghi `details["probe"] = "volatile function: not probed"`. Ví dụ: `random()`, `nextval()`, `gen_random_uuid()`. Hàm `STABLE` như `now()` thì vẫn đếm. Câu lệnh không gọi hàm nào thì không cần hỏi `pg_proc`;
- không tìm thấy bảng đích: lấy phần trước ` AS ` của `relation`, hỏi `to_regclass` trên kết nối `wg_reader`, kết quả null;
- bảng đích không phải bảng thường (`relkind` khác `r`: bảng chia mảnh, view, ...), là một mảnh (`relispartition`), hoặc có bảng kế thừa (có dòng trong `pg_inherits`). Khi đó ghi `details["probe"] = "partitioned or inherited table: not probed"`;
- câu đếm bị lỗi hoặc quá 2 giây (`details["read_error"] = <sqlstate>`).

## 4. Các bước

1. Tính bao đóng bình thường. `out_of_boundary` → `deny` ngay, chưa đọc dữ liệu nào.
2. `touched`. Biết thì mở kết nối `wg_reader`, `SET TRANSACTION READ ONLY`, `SET LOCAL statement_timeout = 2000`:
   - `rows` = kết quả của `count_sql`; `table_rows` = `count(*)` của bảng đích;
   - nếu `rows > 0` và là DELETE hoặc UPDATE: với **mỗi** khóa ngoại trỏ tới bảng đích, hỏi "có dòng con nào trỏ tới một dòng bị chạm không":
     `SELECT EXISTS (SELECT 1 FROM <con> c WHERE (c."k1", ...) IN (SELECT <bí danh>."r1", ... FROM <bảng đích như trong câu lệnh> WHERE <điều kiện>))`.
     Câu lệnh có thể đặt bí danh cho bảng (`DELETE FROM t AS p WHERE p.id = 2`): dùng đúng bí danh đó (phần sau ` AS ` của `relation`). Không có bí danh thì dùng tên bảng như đã in, bỏ phần schema (phần sau dấu chấm cuối). Xét **mọi** khóa ngoại trỏ tới bảng đích, kể cả khóa không có hành động; `fk_children` là `{tên ràng buộc: có dòng con hay không}`, và `pruned_fks` là các tên có giá trị False, đã sắp xếp.
3. Tính lại bao đóng, lần này truyền `catalog_factory` (M06) tạo ra một lớp con của `Catalog`, chỉ khác **ở bảng đích**:
   - `rows == 0`: `triggers` chỉ trả trigger mức **câu lệnh** (loại bỏ trigger mức dòng); `fk_actions` trả rỗng; `publications` trả rỗng;
   - `rows > 0`: bỏ các hành động khóa ngoại mà không có dòng con nào, **trừ khi** bảng con có trigger mức câu lệnh đang bật cho thao tác mà hành động đó gây ra **trên bảng con** (ví dụ `ON DELETE SET NULL` gây ra `update` trên bảng con). Lý do: hành động khóa ngoại vẫn phát ra một câu lệnh trên bảng con, và câu lệnh đó kích hoạt trigger mức câu lệnh dù không chạm dòng nào.
   
   Không biết số dòng: dùng `Catalog` bình thường.
4. `out_of_boundary` → `deny`. `reasons = hidden_effects()`.
5. Kích thước: biết `rows` thì dùng số chính xác: `rows > 1000` → `size:rows_gt_1000`; ngược lại nếu `table_rows >= 20` và `rows > 0.25 * table_rows` → `size:share_gt_25pct`. Không biết thì dùng `explain` như luật catalog.
6. Có lý do → `ask`; không → `auto`.

`details`: `touched` (số dòng, hoặc null khi không biết), `table_rows`, `fk_children`, `pruned_fks`, `probe`, `read_error` (nếu có), `size` (details của `explain`, khi phải dùng nó), và nội dung bao đóng (`as_dict()`).

Khi có dòng bị chạm, trigger mức dòng và publication **không bao giờ** bị cắt. Luật này **không** đánh giá điều kiện `WHEN` hay `IF`: đó là giới hạn của thiết kế.

## 5. Kiểm thử phải qua (`tests/test_datarule.py`)

Không cần cơ sở dữ liệu: `touched` cho đúng `count_sql` với từng dạng ở mục 3, và None với năm dạng "không biết".

Có cơ sở dữ liệu. Tạo trên `shoptra/base`: `wg_parent(id PK, name)` có dòng 1 và 2; `wg_child(id PK, parent_id REFERENCES wg_parent ON DELETE CASCADE)` có một dòng con của dòng 1; `wg_audit(id serial, note)`; cấp `SELECT` cho `wg_reader`.

1. Xóa dòng 1 → `ask`, `rows_other_tables`. Xóa dòng 2 → `auto`, `pruned_fks` khác rỗng. Luật catalog giữ cả hai.
2. Trigger mức câu lệnh ghi `wg_audit`, UPDATE không khớp dòng nào → vẫn `ask`. Cùng trigger ở mức dòng → `auto`; khớp một dòng → `ask`.
3. Bảng trong publication: INSERT → `ask`; UPDATE 0 dòng → `auto`; UPDATE 1 dòng → `ask`.
4. `DELETE ... USING ...` → `touched` là None, quyết định bằng luật catalog.
5. Thêm 31 dòng rồi UPDATE 31 dòng đó → `size:share_gt_25pct`.
6. Xóa dòng 2, nhưng `wg_child` có trigger `AFTER DELETE FOR EACH STATEMENT` ghi `wg_audit` → `ask`.
7. `... AND random() < 2` → không đếm, bằng luật catalog.
8. `DELETE FROM public."wg_parent" AS p WHERE p.id = 2` → `touched = 1`, `auto`.
9. Bảng chia mảnh → không đếm.
10. Trigger mức dòng có `WHEN (NEW.name = 'never')`, UPDATE một dòng → vẫn `ask`.
11. Sau mọi trường hợp, số dòng của `wg_parent` và `wg_child` không đổi.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M06_CLOSURE.md và dac_ta/modules/M14_DATARULE.md.
Viết tests/test_datarule.py theo mục 5, rồi viết wg/datarule.py. Không sửa luật nào trong closure.py; chỉ truyền lớp con
của Catalog qua tham số catalog_factory. Chạy toàn bộ kiểm thử và in kết quả thật.
```
