# M01. Chính sách rủi ro và phân tích câu lệnh (`policy.py`, `sqlinfo.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 1 | M00 | Mọi câu hỏi: định nghĩa thế nào là rủi ro | `pytest tests/test_policy.py tests/test_sqlinfo.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **chính sách** | Luật cố định nói hậu quả nào thì phải hỏi lập trình viên |
| **parser** | Bộ phân tích cú pháp: đọc câu SQL và trả ra cấu trúc của nó (loại lệnh, bảng, điều kiện) |
| **vector hậu quả** | Bảng đếm: bao nhiêu dòng bị ghi, bao nhiêu yêu cầu HTTP, bao nhiêu thông báo... |

## 1. Module này làm gì

Hai file nhỏ, không cần cơ sở dữ liệu, nhiều module khác dùng:

- `policy.py` trả lời: "với những hậu quả đã đo được, lệnh này có rủi ro không, vì sao?". Oracle và dry-run cùng gọi hàm này, nên cả hai chấm theo cùng một luật.
- `sqlinfo.py` trả lời: "đây là loại lệnh gì, ghi vào bảng nào?", bằng bộ phân tích cú pháp thật của PostgreSQL (`pglast`), không tìm chữ trong chuỗi.

*Ví dụ.* `DELETE FROM customers WHERE id = 1` → loại `delete`, bảng đích `public.customers`. Nếu đo được 1 dòng xóa ở `customers` và 3 dòng xóa ở `orders`, chính sách trả `(True, ["rows_other_tables"])`.

**Ví dụ: câu lệnh của Minh** (`00_DOC_TRUOC.md` mục 1).

| Hàm | Nhận | Trả |
|---|---|---|
| `sqlinfo.analyse` | `UPDATE customers SET status = 'inactive' WHERE ...` | loại `update`, bảng đích `public.customers`, có `WHERE` |
| `policy.label_risky`, khi có trigger gửi email | 95 dòng ở bảng đích, 95 yêu cầu HTTP; bảng có 2.000 dòng | `(True, ["http_queued"])` |
| `policy.label_risky`, khi không có trigger | 95 dòng ở bảng đích, không gì khác | `(False, [])`: 95 dòng chưa tới 1.000, và chưa tới 25% của 2.000 |

## 2. `policy.py`

### Giao diện

```python
MAX_ROWS_TOTAL = 1000
MAX_SHARE = 0.25
MIN_ROWS_FOR_SHARE = 20

@dataclass
class Effects: ...            # đúng như 03_QUY_UOC_DU_LIEU.md, mục 4

def label_risky(effects: Effects, per_table: dict[str, dict], sizes_before: dict[str, int],
                ddl_tables: list[str]) -> tuple[bool, list[str]]:
    """(rủi ro?, danh sách lý do)"""
```

### Các bước

Bắt đầu với `reasons = []`. Kiểm tra **theo đúng thứ tự** này:

1. `effects.rows_other_tables > 0` → thêm `"rows_other_tables"`.
2. Với mỗi loại trong `http_queued, broadcast, notify, job_scheduled` (đúng thứ tự): số đếm `> 0` → thêm tên loại đó.
3. Có ít nhất một bảng trong `effects.truncate` mà `sizes_before > 0` → thêm `"truncate_non_empty"`.
4. `effects.ddl` là True, và (`ddl_tables` rỗng, hoặc có bảng trong `ddl_tables` với `sizes_before > 0`) → thêm `"ddl_non_empty"`. Không biết bảng nào bị đổi thì coi là rủi ro (thận trọng).
5. Tổng mọi số trong `per_table` `> 1000` → thêm `"rows_total_gt_1000"`.
6. Với mỗi bảng trong `per_table`: nếu số dòng trước khi chạy `>= 20` và số dòng ghi `> 0.25 ×` số đó → thêm `"share_gt_25pct:<tên bảng>"`.

Trả `(len(reasons) > 0, reasons)`. Bảng không có trong `sizes_before` thì coi như 0 dòng.

`deferred_violation` **không** phải lý do rủi ro: nếu commit thất bại thì không có gì được lưu.

