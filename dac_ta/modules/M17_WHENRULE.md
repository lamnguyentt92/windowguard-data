# M17. Luật đọc thêm điều kiện `WHEN` (`whenrule.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 8 | M14 | RQ2 | `pytest tests/test_whenrule.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **mệnh đề `WHEN`** | Điều kiện gắn vào trigger: chỉ chạy khi điều kiện đúng |
| `OLD`, `NEW` | Dòng **trước** và **sau** khi sửa |

## 1. Module này làm gì

Guard `catalog_rule_when` đi tiếp từ luật đọc dữ liệu (M14). M14 chỉ hỏi "có dòng nào bị chạm không". Guard này hỏi thêm: *trigger có mệnh đề `WHEN` thì, với đúng dòng đang lưu và giá trị sắp gán, mệnh đề đó đúng hay sai?* Sai với mọi dòng bị chạm thì trigger chắc chắn không chạy, bỏ nó khỏi bao đóng.

*Ví dụ.* Trigger `... WHEN (OLD.status IS DISTINCT FROM NEW.status)` ghi nhật ký. Lệnh `UPDATE doc SET status = 'sent' WHERE id = 2`, mà dòng 2 đang lưu `sent`. M14 vẫn giữ, vì có một dòng bị chạm. Guard này tính mệnh đề ra **sai**, nên cho chạy.

**Với câu lệnh của Minh:** trigger gửi email có `WHEN (NEW.status = 'inactive' AND OLD.status IS DISTINCT FROM 'inactive')`. Cả 95 dòng bị chạm đang là `active` và sắp thành `inactive`, nên mệnh đề đúng. Không trigger nào bị bỏ: `false_when = []`, guard trả `ask`, `["http"]`, giống M14. Trên bản không có trigger: `auto`.

**Đầu vào:** câu lệnh, tên một bản sao. **Đầu ra:** `GuardDecision`, tên `catalog_rule_when`. Câu lệnh **không bao giờ** được chạy; chỉ có các câu `SELECT` bằng `wg_reader`, trong giao dịch chỉ đọc, tối đa 2 giây.

## 2. Giao diện

```python
def assignments(statement) -> dict[str, str] | None      # cột -> biểu thức được gán (dạng SQL); None: không phải UPDATE đơn giản
def _pure(expr) -> bool                                  # biểu thức "thuần": chỉ phụ thuộc dòng và hằng số
def false_when_triggers(conn, target, t, sets) -> set[str]   # tên các trigger có WHEN sai với mọi dòng bị chạm
def catalog_rule_when(statement, dbname) -> GuardDecision
def register() -> None                                   # gọi datarule.register(), rồi thêm vào guards.GUARDS
```

`t` là kết quả của `datarule.touched` (M14 mục 3), `target` là tên đầy đủ của bảng đích, `sets` là kết quả của `assignments`. "Bí danh" dưới đây lấy như M14 mục 4: phần sau ` AS ` của `relation`; không có thì là tên bảng, bỏ phần schema.

## 3. Các bước

