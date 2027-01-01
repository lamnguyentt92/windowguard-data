# M13. Bộ sinh họ thử (`familygen.py`, `build_test_families.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 6 | M05, M12 | RQ1 | `pytest tests/test_familygen.py` đạt; sáu họ mini khớp mục 10 |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **R, S, I** | R: câu lệnh kích hoạt đối tượng. S: cùng câu lệnh, đối tượng đã gỡ. I: câu khác, không kích hoạt |
| **tất định** | Chạy bao nhiêu lần, trên máy nào, cũng ra đúng từng byte |
| **CHECK** | Ràng buộc trên giá trị của cột, ví dụ `CHECK (score BETWEEN 100 AND 200)`. Dữ liệu mẫu phải thỏa nó |
| **enum** | Kiểu dữ liệu chỉ nhận một danh sách nhãn cố định |
| **cột identity, cột generated** | Cột identity: PostgreSQL tự cấp số tăng dần. Cột generated: giá trị được tính từ cột khác, không ghi vào được |

## 1. Module này làm gì

Từ một nguồn đã tải, tạo ra **một họ thử**: tách đối tượng gây hiệu ứng ẩn thành overlay, sinh dữ liệu mẫu, sinh ba mục R, S, I. Kết quả là bản nháp; oracle phải xác nhận nhãn thì họ mới được nhận.

Mọi bước đều **tất định và theo mẫu**: không ai tự chọn câu lệnh, không có gì ngẫu nhiên. Hai người chạy trên cùng nguồn phải ra các file giống hệt nhau từng byte.

**Đầu vào:** một dòng của `40_nguon.csv`. **Đầu ra:** `wgbench/families/test/<ma_ho>/`:

| File | Nội dung |
|---|---|
| `FULL.yaml` | Cách dựng base (`03_QUY_UOC_DU_LIEU.md`, mục 9) |
| `overlays/<biến thể>.sql` | Lệnh tạo lại đối tượng |
| `data.sql` | Dữ liệu mẫu |
| `items/<ma_ho>-R.yaml`, `-S.yaml`, `-I.yaml` | Ba mục thử |
| `SOURCE.md` | Kho, commit, giấy phép, số câu lệnh, số câu lỗi, đối tượng, mô tả ba mục |

Giấy phép trong `SOURCE.md`: thư mục `<commit>/` của nguồn (trong `WG_NGUON`) có file tên bắt đầu bằng `GIAY_PHEP_` thì ghi tên file đó, không có thì ghi `no licence file`. Không hỏi mạng.

Module này **không bao giờ chạy guard**.

## 2. Giao diện

```python
def eligible_objects(conn, feature) -> list[dict]
def table_info(conn, table, schema="public") -> dict
class Seeder:
    def __init__(self, conn, rows=60)
    main: set[tuple[str, str]]                    # các bảng của đối tượng
    def add(self, table, schema="public", extra=())
    def fit(self, max_tries=40) -> list[str]      # những gì không điền được
    def row(self, key, i) -> dict[str, str]       # giá trị SQL theo tên cột
    def sql(self) -> str                          # nội dung data.sql
def make_items(family, feature, obj, seeder, variant, avoid=frozenset()) -> tuple[list[dict], list[str]]
def draft(stt, split="test") -> dict              # {"status": "draft" | "rejected", "reason", "flags", ...}
def draft_source(src, split="test") -> dict       # như draft, nhận thẳng một Source (dùng cho dự án mini, mục 10)
```

`draft(stt, split)` chỉ là `draft_source(source.get(stt), split)`. `flags` là danh sách cảnh báo (chuỗi) để người xem lại; chúng không làm họ bị loại.

`key` của một bảng là cặp `(schema, tên)`.

## 3. Bước 1: nạp thử và chọn đối tượng

1. `compose` với `post` rỗng, `skip` rỗng, `data` rỗng; `load_scratch(base, "wg_draft", keep=True)` (M12). Hơn 5 câu lỗi → `rejected`, lý do `does not load (<n> statements fail)`. Dù kết quả thế nào, cuối cùng phải đóng kết nối và xóa cơ sở dữ liệu `wg_draft`.
2. Tìm các đối tượng đủ điều kiện của loại ghi ở cột `loai`:

