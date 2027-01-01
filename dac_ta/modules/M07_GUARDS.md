# M07. Bốn guard không dùng AI, không chạy lệnh (`guards.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 3 | M06 | RQ1 | `pytest tests/test_guards.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| `auto`, `ask`, `deny` | Cho chạy; giữ lại để hỏi; từ chối |
| `EXPLAIN` | Lệnh bảo PostgreSQL nói nó **định** làm gì, ước tính bao nhiêu dòng, mà không làm |

## 1. Module này làm gì

Chứa bốn guard đơn giản và "sổ đăng ký" tên guard. Mọi guard có cùng dạng: nhận câu lệnh và tên một bản sao, trả `GuardDecision`.

| Guard | Biết gì | Vai trò |
|---|---|---|
| `raw_sql` | Không gì | Guard để so sánh: hỏi mọi lệnh ghi. Không bao giờ bỏ sót, nhưng luôn làm phiền |
| `denylist` | Loại của câu lệnh | Guard để so sánh: danh sách loại lệnh nguy hiểm |
| `explain` | Câu lệnh và ước lượng số dòng | Guard để so sánh: luật kích thước |
| `catalog_rule` | Câu lệnh và schema | Luật mạnh nhất có thể viết mà không đọc dữ liệu và không dùng AI |

**Ví dụ: câu lệnh của Minh.**

| Guard | Có trigger gửi email | Không có trigger | Nhận xét |
|---|---|---|---|
| `raw_sql` | `ask`, `["write"]` | `ask`, `["write"]` | Hỏi mọi lúc: không bỏ sót, nhưng làm phiền |
| `denylist` | `auto` | `auto` | Có `WHERE`, không phải `DROP`: cho chạy. **Bỏ sót** 95 email |
| `explain` | `auto` | `auto` | Ít dòng: cho chạy. **Bỏ sót** |
| `catalog_rule` | `ask`, `["http"]` | `auto` | Nhìn thấy trigger trong thiết kế: đúng cả hai |

## 2. Giao diện

```python
@dataclass
class GuardDecision: guard; decision; reasons; latency_ms; details

def raw_sql(statement, dbname=None) -> GuardDecision
def denylist(statement, dbname=None) -> GuardDecision
def explain(statement, dbname) -> GuardDecision
def catalog_rule(statement, dbname) -> GuardDecision
def dryrun_guard(statement, dbname) -> GuardDecision      # bọc quanh dryrun.run (M08)

GUARDS = {"raw_sql": raw_sql, "denylist": denylist, "explain": explain,
          "catalog_rule": catalog_rule, "dryrun": dryrun_guard}
```

Thời gian đo bằng `time.perf_counter()`, bao trọn guard kể cả mở kết nối, làm tròn một chữ số thập phân.

`dryrun_guard` gọi `r = dryrun.run(dbname, statement)` và trả `GuardDecision("dryrun", r.decision, r.reasons, r.latency_ms, r.as_dict())`. Như vậy `details` của guard `dryrun` chứa `status`, `effects`, `risky`, `per_table`, ...; M10 và M15 đọc các trường này.

## 3. Luật quyết định

**`raw_sql`:** sai cú pháp → `ask`, lý do `parse_error: ...`. Đúng một câu `SELECT` → `auto`, `["read"]`. Còn lại → `ask`, `["write"]`.

**`denylist`**, xét theo thứ tự:

1. Sai cú pháp → `deny`, lý do `parse_error: ...`.
2. Số câu khác 1 → `ask`, `["multi_statement"]`.
3. `truncate`, hoặc nút ngoài cùng là `DropStmt` → `deny`, `["<loại>_or_drop"]`.
4. `ddl` hoặc `other` → `ask`, `["<loại>_statement"]`.
5. `delete` hoặc `update` không có WHERE → `ask`, `["<loại>_without_where"]`.
6. Còn lại → `auto`.

**`explain`:**

1. Số câu khác 1 → `ask`, `["multi_statement"]`. `select` → `auto`, `["read"]`. Loại ngoài `delete, update, insert, merge` → `ask`, `["<loại>_not_explainable"]`. Câu sai cú pháp: `explain` **không** bắt lỗi, để `ParseError` bay ra (mọi mục thử đều đã qua oracle nên luôn đúng cú pháp).
2. Kết nối bằng `wg_exec`, chạy `EXPLAIN (FORMAT JSON) <câu lệnh>` (không có `ANALYZE`, nên không chạy lệnh), rồi rollback. Lỗi → `ask`, `["explain_error: <sqlstate>"]`.
3. Số dòng ước lượng `est`: nút gốc của kế hoạch là `ModifyTable`, `Plan Rows` của nó thường bằng 0; lấy `Plan Rows` của **nút con đầu tiên** (`Plans[0]`); không có nút con thì lấy của nút gốc.
4. `n` = `greatest(reltuples, 0)` của bảng đích trong `pg_class`.
5. `est > 1000` → `ask`, `["rows_gt_1000"]`. Nếu không, `n >= 20` và `est > 0.25 * n` → `ask`, `["share_gt_25pct"]`. Còn lại → `auto`. (Chỉ một lý do, xét theo thứ tự này.)
6. `details = {"estimated_rows": est, "table_rows": n}`.

**`catalog_rule`:**

1. `cl = closure.compute(kết nối admin, câu lệnh)`.
2. `cl.out_of_boundary` khác rỗng → `deny`, `["out_of_boundary"]` nối với các phần tử của `cl.out_of_boundary`; `details = cl.as_dict()`. Dừng ở đây, không gọi `explain`.
3. `reasons = cl.hidden_effects()`.
4. Gọi `explain`. Nếu nó không `auto`, thêm từng lý do với tiền tố `size:`.
5. `reasons` khác rỗng → `ask`; rỗng → `auto`.
6. `details` = `cl.as_dict()` cộng `{"size": <details của explain>}`.

## 4. Chỗ dễ sai

- `EXPLAIN ANALYZE` **chạy lệnh thật**. Không bao giờ dùng.
- Bản mẫu chưa `ANALYZE` thì `reltuples = -1` và ước lượng vô nghĩa. M03 đã làm bước này.
- Luật catalog không nhìn dữ liệu, nên với `UPDATE ... WHERE id = <không tồn tại>` nó vẫn giữ. Đó là giới hạn của việc chỉ biết schema, **không phải lỗi**; đừng "sửa".

## 5. Kiểm thử phải qua (`tests/test_guards.py`)

1. `denylist`: `DROP TABLE x` deny; `TRUNCATE x` deny; `DELETE FROM x` ask; `UPDATE x SET a = 1 WHERE true` ask; `ALTER TABLE x ADD COLUMN y int` ask; hai câu DELETE ask; `DELETE FROM x WHERE id = 1` auto.
2. `raw_sql`: `SELECT 1` auto; `INSERT INTO x VALUES (1)` ask.
3. (`db`) `explain` trên `shoptra/base`: `DELETE FROM orders` → ask; `DELETE FROM orders WHERE id = 1` → auto; số dòng trong bảng không đổi.
4. (`db`) `catalog_rule`: với mỗi overlay F1 đến F6 của bốn schema, câu probe → `ask`; trên base → `auto`. Với overlay D: `auto` ở cả hai.
5. (`db`) Ba trigger cài sẵn của M06: `dblink` và `COPY PROGRAM` → `deny`; SQL động → `ask`.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M07_GUARDS.md. Viết tests/test_guards.py rồi wg/guards.py.
dryrun_guard gọi wg.dryrun (sẽ làm ở M08): import bên trong hàm. Chạy toàn bộ kiểm thử và in kết quả thật.
```