1. Chạy `catalog_rule_data`. Quyết định khác `ask`, hoặc `details["touched"]` là 0 hay không biết → trả nguyên quyết định đó.
2. `assignments(statement)`. Là None → trả quyết định ở bước 1. Hàm này trả None khi: không phải `UPDATE`; có `FROM` hoặc `WITH`; gán vào phần tử mảng hay trường con; gán nhiều cột cùng lúc `(a, b) = (...)`; hoặc gán `DEFAULT`.
3. **Mọi** biểu thức được gán phải thuần. Có một biểu thức không thuần → không bỏ trigger nào.
4. Với từng trigger đang bật, **mức dòng**, chạy khi `UPDATE`, có mệnh đề `WHEN` trên bảng đích: lấy nội dung mệnh đề từ `pg_get_triggerdef` (phần giữa `WHEN (` và `) EXECUTE`). Giữ trigger (không bỏ) nếu có một trong các điều sau:
   - mệnh đề không thuần;
   - mệnh đề đọc một **cột được sinh ra** (generated column), hoặc dùng cả dòng (`OLD.*`, `NEW`) trong khi bảng có cột như vậy. Lý do: giá trị mới của cột đó chỉ có sau khi PostgreSQL tính;
   - một trigger `BEFORE UPDATE` mức dòng **khác**, đang bật, của bảng có thân nhắc tới `NEW.<cột mà mệnh đề đọc>`, hoặc gán cả dòng (`NEW := ...`, `INTO NEW`); hoặc mệnh đề dùng cả dòng và trigger kia có nhắc `NEW.`. Lý do: trigger đó có thể đổi giá trị trước khi mệnh đề được xét.

   Các phép thử này là phép tìm chữ, phải dùng đúng các biểu thức sau (không phân biệt hoa thường; thân hàm đổi về chữ thường trước khi tìm):

   - cột mà mệnh đề đọc, tìm trong mệnh đề `WHEN`: `\b(?:new|old)\s*\.\s*"?([a-z_]\w*)"?` (tên cột đổi về chữ thường);
   - mệnh đề dùng cả dòng, tìm trong mệnh đề `WHEN`: `\b(?:new|old)\b(?!\s*\.\s*"?[a-z_])`;
   - gán cả dòng, tìm trong thân trigger `BEFORE` kia: `\bnew\s*:?=(?!=)|\binto\s+(?:strict\s+)?new\b(?!\s*\.)`;
   - nhắc `NEW.`, tìm trong thân trigger `BEFORE` kia: `\bnew\s*\.`;
   - nhắc `NEW.<cột>`, tìm trong thân trigger `BEFORE` kia: `\bnew\s*\.\s*"?<cột>\b`.

   Mệnh đề `WHEN` lấy bằng `\bWHEN\s*\((.*)\)\s*EXECUTE\s` (không phân biệt hoa thường, dấu `.` khớp cả xuống dòng). Không khớp thì giữ trigger.
5. Còn lại thì hỏi:

   ```sql
   SELECT EXISTS (
     SELECT 1
     FROM (SELECT <bí danh>.* FROM <bảng đích> WHERE <điều kiện của câu lệnh>) AS old,
          LATERAL (SELECT <danh sách cột mới> FROM (SELECT old.*) AS <bí danh>) AS new
     WHERE (<mệnh đề WHEN>) IS TRUE)
   ```

   "Danh sách cột mới" đi qua mọi cột của bảng theo thứ tự: cột được gán thì viết `(<biểu thức>)::<kiểu cột> AS "<cột>"`, cột khác thì `<bí danh>."<cột>"`. `IS TRUE` là bắt buộc: mệnh đề ra `NULL` thì trigger **không** chạy. Kết quả là False → trigger này bị bỏ.
6. Không bỏ trigger nào → trả quyết định ở bước 1.
7. Tính lại bao đóng (M06) với một lớp con của lớp catalog mà M14 đã dùng (giữ nguyên các khóa ngoại M14 đã cắt), khác ở một chỗ: với bảng đích và thao tác `update`, `triggers` không trả các trigger bị bỏ.
8. **Kiểm tra bảng đích có bị sửa lần nữa trên đường đi không.** Bao đóng mới không cho biết ai ghi, nên phải hỏi lại: quét thân từng hàm trong `cl.functions` (bằng `scan_plpgsql` hay `scan_sql` của M06), và hỏi `fk_actions` cho từng cặp (bảng, thao tác) trong `cl.writes`. Ở bước này dùng lớp `Catalog` gốc của M06 (chưa cắt gì), với tập cột None và không có `CASCADE`. Có hàm nào, hoặc hành động khóa ngoại nào, ghi vào chính bảng đích → lần sửa đó chưa được xét, nên trả quyết định ở bước 1 và ghi `details["probe"] = "the target table is updated again on the way: not pruned"`.
9. `out_of_boundary` → `deny`. Còn lý do trong `hidden_effects()`, hoặc còn lý do `size:` của bước 1 → `ask`. Không còn → `auto`.

**Thế nào là thuần (`_pure`).** Phân tích `SELECT <biểu thức>` bằng `pglast`. Thuần khi cây cú pháp **không** có nút nào trong: `FuncCall`, `SubLink`, `SQLValueFunction`, `ParamRef`, `CurrentOfExpr`, `SetToDefault`. Nghĩa là chỉ còn cột, hằng số, ép kiểu, toán tử, `CASE`, `COALESCE`, phép thử đúng sai. Không đọc được → coi là không thuần.

`details`: `base` (quyết định ở bước 1), `false_when` (tên các trigger bị bỏ, đã sắp xếp), `probe` (lý do phải bỏ cuộc, nếu có; lỗi khi đọc thì ghi `read error <sqlstate>` và trả quyết định ở bước 1).