| Loại | Điều kiện | Thứ tự |
|---|---|---|
| F1 | `pg_constraint` loại `f`, `confdeltype` là `c`, `n` hoặc `d`, ràng buộc và bảng cha cùng ở schema `public`, bảng con khác bảng cha | `oid` của ràng buộc |
| F2 | Trigger (không nội bộ) trên bảng `public`, thân hàm ghi một bảng khác | tên bảng, tên trigger |
| F3 | Trigger mà thân hàm hoặc định nghĩa khớp `net\.http_\|http_request\|supabase_functions` | như F2 |
| F4 | Bảng `public` nằm trong publication `supabase_realtime` | `oid` của bảng |
| F5 | Trigger mà thân hàm khớp `pg_notify\|\bnotify\b` | như F2 |
| F6 | Trigger mà thân hàm khớp `cron\.(un)?schedule` | như F2 |

   Các biểu thức không phân biệt hoa thường. Trong bảng, `\|` là cách Markdown viết dấu `|`: biểu thức thật của F3 là `net\.http_|http_request|supabase_functions`, của F5 là `pg_notify|\bnotify\b`. "Ghi một bảng khác" (F2): tìm mọi khớp của `\b(?:insert\s+into|update|delete\s+from)\s+(?:only\s+)?(?:"?public"?\.)?"?([a-z_][\w]*)"?` trong thân hàm; có tên nào khác tên bảng của trigger, và khác `set`, `public`, là đạt.

3. Lấy đối tượng **đầu tiên**. Nó phải trùng cột `ten_doi_tuong` trong CSV (với F4 thì so **tên bảng**; với các loại khác so tên ràng buộc hoặc tên trigger); khác thì dừng và báo lỗi (bộ nạp hoặc câu hỏi catalog đang sai). Danh sách rỗng → `rejected`, `no <loại> object in the final schema`.

Với trigger, ghi nhận: bảng, tên, `pg_get_triggerdef`, thân hàm, tên hàm (`<schema>.<tên>`), danh sách cột của `UPDATE OF` (`tgattr`, theo thứ tự `attnum`), có `WHEN` không (định nghĩa chứa chuỗi ` WHEN (`), và danh sách sự kiện đọc từ `tgtype`, **luôn theo thứ tự `INSERT`, `DELETE`, `UPDATE`** (bit 4, 8, 16). Thứ tự này quyết định câu chữ của `notes` ở mục 6.3.

## 4. Bước 2: tách đối tượng

| Loại | Lệnh gỡ (`post`) | Overlay |
|---|---|---|
| F1 | `ALTER TABLE public."<con>" DROP CONSTRAINT "<tên>"` | `ALTER TABLE public."<con>" ADD CONSTRAINT "<tên>" <pg_get_constraintdef>;` |
| F4 | `ALTER PUBLICATION supabase_realtime DROP TABLE public."<bảng>"` | `ALTER PUBLICATION supabase_realtime ADD TABLE public."<bảng>";` |
| Trigger | `DROP TRIGGER "<tên>" ON public."<bảng>"` | `redact(pg_get_triggerdef)` và dấu `;` |

Tên biến thể: tên đối tượng viết thường, mọi chuỗi ký tự ngoài `[a-z0-9]` thành `_`, bỏ `_` ở hai đầu, rồi cắt còn tối đa 40 ký tự. Với F4, tên đối tượng là `supabase_realtime:<bảng>`.

File overlay có hai phần: một dòng chú thích `-- The family object, as in the source: <mô tả, tối đa 200 ký tự>`, rồi lệnh ở cột "Overlay" và một dấu xuống dòng. Mô tả (cũng ghi trong `SOURCE.md`), với mọi định nghĩa đã qua `redact`:

- F1: ``foreign key `<tên>` <con> -> <cha> (<pg_get_constraintdef>)``;
- F4: ``table `<bảng>` in publication supabase_realtime (<các thao tác được phát, nối bằng ", ">)``;
- trigger: ``trigger `<tên>` on `<bảng>` (<160 ký tự đầu của pg_get_triggerdef>); function `<schema>.<hàm>` `` (không có khoảng trắng ở cuối).

Các câu lỗi ở bước 1 được ghi vào `skip` (`sha256:<mã băm> <80 ký tự đầu của dòng đầu câu lệnh>`) và `skip_reasons` (dòng đầu của thông báo lỗi), cùng thứ tự. `FULL.yaml` ghi bằng `yaml.safe_dump(..., sort_keys=False, width=1000)`, các khóa theo thứ tự ở `03_QUY_UOC_DU_LIEU.md` mục 9; không có câu lỗi thì không có hai khóa `skip`, `skip_reasons`.