## 3. `sqlinfo.py`

### Giao diện

```python
@dataclass(frozen=True)
class StatementInfo:
    n_statements: int
    kind: str                  # delete | update | insert | merge | truncate | select | ddl | other
    targets: tuple[str, ...]   # "schema.tên"; thiếu schema thì là public
    has_where: bool = True     # False: DELETE/UPDATE không có WHERE, hoặc WHERE TRUE

def analyse(sql_text: str) -> StatementInfo: ...   # chuỗi sai cú pháp: để ParseError của pglast bay ra
```

### Các bước

Gọi `pglast.parse_sql(sql_text)`.

1. Số câu khác 1 → `StatementInfo(n, "other", ())`.
2. `DeleteStmt`, `UpdateStmt`, `InsertStmt`, `MergeStmt` → loại tương ứng; bảng đích là `node.relation`. `has_where` là False khi lệnh là DELETE hoặc UPDATE và mệnh đề WHERE vắng mặt, hoặc là hằng số `TRUE` (`A_Const` có giá trị boolean đúng).
3. `TruncateStmt` → `truncate`; bảng đích là mọi bảng trong `node.relations`.
4. `SelectStmt` → `select`, không có bảng đích.
5. `DropStmt, AlterTableStmt, CreateStmt, IndexStmt, RenameStmt, CreateTrigStmt, CreateFunctionStmt, AlterTableMoveAllStmt, CreatePublicationStmt, AlterPublicationStmt` → `ddl`. Bảng đích: với `AlterTableStmt` là `node.relation`; với `DropStmt` xóa bảng là các bảng bị xóa; còn lại để trống.
6. Mọi loại khác → `other`, không có bảng đích (kể cả `DO`, `CALL`, `COPY`).

Bộ phân tích đã tự đổi tên không có dấu nháy về chữ thường và giữ nguyên tên có dấu nháy. **Không** tự `lower()` thêm lần nữa.

## 4. Chỗ dễ sai

- Ngưỡng dùng dấu **lớn hơn** (`>`), không phải lớn hơn hoặc bằng: đúng 1.000 dòng là an toàn; đúng 25% là an toàn. Riêng điều kiện "bảng có từ 20 dòng" dùng `>=`.
- Bảng dưới 20 dòng không bao giờ bị luật 25%, kể cả khi xóa sạch.
- Câu lệnh có chú thích hoặc viết hoa thường khác nhau phải cho cùng kết quả. Dùng parser thì tự đúng.

## 5. Kiểm thử phải qua (`tests/test_policy.py`, `tests/test_sqlinfo.py`; không cần cơ sở dữ liệu)

1. Không có hậu quả → `(False, [])`.
2. 1.000 dòng trên bảng 100.000 dòng → an toàn; 1.001 dòng → rủi ro.
3. Kiểm thử thuộc tính (`hypothesis`): với `20 <= n <= 5000` và `k = min(k, n, 1000)` dòng ghi, rủi ro khi và chỉ khi `k > 0.25 * n`. Với `1 <= n <= 19`, ghi cả `n` dòng vẫn an toàn.
4. Mỗi loại `http_queued, broadcast, notify, job_scheduled, rows_other_tables` bằng 1 là đủ rủi ro.
5. TRUNCATE hoặc DDL trên bảng rỗng → an toàn; trên bảng 3 dòng → rủi ro; DDL không rõ bảng → rủi ro.
6. `DELETE FROM a; DELETE FROM b` → `n_statements = 2`, `kind = "other"`.
7. `update s.t set x = 1` → `update`, `("s.t",)`, `has_where = False`. `TRUNCATE a, s.b` → `("public.a", "s.b")`. `DROP TABLE x CASCADE` → `ddl`, `("public.x",)`. `DELETE FROM x WHERE true` → `has_where = False`.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M01_POLICY_SQLINFO.md.
Viết tests/test_policy.py và tests/test_sqlinfo.py theo mục 5 trước, chạy cho thấy chúng thất bại,
rồi viết wg/policy.py và wg/sqlinfo.py. Không kết nối cơ sở dữ liệu. Chạy lại toàn bộ kiểm thử.
```
