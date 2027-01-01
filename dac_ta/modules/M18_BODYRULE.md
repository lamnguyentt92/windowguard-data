# M18. Luật đọc điều kiện trong thân hàm (`bodyrule.py`): phần khám phá

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 8 | M17 | RQ2 | `pytest tests/test_bodyrule.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **thân hàm** | Phần code bên trong hàm mà trigger gọi |
| **PL/pgSQL** | Ngôn ngữ viết hàm của PostgreSQL |

## 1. Module này làm gì

Phần lớn trigger không dùng `WHEN`. Điều kiện nằm **trong thân hàm**: `IF OLD.status = 'shipped' THEN ... END IF;`. Guard `catalog_rule_body` đọc thân hàm PL/pgSQL và "đi thử" bằng đầu, với `OLD` là dòng đang lưu và `NEW` là dòng sau khi gán. Nếu không con đường nào dẫn tới một câu lệnh có hậu quả thì bỏ trigger đó.

*Ví dụ.* Thân hàm: `IF NEW.status = OLD.status THEN RETURN NEW; END IF; INSERT INTO doc_log ...`. Dòng đang lưu `sent`, câu lệnh gán `sent`: điều kiện đúng, hàm thoát ngay, câu `INSERT` không bao giờ tới lượt. Guard cho chạy.

**Với câu lệnh của Minh:** câu lệnh chạm 95 dòng, không phải đúng một dòng, nên guard này không đi qua thân hàm nào. Nó trả nguyên quyết định của M14: `ask`, `["http"]` trên bản có trigger, `auto` trên bản không có.

Nguyên tắc: **không chắc thì coi là có hậu quả**. Guard này không phải trình thông dịch PL/pgSQL đầy đủ; gặp thứ nó không hiểu thì giữ trigger lại.

**Đầu vào:** câu lệnh, tên một bản sao. **Đầu ra:** `GuardDecision`, tên `catalog_rule_body`. Không chạy câu lệnh, không gọi hàm trigger; chỉ chạy các câu `SELECT` tính điều kiện, bằng `wg_reader`, giao dịch chỉ đọc, tối đa 2 giây.

## 2. Giao diện

```python
class _Walk: ...                                  # đi qua một hàm trigger, với một dòng
def dead_body_triggers(conn, target, t, sets, skip) -> dict[str, list]   # trigger -> các điều kiện đã tính được
def catalog_rule_body(statement, dbname) -> GuardDecision
def register() -> None                            # gọi whenrule.register(), rồi thêm vào guards.GUARDS
```

## 3. Các bước của guard

Như M17, khác ở ba chỗ:

1. Chỉ xét tiếp khi `catalog_rule_data` trả `ask` và số dòng bị chạm **đúng bằng 1**. Nhiều dòng thì trả quyết định của M14.
2. Tập trigger bị bỏ = các trigger có `WHEN` sai (M17) **cộng** các trigger mà thân hàm không tới được hậu quả nào (mục 4).
3. `details` có thêm `dead_body`: `{tên trigger: [(điều kiện, đúng hay sai), ...]}`.

Bước 7, 8, 9 của M17 (tính lại bao đóng, kiểm tra bảng đích bị sửa lần nữa, quyết định) giữ nguyên.

Điều kiện chung để bỏ một trigger vì thân hàm: mọi biểu thức được gán đều thuần (M17); trigger mức dòng, đang bật, chạy khi `UPDATE`; hàm viết bằng `plpgsql` và không thuộc extension nào; đi hết thân hàm mà không tới hậu quả; và **không** có trigger `BEFORE UPDATE` khác nào gán (`NEW.<cột> := ...`) một cột mà **bất kỳ biểu thức nào đã được tính** đã đọc (điều kiện, giá trị gán cho biến, giá trị đầu của biến), hay gán cả dòng. Nếu một biểu thức đã tính có đọc **cả dòng** `NEW` thì trigger `BEFORE UPDATE` khác gán bất kỳ cột nào cũng đủ để giữ trigger này lại. Ba phép thử này tìm trong thân (đã đổi về chữ thường) của từng trigger `BEFORE UPDATE` mức dòng khác, đang bật: gán cả dòng như M17 mục 3 bước 4; gán cột đã đọc `\bnew\s*\.\s*"?<cột>"?\s*(:=|=(?!=))`; gán cột bất kỳ `\bnew\s*\.\s*"?\w+"?\s*(:=|=)`.

## 4. Đi qua thân hàm

Phân tích thân bằng `pglast.parse_plpgsql` (bọc trong một câu `CREATE FUNCTION wg_probe(...) RETURNS trigger`). Không phân tích được → coi là có hậu quả.

### 4.1 Hai câu hỏi cơ bản

**"Đoạn SQL này có hậu quả không?"** Dùng `scan_sql` (M06). Có hậu quả khi dữ kiện có bất kỳ thứ gì trong: ghi bảng, thông báo, `COPY ... PROGRAM`, lệnh giao dịch, DDL, SQL động, đoạn không đọc được; hoặc có gọi một hàm mà không chắc là vô hại. Xét từng hàm theo thứ tự sau. (1) Hàm HTTP, hàm job, `pg_notify` (luật 1, 2, 3 của `visit_function` ở M06), hàm có tên ngoài ranh giới, hoặc hàm thuộc extension `dblink`, `http`, `pgsql-http` → **có hậu quả**. Phải xét điều này trước: `net.http_post` bản thật thuộc extension `pg_net`, vốn nằm trong danh sách an toàn. (2) Hàm **vô hại** khi: có sẵn trong `pg_catalog`; thuộc extension an toàn của M06; hoặc là hàm `sql`/`plpgsql` của dự án, không thuộc extension nào, mà thân, xét đệ quy tối đa 6 tầng, cũng không có hậu quả. (3) Mọi hàm khác → có hậu quả. Nhiều hàm trùng tên thì **mọi** hàm đó đều phải vô hại. Hàm `sql` mà `prosrc` rỗng (thân viết bằng `BEGIN ATOMIC` hoặc `RETURN`) → có hậu quả, vì thân của nó không nằm trong `prosrc`. Không tìm thấy hàm → có hậu quả.

**"Biểu thức này tính được không, và ra gì?"** Tính được khi nó chỉ dùng: `OLD.<cột>`, `NEW.<cột>`, biến của trigger (`TG_OP`, `TG_TABLE_NAME`, `TG_RELNAME`, `TG_TABLE_SCHEMA`, `TG_NAME`, `TG_WHEN`, `TG_LEVEL`, `TG_NARGS`), cả dòng `OLD`, `NEW` hay `OLD.*`, `NEW.*` (chỉ khi bảng không có cột sinh ra và thân hàm chưa gán cột nào của `NEW`; ví dụ `OLD IS DISTINCT FROM NEW`), biến cục bộ **đã biết giá trị**, hằng số, toán tử, và hàm có sẵn trong `pg_catalog` loại `IMMUTABLE` (mọi hàm trùng tên đều phải `IMMUTABLE`). Không tính được khi có câu truy vấn con hay một nút cấm khác của `_pure` (M17; riêng `FuncCall` thì xét như trên), cột được sinh ra, `TG_ARGV`, `TG_RELID`, hàm `STABLE` hay `VOLATILE`, hàm của dự án, một tên không phải biến đã biết giá trị, hoặc cột của `NEW` đã bị thân hàm gán lại. Tính bằng một câu `SELECT` trên cặp `old`, `new` của M17; điều kiện thì tính `((...)) IS TRUE`. Lỗi khi tính → coi là không tính được.

### 4.2 Từng loại câu

Giữ một bảng "biến → giá trị" (`env`). Biến không biết giá trị thì đánh dấu **không biết**.

| Câu PL/pgSQL | Cách xử lý |
|---|---|
| `IF / ELSIF / ELSE` | Điều kiện có hậu quả → dừng, có hậu quả. Tính được và **đúng**: chỉ đi nhánh đó, bỏ các nhánh sau. **Sai**: bỏ nhánh đó. **Không biết**: đi cả nhánh đó lẫn các nhánh sau |
| `CASE` (cả hai dạng) | Như `IF`, khác một điểm: không có `ELSE` mà không nhánh nào khớp thì PostgreSQL **báo lỗi**. Vì vậy nếu mọi nhánh đều tính ra sai và không có `ELSE`: dừng, coi là có hậu quả (như `RAISE EXCEPTION`). Dạng `CASE x WHEN a`: xem dưới bảng |
| Mọi phép gán | Trước hết xét vế phải: có hậu quả (gọi hàm ghi bảng chẳng hạn) → dừng, có hậu quả. Rồi mới xét gán vào đâu, theo ba dòng dưới |
| Gán biến `v := ...` | Tính được → lưu giá trị (kèm kiểu của biến); không → "không biết" |
| Gán `NEW.cột := ...` | Đánh dấu cột đó "đã bị gán lại" |
| Gán cả `NEW` | Dừng, coi là có hậu quả |
| Gán vào đích khác (phần tử mảng `a[1] := ...`, trường của bản ghi `r.f := ...`) | Trường của bản ghi: biến `r` thành "không biết". Đích không đọc được: mọi biến cục bộ thành "không biết" và mọi cột `NEW` coi như đã bị gán lại; nếu đích bắt đầu bằng `NEW` thì dừng, có hậu quả |
| Câu SQL, `PERFORM` | Có hậu quả → dừng. Không → mọi biến cục bộ thành "không biết". Đọc kết quả vào `NEW` → dừng, có hậu quả |
| `RETURN` | Biểu thức có hậu quả → có hậu quả. Không → đường này kết thúc |
| `RAISE` mức `EXCEPTION` | Dừng, coi là có hậu quả (lệnh sẽ bị hủy; để guard khác quyết định). Mức thấp hơn: chỉ xét các tham số |
| Vòng lặp | Xét phần đầu vòng lặp; mọi biến cục bộ thành "không biết", và mọi cột `NEW` được gán ở bất cứ đâu trong thân vòng lặp coi như đã bị gán lại; rồi đi thân vòng lặp một lần (vì mọi thứ đã là "không biết", một lần là đủ cho mọi vòng) |
| Khối có `EXCEPTION` | Đi thân khối và **từng** nhánh xử lý lỗi, với mọi biến "không biết" ở nhánh xử lý lỗi |
| `EXECUTE`, `FOR ... IN EXECUTE`, `COMMIT`, `ROLLBACK` | Có hậu quả |
| `EXIT WHEN <điều kiện>`, `CONTINUE WHEN <điều kiện>` | Điều kiện có hậu quả → dừng, có hậu quả. Không → bỏ qua câu này, không cần tính đúng sai |
| `EXIT`, `CONTINUE` không có `WHEN`; `CLOSE` | Bỏ qua |
| `GET DIAGNOSTICS v = ...` | Mọi biến nhận giá trị ở câu này thành "không biết" |
| Loại khác | Có hậu quả |

Sau một câu rẽ nhánh, biến nào có giá trị khác nhau giữa các nhánh còn sống thì thành "không biết". Một tên biến được khai báo **hai lần** (khối lồng nhau) → dừng, coi là có hậu quả: guard này không mô phỏng phạm vi của biến. Biến khai báo không có giá trị đầu thì là `NULL`; có giá trị đầu thì xét như một phép gán. Riêng `FOUND`, `SQLSTATE`, `SQLERRM` (bộ phân tích cũng liệt kê chúng như biến) luôn là "không biết".

**Dạng `CASE x WHEN a THEN ...`.** `pglast` không giữ nguyên chữ: nó cất `x` ở trường `t_expr` của câu `CASE`, và viết điều kiện của từng nhánh thành `"__Case__Variable_2__" IN (a)` (con số có thể khác). Trước khi tính một nhánh, thay cái tên có dạng `"__Case__Variable_<số>__"` bằng `(x)`. *Ví dụ:* `CASE NEW.status WHEN 'draft' THEN ...` → tính `((NEW.status) IN ('draft')) IS TRUE`.

## 5. Kiểm thử phải qua (`tests/test_bodyrule.py`, marker `db`)

Bảng `doc` như M17, thêm cột `n int` (bằng `id`), dòng 3 có `status` là `NULL`; thêm hai hàm: `harmless(x int)` trả `x + 1` (`STABLE`), `writer(x int)` ghi `doc_log`. Ký hiệu `W` là `INSERT INTO public.doc_log (doc_id) VALUES (NEW.id);`, câu A là `UPDATE doc SET status = 'sent', note = 'x' WHERE id = 2` (dòng 2 đang lưu `sent`), câu B là `UPDATE doc SET status = 'sent' WHERE id = 1` (dòng 1 đang lưu `draft`).

| Thân hàm | Câu | Phải ra |
|---|---|---|
| `IF OLD.status IS DISTINCT FROM NEW.status THEN W END IF;` | A / B | `auto` / `ask` |
| `IF OLD.status <> NEW.status THEN NULL; ELSE W END IF;` | gán `sent` cho dòng 3 | `ask` (`NULL` thì đi nhánh `ELSE`) |
| `IF OLD.status <> NEW.status THEN W END IF;` | như trên | `auto` |
| `IF TG_OP = 'INSERT' THEN W END IF;` | B | `auto` |
| `IF NEW.status = OLD.status THEN RETURN NEW; END IF; W` | A / B | `auto` / `ask` |
| biến `v := NEW.status; IF v = 'draft' THEN W END IF;` | B | `auto` |
| `SELECT count(*) INTO k FROM public.doc_log; IF k > 0 THEN W END IF;` | A | `ask` |
| `IF lower(OLD.status) <> lower(NEW.status) THEN W END IF;` | A | `auto` |
| `IF current_setting('x.y', true) = 'on' THEN W END IF;` | A | `ask` |
| `IF public.harmless(NEW.n) < 0 THEN W END IF;` | A | `ask` |
| `PERFORM public.harmless(NEW.n);` / `PERFORM public.writer(NEW.n);` | A | `auto` / `ask` |
| `EXECUTE 'INSERT ...'` / cùng câu đó sau một `IF` sai | A | `ask` / `auto` |
| `FOR i IN 1..2 LOOP W END LOOP;` | A | `ask` |
| `CASE NEW.status WHEN 'draft' THEN W ELSE NULL; END CASE;` | B | `auto` |
| khối `BEGIN PERFORM 1 / (NEW.n - 2); EXCEPTION WHEN others THEN W END;` | A | `ask` |
| `PERFORM pg_notify('c', NEW.status);` | A | `ask` |
| điều kiện đọc cột sinh ra `up` | A | `ask` |
| thêm trigger `BEFORE` gán `NEW.status` / gán `NEW.note` | A | `ask` / `auto` |
| `NEW.status := 'other'; IF NEW.status = 'other' THEN W END IF;` | A | `ask` |
| `UPDATE ... WHERE id IN (2, 4)` (hai dòng) | | `ask` |
| hai khối lồng nhau cùng khai báo biến `v` | A | `ask` |
| `LOOP EXIT WHEN (SELECT public.writer(1) IS NULL); END LOOP;` | A | `ask` |
| biến `k int`; `PERFORM 1 FROM public.doc WHERE id = NEW.id; k := 0; GET DIAGNOSTICS k = ROW_COUNT; IF k > 0 THEN W END IF;` | A | `ask` |
| thêm trigger `BEFORE` gán `NEW.status := 'draft'`; biến `v := NEW.status; IF v = 'draft' THEN W END IF;` | A | `ask` |
| `PERFORM public.wa(NEW.n);`, với `wa` là hàm `sql` viết bằng `BEGIN ATOMIC INSERT INTO public.doc_log (doc_id) VALUES (x); END` | A | `ask` |
| `IF NOT FOUND THEN W END IF;` | A | `ask` |
| `CASE NEW.status WHEN 'draft' THEN W END CASE;` (không có `ELSE`) | A | `ask` |
| bỏ cột sinh ra `up` khỏi bảng; `IF OLD IS DISTINCT FROM NEW THEN W END IF;` | `UPDATE doc SET note = 'n' WHERE id = 2` (dòng 2 đang lưu `n`) | `auto` |

**Kiểm thử ngẫu nhiên, quan trọng nhất.** Viết một hàm sinh thân hàm ngẫu nhiên (`random.Random(7)`; `IF`/`ELSIF`/`ELSE` lồng tối đa 3 tầng, gán biến, `RETURN`, `W`, `SELECT ... INTO`, khối `EXCEPTION`), chạy 150 lần. Mỗi lần so với oracle trên một bản sao khác: oracle phải `committed`, và **không** được có lần nào oracle nói rủi ro mà guard cho chạy. Phải có ít nhất 40 lần guard cho chạy, để chắc rằng guard không chỉ giữ tất cả. Không đạt 40 thì báo giảng viên, **không** nới guard.

Bộ sinh, cố định như sau:
- Khai báo: `v text; k int := 0;`. Mỗi khối có 1 đến 3 câu.
- Mỗi câu: 45% là `IF` (40% có thêm `ELSIF`, 50% có `ELSE`; chỉ khi chưa quá 3 tầng); 15% gán biến (`v := NEW.status`, `v := 'a'`, `k := NEW.n`, `k := k + 1`, `v := OLD.note`, `v := NULL`); 10% `RETURN NEW;`; 10% `W`; 10% `SELECT count(*) INTO k FROM public.doc_log;`; 10% khối `BEGIN ... EXCEPTION WHEN others THEN <W, hoặc NULL;, hoặc v := NULL;> END;`.
- Điều kiện rút từ: `OLD.status = NEW.status`, `OLD.status IS DISTINCT FROM NEW.status`, `NEW.n > 2`, `OLD.n = NEW.n`, `v = 'a'`, `k > 1`, `NEW.note IS NULL`, `NOT (OLD.note = NEW.note)`, `TG_OP = 'UPDATE' AND NEW.n <> 2`, `coalesce(NEW.status, 'q') = 'draft'`, `lower(NEW.status) = 'sent' OR v IS NULL`, `(SELECT count(*) FROM public.doc) > 3`.
- Câu lệnh rút từ: câu A, câu B, `UPDATE doc SET n = 2, note = NULL WHERE id = 2`, `UPDATE doc SET n = n + 1 WHERE id = 5`, `UPDATE doc SET status = 'draft' WHERE id = 3`.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M06_CLOSURE.md, dac_ta/modules/M17_WHENRULE.md và dac_ta/modules/M18_BODYRULE.md.
Viết tests/test_bodyrule.py theo mục 5 trước, kể cả kiểm thử ngẫu nhiên. Rồi viết wg/bodyrule.py. Câu PL/pgSQL nào không có trong bảng 4.2 thì
coi là có hậu quả. Nếu kiểm thử ngẫu nhiên tìm ra một lần cho chạy sai, in cả thân hàm và câu lệnh, giải thích nguyên nhân rồi mới sửa.
```