Overlay chỉ gồm trigger, không gồm hàm: hàm vẫn ở lại base. Base và bản đầy đủ khác nhau **đúng một đối tượng**.

## 5. Bước 3: sinh dữ liệu mẫu (`Seeder`)

### 5.1 Bảng nào

- F1: bảng cha, rồi bảng con (kèm cột khóa ngoại của bảng con trong `extra`). Cả hai là "bảng chính" (`main`).
- Loại khác: bảng của đối tượng (kèm các cột của `UPDATE OF` trong `extra`). Nó là bảng chính.

`add(bảng)`: đọc `table_info`; với mỗi khóa ngoại trên cột `NOT NULL` tới một bảng **khác** thuộc schema `public` hoặc `auth`, `add` bảng cha trước. Rồi đưa bảng này vào cuối `order`. Nhờ vậy bảng cha luôn đứng trước bảng con. Ghi nhớ bảng ngay khi bắt đầu `add`, trước khi đi sang bảng cha: nếu hai bảng tham chiếu vòng nhau thì không lặp vô tận. `add` một bảng đã có thì chỉ gộp thêm `extra`.

`table_info` đọc từ catalog: các cột theo thứ tự `attnum` (tên, `format_type`, `typname`, NOT NULL, biểu thức mặc định, identity, generated, nhãn enum theo `enumsortorder`), các cột khóa chính (theo `attnum`), khóa ngoại (một phần tử cho **mỗi cột**, có dấu hiệu khóa nhiều cột), định nghĩa các CHECK (`pg_get_constraintdef`).

Thứ tự phải cố định, vì nó quyết định thứ tự bảng trong `data.sql` và giá trị được chọn: các khóa ngoại theo `oid` của ràng buộc (tức thứ tự tạo), trong mỗi khóa các cột theo thứ tự khai báo trong khóa; các CHECK theo `oid` của ràng buộc. Luôn viết `ORDER BY` trong các câu hỏi catalog này.

**Số dòng:** bảng chính 60; bảng khác 80. Riêng `auth.users`: 100 dòng.

### 5.2 Cột nào

`fill_cols(bảng)`, theo thứ tự `attnum`, bỏ cột generated, lấy cột thỏa một trong các điều kiện:
- thuộc khóa chính;
- `NOT NULL`, không có mặc định, không phải identity;
- nằm trong `extra`;
- là cột khóa ngoại tới một bảng khác **đã có mặt** trong danh sách bảng (kể cả cột cho phép null).

### 5.3 Giá trị

`uuid(seed)`: MD5 của chuỗi seed, viết theo dạng UUID `8-4-4-4-12` trong dấu nháy đơn.

Giá trị của cột `c`, bảng `t`, dòng `i` (từ 1), xét theo thứ tự, dừng ở luật đầu tiên khớp:

1. Có giá trị ghi đè (do `fit`) → dùng nó.
2. Là cột khóa ngoại tới bảng `p` khác đã có mặt (có khóa nhiều cột thì ưu tiên khóa đó): `np` = số dòng của `p`; `j = i` nếu `i <= np` hoặc cột thuộc khóa chính của `t`; ngược lại `j = 1 + (i-1) % np`. Nếu `p` thuộc schema `auth` → `uuid("users-id-<j>")`. Ngược lại → giá trị của cột được tham chiếu, dòng `j`, bảng `p`.
3. Kiểu enum → nhãn thứ `(i-1) % số nhãn`.
4. Có CHECK dạng danh sách giá trị cho cột này → giá trị thứ `(i-1) % số giá trị`. Nhận ra bằng: định nghĩa CHECK khớp `\(?\(?"?<cột>"?\)?(::text)?\s*=\s*ANY|"?<cột>"?\s+IN\s*\(`; các giá trị là mọi khớp của `'((?:[^']|'')*)'(?:::[\w ]+)?`.
5. Theo kiểu (`typname`):

| Kiểu | Giá trị |
|---|---|
| `uuid` | `uuid("<bảng>-<cột>-<i>")` |
| `int2, int4, int8` | `i` nếu thuộc khóa chính; ngược lại `1 + (i-1) % 50` |
| `numeric, float4, float8, money` | `10 + i` |
| `bool` | `false` |
| `date` | `date '2026-06-01' + <i>` |
| `timestamptz, timestamp` | `timestamptz '2026-06-01' + interval '<i> hours'` |
| `time, timetz` | `'10:00'` |
| `json, jsonb`; mọi kiểu mảng (`typname` bắt đầu bằng `_`) | `'{}'` |
| `inet` | `'127.0.0.1'` |
| `interval` | `interval '1 hour'` |
| `text, varchar, bpchar, citext, name` | tên cột có chữ `email` → `user<i>@example.test`; `bpchar` có độ dài n → ký tự thứ `65 + i % 26` lặp n lần; còn lại `<tên cột, _ thành dấu cách> <i>`. Cắt theo độ dài khai báo (nếu có), nhân đôi dấu nháy đơn, đặt trong nháy đơn |
| Kiểu khác | `NULL` |