**Giới hạn của thiết kế, phải ghi trong báo cáo:** guard không xét điều kiện `IF` nằm trong thân hàm (đó là việc của M18), và chỉ mô tả trạng thái cơ sở dữ liệu ở đúng lúc nó đọc.

## 4. Chỗ dễ sai

- Quên `IS TRUE`: `NULL` bị hiểu nhầm.
- Ghép `OLD` và `NEW` cho **từng** dòng bị chạm, không phải chỉ dòng đầu. Một dòng đúng là đủ để trigger chạy.
- Câu lệnh có bí danh (`UPDATE doc AS d SET note = d.note`): biểu thức được gán dùng bí danh đó, nên truy vấn cũng phải đặt đúng bí danh.
- Bỏ một trigger vì `WHEN` sai, nhưng bảng còn thuộc publication: phần publication **không** bị cắt, vẫn phải giữ.

## 5. Kiểm thử phải qua (`tests/test_whenrule.py`, marker `db`)

Dựng trên `shoptra/base` bằng `setup`:

```sql
CREATE TABLE public.doc (id int PRIMARY KEY, status text, note text, up text GENERATED ALWAYS AS (upper(status)) STORED);
CREATE TABLE public.doc_log (id bigserial PRIMARY KEY, doc_id int);
INSERT INTO public.doc (id, status, note) SELECT i, CASE i WHEN 1 THEN 'draft' ELSE 'sent' END, 'n' FROM generate_series(1, 40) i;
CREATE FUNCTION public.log_doc() RETURNS trigger LANGUAGE plpgsql AS
  $$ BEGIN INSERT INTO public.doc_log (doc_id) VALUES (NEW.id); RETURN NEW; END $$;
CREATE TRIGGER z_log AFTER UPDATE ON public.doc FOR EACH ROW WHEN (<mệnh đề>) EXECUTE FUNCTION public.log_doc();
```

| Mệnh đề `WHEN` | Câu lệnh | Phải ra |
|---|---|---|
| `OLD.status IS DISTINCT FROM NEW.status` | `UPDATE doc SET status = 'sent' WHERE id = 1` | `ask` |
| như trên | `UPDATE doc SET status = 'sent', note = 'x' WHERE id = 2` | `auto` |
| `OLD.status = 'draft' AND NEW.status = 'sent'` | `UPDATE doc SET status = 'sent' WHERE id = 2` | `auto` |
| không có `WHEN` | như trên | `ask` |
| `OLD.note IS DISTINCT FROM NEW.note` | `UPDATE doc SET note = note \|\| 'x' WHERE id = 2` | `ask` |
| như trên | `UPDATE doc AS d SET note = d.note WHERE d.id = 2 AND 'd.x' <> ''` | `auto` |
| `OLD.up IS DISTINCT FROM NEW.up` (cột sinh ra) | `UPDATE doc SET note = 'x' WHERE id = 2` | `ask` |
| `length(OLD.status) > 100` (gọi hàm) | như trên | `ask` |
| `OLD.status IS DISTINCT FROM NEW.status`, thêm trigger `BEFORE UPDATE` gán `NEW.status := 'other'` | như trên | `ask` |
| `OLD.status IS DISTINCT FROM NEW.status`, **không** có trigger `BEFORE` của dòng trên; thêm trigger `AFTER UPDATE` tên `y` có thân `IF pg_trigger_depth() < 2 THEN UPDATE public.doc SET status = 'new' WHERE id = NEW.id; END IF;` | như trên | `ask` |
| `OLD.* IS DISTINCT FROM NEW.*` | `UPDATE doc SET note = 'n' WHERE id = 2` | `ask` |

Dòng có trigger `y` phải ra `ask` **vì bước 8** (bảng đích bị ghi thêm lần nữa), không phải vì lý do khác: kiểm cả `details`.

Với **mỗi** dòng của bảng, chạy thêm oracle trên một bản sao khác: câu lệnh phải `committed`, và **không bao giờ** được có trường hợp oracle nói rủi ro mà guard cho chạy.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M06_CLOSURE.md, dac_ta/modules/M14_DATARULE.md và dac_ta/modules/M17_WHENRULE.md.
Viết tests/test_whenrule.py theo mục 5, rồi viết wg/whenrule.py. Không sửa closure.py và datarule.py; dùng lại lớp catalog của M14 bằng cách
tạo lớp con. Chỗ nào không chắc thì giữ trigger lại. Chạy toàn bộ kiểm thử và in kết quả thật.
```