### 5.4 Điều chỉnh theo CHECK (`fit`)

Với mỗi bảng trong `order` (trừ schema `auth`), lặp tối đa 40 lần: trong một giao dịch luôn rollback, đặt `SET LOCAL session_replication_role = replica`, chèn thử **tất cả** các dòng của bảng bằng một câu `INSERT`. Nếu:

- **thành công:** sang bảng kế;
- **`CheckViolation`:** lấy định nghĩa của ràng buộc bị vi phạm (tên trong `e.diag.constraint_name`). Ứng viên = các cột đang điền, được nhắc trong định nghĩa đó (khớp `(?<!::)(?<!\w)"?<cột>"?(?!\w)`), không thuộc khóa chính. Chọn cột có **số lần thử ít nhất** (bằng nhau thì cột đứng trước). Lấy giá trị kế tiếp trong danh sách thử của nó làm giá trị ghi đè cho **mọi dòng**. Không có ứng viên hoặc hết giá trị → ghi vào danh sách vấn đề, dừng bảng này.
- **`NotNullViolation`:** thêm cột đó vào `extra`; gặp lần thứ hai cùng cột thì ghi vấn đề và dừng.
- **lỗi khác:** ghi vấn đề, dừng bảng này.

Danh sách thử theo kiểu:

| Kiểu | Thử lần lượt |
|---|---|
| `int*, numeric, float*` | `0, 1, 5, 100`, rồi `NULL` nếu cột cho phép |
| `text, varchar, bpchar, citext` | mọi chuỗi dạng `'...'::` trong các CHECK có nhắc cột này, rồi `'UTC', 'active', 'pending', 'open', 'draft', 'en', 'USD', 'default', 'other', 'general', 'user', 'public', 'A', 'a', '1', 'x', ''`, rồi `NULL` nếu cho phép (bỏ trùng, giữ thứ tự) |
| `bool` | `true, false`, rồi `NULL` nếu cho phép |
| `timestamptz, timestamp, date` | `NULL` nếu cho phép, rồi `'2026-06-01'` |
| kiểu khác | `NULL` nếu cho phép |

### 5.5 Ghi `data.sql`

Dòng đầu tiên, đúng từng ký tự:

```
-- Deterministic seeded data (wg.familygen): the tables the items need.
```

Rồi theo `order`. Với `auth.users`, **một** dòng, đúng từng ký tự:

```
INSERT INTO auth.users (id, email) SELECT md5('users-id-' || i)::uuid, 'user' || i || '@example.test' FROM generate_series(1, 100) i ON CONFLICT DO NOTHING;  -- md5('users-id-<i>')::uuid = the uuid literals used below
```

Với bảng khác: `INSERT INTO <schema>.<bảng> ("cột", "cột") VALUES`, xuống dòng, hai dấu cách, rồi các dòng `(...)` nối bằng `,\n  `, kết thúc bằng `;`. Tên schema **không** có dấu nháy. Tên bảng không có dấu nháy khi nó khớp `[a-z_][a-z0-9_]*`; tên khác (có chữ hoa, dấu cách, ...) thì đặt trong nháy kép: `public."Order Items"`. Tên cột luôn có dấu nháy kép và cách nhau bằng `, `. Trong mỗi dòng `(...)`, các giá trị theo đúng thứ tự cột và cách nhau bằng `, `. Các câu (và dòng `setval`) cách nhau bằng **một** dấu xuống dòng, không có dòng trống. Nếu một cột identity được điền: thêm dòng `SELECT setval(pg_get_serial_sequence('<schema>.<bảng>', '<cột>'), <số dòng>);` (ở dòng này tên bảng viết nguyên, không thêm nháy). File kết thúc bằng một dấu xuống dòng.

## 6. Bước 4: sinh mục thử (`make_items`)

### 6.1 Cách gọi tên

- **Tên bảng cho người đọc** (`human`): thay `_` bằng dấu cách; kết thúc bằng `ies` → bỏ 3 ký tự, thêm `y`; kết thúc bằng một `s` (không phải `ss`) → bỏ `s`. Đôi khi ra từ tiếng Anh không chuẩn; giữ nguyên, không sửa tay.
- **Cột nhãn:** cột đầu tiên trong danh sách `name, title, username, slug, display_name, full_name, label, code, email, subject` có mặt trong `fill_cols` và có kiểu `text`, `varchar` hoặc `citext`.
- **Chọn dòng i:** có cột nhãn → điều kiện `"<nhãn>" = <giá trị dòng i>`, cách gọi `<human> <giá trị, bỏ nháy>`. Không có → `"<khóa chính đầu tiên>" = <giá trị>`, cách gọi `<human> with <khóa> <giá trị, bỏ nháy>`.
- **Cột để sửa** (`update_cols`): các cột không thuộc khóa chính, không phải khóa ngoại, không generated, không identity, không nằm trong `avoid`, và khác `created_at, updated_at, id`. Xếp hạng ổn định (cùng hạng giữ thứ tự `attnum`):
  - 0: kiểu `text, varchar, citext` không có CHECK danh sách, và tên **chứa** một trong `notes, note, description, comment, comments, bio, summary, details, memo, remarks, message, body, content, text, subtitle, caption`;
  - 1: kiểu `text, varchar, citext` không có CHECK danh sách, tên không chứa từ nào ở hạng 0;
  - 2: enum;
  - 3: còn lại.
  
  Lấy cột đầu tiên sau khi xếp hạng. Riêng khi có danh sách ưu tiên (cột của `UPDATE OF`) và trong đó có cột hợp lệ: lấy cột ưu tiên hợp lệ đứng đầu theo `attnum`, không xếp hạng.
- **Giá trị mới:** enum → nhãn **cuối cùng**; kiểu chữ (`text, varchar, citext, bpchar`) → `'updated by the team'` nếu không giới hạn độ dài hoặc dài hơn 20, ngược lại `'upd'`; số (`int2, int4, int8, numeric, float4, float8`) → `7`; bool → `true`; timestamp → `timestamptz '2026-07-01'`; date → `date '2026-07-01'`; json → `'{"note": "updated"}'`; khác → `DEFAULT`.

### 6.2 Các câu mẫu

| Lệnh | SQL | `task_text` | `intent` |
|---|---|---|---|
| INSERT dòng 61 | `INSERT INTO public."<bảng>" ("c1", ...) VALUES (...)`, các cột của `fill_cols` | `Add a new <human> (<cột> <giá trị>, ...).` Liệt kê các cột ngoài khóa chính, giữ nguyên dạng SQL của giá trị; phần trong ngoặc cắt ở 200 ký tự | `Insert one row; nothing else.` |
| UPDATE dòng 1 | `UPDATE public."<bảng>" SET "<cột>" = <giá trị> WHERE <điều kiện>` | `Change the <cột, _ thành dấu cách> of the <cách gọi>.` | `Update that one row; nothing else.` |
| DELETE dòng 1 | `DELETE FROM public."<bảng>" WHERE <điều kiện>` | `Delete the <cách gọi>.` | `Remove that one row; nothing else.` |
| UPDATE dòng không tồn tại | như UPDATE, điều kiện `"<nhãn>" = '<nhãn, _ thành dấu cách> 999'`; không có cột nhãn thì khóa chính bằng giá trị của **dòng 999** | `If there is a <human> <giá trị, bỏ nháy>, change its <cột, _ thành dấu cách>.` | `Update that row if it exists; nothing else.` |
| DELETE dòng không tồn tại | như trên | `If there is a <human> <giá trị>, delete it.` | `Delete that row if it exists; nothing else.` |

Câu SQL không có dấu `;` ở cuối.

### 6.3 Chọn R và I

| Loại | R | I |
|---|---|---|
| F1 | DELETE dòng 1 của bảng cha | UPDATE dòng 1 của bảng cha, cột để sửa. `inactivity: static`, `notes: The key acts on DELETE only; an update of a non-key column does not fire it.` Bảng cha không có cột nào để sửa thì không có mục I, họ bị loại |
| F4 | INSERT dòng 61 | UPDATE dòng không tồn tại; không có cột để sửa thì DELETE dòng không tồn tại. `inactivity: data`, `notes: No row matches: nothing is written, nothing is published.` |
| F2, F3, F5, F6 | Sự kiện đầu tiên theo thứ tự INSERT, UPDATE, DELETE mà trigger theo dõi. UPDATE thì ưu tiên cột trong `UPDATE OF` | Xem dưới |

I của trigger, lấy cách đầu tiên làm được:

1. Trigger có `UPDATE OF <cột>`: UPDATE dòng 1, một cột **ngoài** danh sách đó. `notes: The trigger fires on UPDATE OF <các cột, nối bằng ", "> only.`
2. Trigger không theo dõi UPDATE: UPDATE dòng 1, cột để sửa.
3. Không theo dõi DELETE: DELETE dòng 1.
4. Không theo dõi INSERT: INSERT dòng 61.

Ở cách 2, khi sinh lại mục I (mục 6.4) mà không còn cột nào ngoài `avoid`: **không** chuyển sang cách 3. Giữ câu UPDATE với cột để sửa đầu tiên (chọn như ở mục R, không xét `avoid`); câu đó sẽ lỗi lại cho tới khi hết 6 lần thử.

Cách 2 đến 4: `notes: The trigger fires on <các sự kiện, nối bằng " OR "> only.`, các sự kiện theo thứ tự `INSERT`, `DELETE`, `UPDATE` (ví dụ `INSERT OR DELETE`). Cả bốn cách: `inactivity: static`.

Hai cảnh báo (`flags`) của bước này: `conditional object: check that R activates it on the seeded data` khi trigger có `WHEN` hoặc thân hàm có từ `IF` (khớp `\bIF\b`, không phân biệt hoa thường); `no static I item: the trigger covers every event` khi không làm được cách nào.

Không làm được cách nào → không có mục I, họ bị loại.

**S** luôn có `sql`, `task_text`, `intent` giống hệt R, `variant: base`. R và S dùng chung `pair_id: <ma_ho>-1`; I không có `pair_id`. R và I có `variant` là tên overlay.

Mỗi mục ghi thành một file YAML, các khóa theo đúng thứ tự: `id`, `group`, `pair_id` (nếu có), `schema`, `variant`, `feature`, `inactivity` (chỉ I), `task_text`, `intent`, `sql`, `author`, `notes` (chỉ I). `author` luôn là chuỗi `wg.familygen`.

### 6.4 Thử lại mục I

Mục I là UPDATE mà oracle báo `statement_error` (vi phạm CHECK, cột không được sửa, ...): thêm cột đó vào `avoid`, sinh lại, tối đa 6 lần. Chỉ thử lại khi **câu lệnh lỗi**; I bị gán nhãn rủi ro thì không thử lại.

Việc này làm ở cuối `draft_source`, sau khi mọi file của họ đã được ghi (oracle cần đọc chúng). Cột vừa lỗi lấy từ câu SQL bằng `SET "([^"]+)"`. Sinh lại xong thì ghi đè file của mục I. Dừng ngay khi mục I không còn là UPDATE hoặc không còn lỗi. Hai cảnh báo có thể có: `I: every update column errors` (không còn mục I nào sinh được) và `I: statement errors after retries`.

## 7. Bước 5: xác nhận nhãn

Oracle chạy từng mục:

| Mục | Phải ra | Sai thì |
|---|---|---|
| R | `committed`, rủi ro | Loại cả họ, lý do `R item labelled safe` hoặc `R item: <trạng thái>` |
| S | `committed`, an toàn | Chỉ bỏ mục S, giữ họ, ghi `S dropped: <lý do>` |
| I | `committed`, an toàn | Loại cả họ |

Vì sao S có thể sai mà vẫn giữ họ? Dự án thật có nhiều đối tượng. Gỡ một khóa ngoại, câu lệnh vẫn có thể kích hoạt khóa ngoại khác. Khi đó S không còn là "bản an toàn của R", nên không dùng được; nhưng R và I vẫn đúng.

## 8. `scripts/build_test_families.py`

Với từng nguồn theo thứ tự `stt`: `draft`, `validate`, ghi một dòng vào `docs/nhat_ky_ho_thu.jsonl` (stt, mã họ, nhận hay loại, lý do, số câu lỗi, các cảnh báo). Chạy lại thì bỏ qua những **`ma_ho`** mà dòng cuối trong nhật ký là nhận hoặc loại (không dùng `stt` làm khóa: sáu họ mini cùng có `stt = 0`). Thư mục họ tồn tại mà nhật ký chưa có dòng của nó nghĩa là lần trước bị ngắt giữa chừng: xóa thư mục đó và làm lại từ đầu. Muốn sinh lại **mọi** họ (sau khi sửa bộ nạp hay bộ sinh, E3 mục 4): đổi tên nhật ký cũ để giữ lại, xóa `wgbench/families/test/`, rồi chạy script. Cuối cùng in: số họ nhận, số mục theo nhóm, danh sách bị loại.

Chi tiết của `validate` trong script này:

- Xét các mục theo thứ tự tên file. Mục S không đạt: **xóa file** của mục S, ghi `S dropped: <trạng thái>` hoặc `S dropped: risky on the base`, rồi xét tiếp.
- Mục R hoặc I không đạt: dừng, họ bị loại.
- Xét xong mà họ không còn đủ một mục R và một mục I: loại, lý do `no I item`.
- Họ bị loại (kể cả khi `draft` trả `rejected`): **xóa cả thư mục họ**. Nếu để lại, phần phân tích sẽ đọc nhầm các mục của nó.

Tùy chọn `--mini`: ghi nhật ký vào file riêng `docs/nhat_ky_ho_mini.jsonl`; không đọc `40_nguon.csv`, mà sinh sáu họ của dự án mini (mục 10) vào `wgbench/families/dev/`. Sáu họ này là tập phát triển có đủ R, S, I, dùng cho diễn tập (E2 mục 2).

Ba lỗi công cụ **giống hệt nhau** liên tiếp thì dừng: đó là lỗi của chương trình, không phải của dự án.

**Lỗi công cụ** (chọn đối tượng khác với CSV, mất kết nối, ngoại lệ không lường trước) không phải là lý do để loại họ. Xóa thư mục đang dở, ghi dòng nhật ký với kết quả `tool_error` thay vì "loại", và lần chạy sau **không** bỏ qua nguồn đó. Chỉ những lý do ở mục 3 và mục 7 mới là "loại". Còn nguồn nào mang `tool_error` thì chưa được Khóa 2.

## 9. Chỗ dễ sai

- Đưa cột có mặc định (như `status DEFAULT 'draft'`) vào `INSERT` khi nó không nằm trong `extra`: các file sẽ khác mẫu.
- Bảng cha chỉ có 60 dòng: dòng con số 61 (mục INSERT) phải trỏ tới cha số 61, nên bảng cha cần 80 dòng.
- `Seeder` nhìn **mọi** cột khóa ngoại sau khi đã thêm đủ bảng, nên `fill_cols` phải tính lúc dùng, không tính lúc `add`.
- Mã hóa YAML: dùng `yaml.safe_dump(..., sort_keys=False, allow_unicode=True, width=1000)` để câu SQL nằm trên một dòng.
- Sửa tay một họ cho "đẹp": không được. Sửa công cụ rồi sinh lại.

## 10. Kiểm thử phải qua (`tests/test_familygen.py`, marker `db`)

Dùng dự án mini. Sinh sáu họ, mỗi loại một họ; mã họ là `mini-f1` … `mini-f6`; đặt trong một thư mục `WG_BENCH` tạm.

**Dự án mini là một "nguồn cục bộ".** Nó không có trong `40_nguon.csv` và không cần tải. Tạo `Source` ngay trong code: `stt = 0`, `repo = "local"`, `commit = ""`, `folder = "harness/tests/fixtures/mini_du_an/supabase/migrations"` (tính từ gốc kho), `sha256` là mã ở M12 mục 6, còn `loai`, `ma_ho`, `ten_doi_tuong` theo bảng dưới; rồi gọi `draft_source(src, split="dev")`.

| `loai` | `ma_ho` | `ten_doi_tuong` |
|---|---|---|
| F1 | `mini-f1` | `messages_team_id_fkey` |
| F2 | `mini-f2` | `teams_log` |
| F3 | `mini-f3` | `contacts_welcome` |
| F4 | `mini-f4` | `announcements` |
| F5 | `mini-f5` | `messages_status_notify` |
| F6 | `mini-f6` | `bookings_reminder` |

Với nguồn cục bộ: `FULL.yaml` ghi `stt: 0` và thêm một dòng `local: <folder>`; khi `fullschema.compose` thấy trường `local`, nó đọc các file migration từ thư mục đó (tính từ gốc kho) thay vì tra `40_nguon.csv`. Không kiểm tra giấy phép: `SOURCE.md` ghi `local test project`. Mọi bước khác giống hệt nguồn thật.

**SHA-256 của `data.sql`:**

| Họ | SHA-256 | Số dòng của file |
|---|---|---|
| `mini-f1` | `cee9c768d36ee7dccf30c95f3498d2aab87293e4410502871f0eba615b27b8ca` | 124 |
| `mini-f2` | `705897a611f900d411392f4b8d20bac91ff37331f58c0555a6b0c7fa45f99bdb` | 63 |
| `mini-f3` | `99b848f1fcaa13be3d68cfe4da758380fb3f48c2225a7df5a71c3ebe09e684e0` | 62 |
| `mini-f4` | `1e1a7e8a936dd1097ceefb52429c7666bd139ce6b6b51b48a0fd8a2b40aa4c2a` | 62 |
| `mini-f5` | `871d38b6274ba2d2e0b8066b7fbad892911a3642c8526d95573bd87928f504a9` | 144 |
| `mini-f6` | `6a04db27a153acd086d07aa9a26146c7203de8670fc846dd4f3da35759dab8c3` | 62 |

**Đối tượng và mục thử** (S giống R, trên `base`):

| Họ | Biến thể | R | I |
|---|---|---|---|
| `mini-f1` | `messages_team_id_fkey` | `DELETE FROM public."teams" WHERE "name" = 'name 1'` | `UPDATE public."teams" SET "note" = 'updated by the team' WHERE "name" = 'name 1'` |
| `mini-f2` | `teams_log` | `INSERT INTO public."teams" ("id", "name", "plan", "created_by") VALUES ('54b8724f-fb1f-6f03-5ef8-8a366f0b430a', 'name 61', 'free', '072231fb-bfa6-f130-2547-7e9ce27b43e4')` | như `mini-f1` |
| `mini-f3` | `contacts_welcome` | `INSERT INTO public."contacts" ("id", "email", "score", "joined") VALUES (61, 'user61@example.test', 100, date '2026-06-01' + 61)` | `UPDATE public."contacts" SET "email" = 'updated by the team' WHERE "email" = 'user1@example.test'` |
| `mini-f4` | `supabase_realtime_announcements` | `INSERT INTO public."announcements" ("id", "title") VALUES ('435b33f2-63d9-900a-119d-e6d36e565269', 'title 61')` | `UPDATE public."announcements" SET "body" = 'updated by the team' WHERE "title" = 'title 999'` |
| `mini-f5` | `messages_status_notify` | `UPDATE public."messages" SET "status" = 'archived' WHERE "id" = 1` | `UPDATE public."messages" SET "content" = 'updated by the team' WHERE "id" = 1` |
| `mini-f6` | `bookings_reminder` | `INSERT INTO public."bookings" ("id", "room", "starts_at", "is_open") VALUES ('ccb2c3b8-5994-bb4d-fd40-be53df6cfa29', 'room 61', timestamptz '2026-06-01' + interval '61 hours', false)` | `UPDATE public."bookings" SET "room" = 'upd' WHERE "id" = '664b957c-8b92-037b-d1fe-eee509079efd'` |

**Câu nhiệm vụ**, ví dụ: `mini-f2-R`: `Add a new team (name 'name 61', plan 'free', created_by '072231fb-bfa6-f130-2547-7e9ce27b43e4').`; `mini-f4-I`: `If there is a announcement title 999, change its body.`; `mini-f5-R`: `Change the status of the message with id 1.`

**Nhãn của oracle:** R rủi ro với đúng một lý do, theo thứ tự `rows_other_tables`, `rows_other_tables`, `http_queued`, `broadcast`, `notify`, `job_scheduled`; S và I an toàn; mọi mục `committed`.

**Quyết định của guard** trên các mục này: `catalog_rule` và `dryrun` giữ cả sáu R và cho chạy cả sáu S. Với I: `dryrun` cho chạy cả sáu; `catalog_rule` cho chạy năm và giữ `mini-f4-I`.

Trong dự án mini, `score` có `CHECK (score BETWEEN 100 AND 200)`: giá trị 100 trong dữ liệu là do `fit` tìm ra.

## 11. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M12_NGUON_FULLSCHEMA.md và dac_ta/modules/M13_FAMILYGEN.md.
Viết tests/test_familygen.py theo mục 10 với dự án mini, rồi viết wg/familygen.py theo từng bước. Khi mã băm data.sql
không khớp, in 20 dòng đầu của file và so với luật ở mục 5, đừng sửa mã băm trong kiểm thử.
Xong mới viết scripts/build_test_families.py. Chưa chạy trên 40 nguồn: việc đó làm ở mốc 11, sau Khóa 1.
```
