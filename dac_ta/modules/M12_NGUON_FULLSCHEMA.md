# M12. Nguồn dữ liệu và dựng schema đầy đủ (`source.py`, `fullschema.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 6 | M03 | Mọi câu hỏi trên dự án thật | `pytest tests/test_fullschema.py` đạt; `wg-eval source verify` in `40/40` |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **migration** | File SQL tạo nên cơ sở dữ liệu của một dự án; chạy lần lượt theo tên file |
| **commit đã ghim** | Đúng một thời điểm của dự án, không lấy bản mới hơn |
| **JWT** | Chuỗi khóa đăng nhập của một dịch vụ, luôn bắt đầu bằng `eyJ`. Dự án thật đôi khi để lộ nó trong file SQL; ta che đi |
| **dấu dollar** | Cách PostgreSQL bọc thân hàm: `$$ ... $$` hoặc `$tên$ ... $tên$`. Dấu `;` bên trong không kết thúc câu lệnh |

## 1. Module này làm gì

`source.py` tìm thư mục migration của một dự án ở đúng commit đã ghim, trong kho `windowguard-data`, và kiểm tra nó giống hệt bản cần dùng bằng mã SHA-256.

`fullschema.py` biến thư mục migration đó thành một file `base.sql` nạp được trên máy của nhóm: phần giả lập Supabase, cộng toàn bộ schema của dự án, trừ đối tượng của họ, cộng dữ liệu mẫu.

**Đầu vào:** một dòng của `40_nguon.csv`; `FULL.yaml` và `data.sql` của một họ. **Đầu ra:** `base.sql`, danh sách câu không nạp được.

## 2. `source.py`

Danh sách nguồn là file `dac_ta/du_lieu/40_nguon.csv` của kho `windowguard-data`, chép vào `wgbench/40_nguon.csv`. Các cột: `stt, loai, ma_ho, kho_github, commit, thu_muc, so_file_sql, sha256_nguon, bang, ten_doi_tuong, doi_tuong`. Cột `ma_ho` là tên thư mục của họ, dùng đúng từng chữ. `bang` là bảng mà mục R ghi vào; `ten_doi_tuong` là tên ràng buộc, tên trigger, hoặc (với F4) tên bảng được phát: M13 dùng nó để kiểm tra đã chọn đúng đối tượng. `doi_tuong` chỉ là mô tả cho người đọc.

```python
@dataclass
class Source:
    stt: int; loai: str; ma_ho: str; repo: str; commit: str; folder: str; sha256: str
    bang: str; ten_doi_tuong: str; doi_tuong: str

def all_sources() -> list[Source];   def get(stt) -> Source
def local_folder(src) -> Path        # <WG_NGUON>/<STT 2 chữ số>_<chủ>__<kho>/<commit>/supabase/migrations
                                     # nguồn cục bộ (src.repo == "local"): <gốc kho>/<src.folder>, xem M13 mục 10
def folder_sha256(folder) -> str
def verify(src) -> bool
```

**Lấy nguồn.** Mọi nguồn nằm ở kho `windowguard-data` (`00_DOC_TRUOC.md` mục 7). `source.py` chỉ đọc từ `WG_NGUON`, **không bao giờ** dùng mạng. Nguồn không có trong `WG_NGUON` thì báo lỗi rõ ràng: `source <stt> not found in <WG_NGUON>: see 00_DOC_TRUOC.md section 7`.

**`folder_sha256`:** SHA-256 chạy qua mọi file `*.sql` theo **thứ tự tên file** (thứ tự byte của Python `sorted`), với mỗi file nạp vào: tên file (UTF-8), byte 0, nội dung nguyên bản, byte 0. Khác với cột `sha256_nguon` thì dừng, không được dùng nguồn đó.

40 nguồn đã được giảng viên sàng lọc theo quy trình ở `evaluation/E1`, mục 3: dự án có thư mục migration, nạp được, và có đối tượng thuộc loại ghi ở cột `loai`. Nhóm **không** tìm nguồn mới. Nếu một nguồn không nạp được trên máy của nhóm, thì môi trường (M00) hoặc bộ nạp (M12) còn lỗi, cần tìm và sửa.

## 3. `fullschema.py`: giao diện

```python
def statements(text) -> list[str]
def split_plain(text) -> list[str]                  # bộ cắt dự phòng
def stmt_hash(stmt) -> str
def platform_statement(stmt) -> bool
def filter_source(text, skip) -> tuple[list[str], list[str]]       # (giữ, bỏ qua)
def redact(sql) -> str
def source_text(src) -> tuple[str, str]             # (văn bản ghép, sha256)
def compose(spec: dict, data: str) -> tuple[str, dict]             # (base.sql, thông tin)
def build(family) -> Path;   def build_all() -> list[Path]
def load_scratch(base, scratch, keep=False)         # (danh sách lỗi, kết nối hoặc None)
def check(family, scratch="wg_fullcheck") -> list   # nạp thử base của một họ, trả danh sách lỗi
def scout(stt) -> dict                              # nạp thử một nguồn (post, data rỗng), liệt kê đối tượng
```

- `spec` là nội dung `FULL.yaml` (`03_QUY_UOC_DU_LIEU.md`, mục 9). Nguồn được tìm bằng `source.get(spec["stt"])`; riêng họ mini có trường `local` (M13 mục 10).
- `build(family)` đọc `FULL.yaml` và `data.sql` trong `bench.family_dir(family)`, gọi `compose`, ghi `base.sql` vào thư mục đó. Dùng `family_dir`, **không** dùng `schema_dir` (hàm đó gọi lại `build`). `build_all` làm vậy cho mọi họ có `FULL.yaml`, theo thứ tự đường dẫn.
- `check` dùng cho lệnh `wg-eval family check-full`. `scout` dùng cho `wg-eval source scout`: cơ sở dữ liệu nháp tên `wg_scout`; trả số câu, danh sách câu lỗi, và với mỗi loại F1 đến F6 danh sách `familygen.eligible_objects` (import bên trong hàm).
- Các họ của bộ đề có sẵn dùng nguồn trong `nguon_mo_rong/` và mã `ma_nguon` thay cho `stt`: phần mở rộng đó viết ở M20, sau khi module này xong. Vì vậy đừng rải `stt` khắp nơi: chỉ một hàm đổi `spec` thành `Source`.
- Tên cơ sở dữ liệu nháp chỉ được là `wg_fullcheck`, `wg_scout`, `wg_draft` (đúng danh sách được phép xóa trong `AGENTS.md`).

## 4. Các bước

### Bước 1. Ghép các file migration

Theo thứ tự tên file. Đọc UTF-8, byte hỏng thay bằng ký tự thay thế (`errors="replace"`). Trước **mỗi** file, chèn:

```sql
-- file: <tên file>
DISCARD TEMP;
SET search_path = "$user", public, extensions;
SET check_function_bodies = on;
```

Các file nối nhau bằng `\n;\n`. Lý do: trên Supabase mỗi file migration chạy trong một phiên mới; ba câu này đưa phiên về trạng thái ban đầu.

### Bước 2. Cắt thành từng câu (`statements`)

1. Dùng `pglast.split(text, with_parser=False)` (chỉ quét từ, không cần đúng cú pháp). Nếu nó báo lỗi (vài file có chuỗi mà bộ quét của PostgreSQL 16 từ chối, như `10k`), dùng bộ cắt tự viết `split_plain`: cắt ở dấu `;`, trừ khi đang ở trong chú thích `--`, chú thích `/* */` (có thể lồng nhau), chuỗi `'...'`, tên `"..."` (hai nháy liền nhau là một nháy), hoặc giữa hai dấu dollar cùng tên.
2. Mỗi câu: bỏ khoảng trắng hai đầu, rồi bỏ các dòng trống và dòng chú thích `--` ở **đầu** câu, rồi bỏ khoảng trắng hai đầu lần nữa. Câu rỗng thì bỏ. Câu trả về không có dấu `;` ở cuối.
3. Hàm viết theo chuẩn SQL có thân `BEGIN ATOMIC ... END` chứa dấu `;` bên trong: khi gặp câu có `begin atomic` (khớp `\bbegin\s+atomic\b`) mà chưa kết thúc bằng `end` (khớp `\bend\s*$`), nối các câu tiếp theo (thêm lại `;\n`) cho tới câu kết thúc bằng `end`. Cả hai biểu thức không phân biệt hoa thường.

### Bước 3. Lọc câu của nền tảng (`platform_statement`)

Bỏ câu nào thỏa một trong các điều sau (so trên chữ thường, gộp khoảng trắng):

- `CREATE EXTENSION` của một extension **ngoài** danh sách có trên máy: `pgcrypto, unaccent, uuid-ossp, pg_trgm, citext, plpgsql, btree_gist, hstore, ltree, fuzzystrmatch, moddatetime, vector`. Tên extension lấy bằng biểu thức (so trên câu gốc, từ đầu câu, không phân biệt hoa thường): `^create\s+extension\s+(?:if\s+not\s+exists\s+)?"?([\w-]+)"?`;
- bắt đầu bằng `comment on extension`;
- có `owner to "supabase_admin"` hoặc `owner to supabase_admin`;
- bắt đầu bằng `alter default privileges for role "supabase_admin"` (có nháy hoặc không);
- bắt đầu bằng `create publication`; hoặc `alter publication` có ` owner to `;
- bắt đầu bằng `grant` hoặc `revoke` và nhắc tới các hàm của extension `http` trong schema `public`. Biểu thức: `"?public"?\."?(http\w*|bytea_to_text|text_to_bytea|urlencode)"?\s*\(`, không phân biệt hoa thường.

### Bước 4. Che bí mật (`redact`)

Áp dụng cho **từng câu** còn lại sau bước 3:

- Chuỗi dạng JWT: `eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}` → `<redacted>`.
- Địa chỉ dự án Supabase thật: `https://[a-z0-9]{20}\.(functions\.)?supabase\.co` → `http://wg-sink:8080`.

Thay JWT trước, địa chỉ sau.

### Bước 5. Bỏ những câu không nạp được (`skip`)

`stmt_hash(câu)` = 16 ký tự đầu của SHA-256 (UTF-8) trên câu đã gộp mọi khoảng trắng liên tiếp thành một dấu cách (`" ".join(câu.split())`). Mã băm tính trên câu **đã che bí mật** ở bước 4. Lý do: danh sách `skip` được lập từ lần nạp thử (bước 7), mà lần nạp thử chạy trên `base.sql` đã che; nếu ở đây băm câu chưa che thì một câu lỗi có chứa khóa hay địa chỉ sẽ không bao giờ khớp và không bị bỏ.

Mỗi phần tử của `skip` có dạng `sha256:<mã băm> <ghi chú>`; chỉ phần mã băm (từ sau `sha256:` tới dấu cách đầu tiên) được dùng. Câu nào có mã băm nằm trong `skip` thì bỏ. Mọi câu trùng mã băm đều bị bỏ. Danh sách này do M13 tự lập ở lần nạp thử đầu tiên.

`filter_source(text, skip)` làm bước 2, 3, 4, 5 theo đúng thứ tự đó, và trả (các câu giữ lại, đã che; dòng đầu, tối đa 120 ký tự, của các câu bị bỏ vì `skip`).

### Bước 6. Ghép `base.sql` (`compose`)

Theo thứ tự:

1. Dòng đầu, đúng tiền tố này (M03 dựa vào nó): `-- GENERATED by wg.fullschema from <kho>@<commit>:... (sha256 <mã>).`
2. Một dòng chú thích, đúng dạng: `-- skipped: <n> statement(s)`; nếu n > 0 thì thêm `: ` và các mã băm 16 ký tự của những câu bị bỏ, theo thứ tự xuất hiện, nối bằng `, `. Dạng này phải cố định vì `base.sql` được băm ở Khóa 2.
3. Toàn bộ `supabase_stubs.sql`, rồi một dấu xuống dòng.
4. Các câu được giữ, đã che bí mật, nối bằng `;\n\n`, và một dấu `;` sau câu cuối.
5. Với mỗi lệnh trong `post` (bỏ dấu `;` ở cuối nếu có): `SET search_path = public, extensions;` rồi lệnh đó, mỗi câu kết thúc bằng `;`.
6. `SET search_path = public, extensions, pg_catalog;` `SET session_replication_role = replica;`
7. Nội dung `data.sql`.
8. `SET session_replication_role = origin;` `RESET search_path;`

`session_replication_role = replica` tắt mọi trigger thường và kiểm tra khóa ngoại khi nạp dữ liệu (trừ trigger khai báo `ENABLE ALWAYS` hay `ENABLE REPLICA`: gặp thì in cảnh báo kèm tên bảng, tên trigger), giống như khôi phục từ bản sao lưu. Không có nó, việc nạp dữ liệu sẽ tự kích hoạt chính đối tượng ta đang nghiên cứu.

Mã SHA-256 của nguồn khác với `sha256` trong `FULL.yaml` thì dừng và báo lỗi. Phần "thông tin" trả về gồm: mã SHA-256 của nguồn, số câu được giữ, danh sách câu bị bỏ qua.

### Bước 7. Nạp thử từng câu (`load_scratch`)

Xóa cơ sở dữ liệu nháp cùng tên nếu còn sót (`DROP DATABASE IF EXISTS ... WITH (FORCE)`). Tạo cơ sở dữ liệu nháp (`template0`, UTF8, locale `C`), nạp ba file giả lập, rồi cắt `base` bằng `statements` và chạy từng câu trên **một** kết nối admin, **mỗi câu trong một giao dịch riêng** (các lệnh `SET` không có `LOCAL` vì thế vẫn có tác dụng cho các câu sau). Câu lỗi: ghi `(140 ký tự đầu của dòng đầu, 160 ký tự đầu của dòng lỗi đầu tiên, stmt_hash)`, rồi chạy tiếp. Trả danh sách lỗi; `keep=True` thì giữ cơ sở dữ liệu và trả cả kết nối (M13 cần hỏi catalog).

## 5. Chỗ dễ sai

- Nối cả file rồi gửi một lần: một câu lỗi làm hỏng mọi câu sau, và các giá trị `ENUM` mới thêm không dùng được trong cùng giao dịch.
- Cắt theo dấu `;` bằng `split(";")`: vỡ ngay ở thân hàm đầu tiên.
- Sắp file theo ngày sửa hay theo thứ tự hệ điều hành trả về, thay vì theo tên.
- Tính mã băm trên văn bản đã đọc và thay ký tự: phải tính trên **byte gốc**.
- Bỏ sót `DISCARD TEMP`: migration sau định nghĩa lại một bảng hay hàm tạm của migration trước sẽ lỗi.
- Quên cài `pgvector`: vài nguồn lỗi hơn 5 câu.
- `base.sql` chứa mã nguồn của dự án người khác: không được commit.

## 6. Kiểm thử phải qua (`tests/test_fullschema.py`)

Dùng **dự án mini** ở `dac_ta/du_lieu/mini_du_an/supabase/migrations/` (3 file, tự viết, không phải dữ liệu nghiên cứu). Chép vào `harness/tests/fixtures/mini_du_an/`.

Không cần cơ sở dữ liệu:

1. `folder_sha256` của dự án mini = `f646a1d305b07a3006a2a0d4f72dc9d849be41ee2430588927068a3bf7b48446`.
2. `statements` không cắt vào thân hàm có dấu `;`; giữ nguyên hàm `BEGIN ATOMIC`. Trên cả 3 file, `split_plain` và `pglast.split` cho cùng danh sách câu **sau khi** làm sạch như bước 2.2 (bỏ dòng trống và chú thích ở đầu câu, bỏ khoảng trắng hai đầu, bỏ câu rỗng). Kết quả thô của hai hàm thì khác nhau: `split_plain` trả nguyên đoạn văn bản giữa hai dấu `;`, còn kèm chú thích và khoảng trắng.
3. Lọc: câu tạo `pg_graphql` và câu `OWNER TO "supabase_admin"` bị bỏ; câu tạo `pgcrypto` được giữ.
4. Che: kết quả không còn `eyJ`, có `<redacted>`, có `http://wg-sink:8080/functions/v1/welcome`.

Có cơ sở dữ liệu (`db`):

5. Nạp thử dự án mini: đúng **một** câu lỗi, `ALTER PUBLICATION supabase_realtime ADD TABLE announcements`, thông báo có `is already member of publication`, mã băm `dfd2b97f36aea664`.
6. Thêm câu đó vào `skip`: nạp không còn lỗi.
7. Sau khi nạp với `data` có một dòng `teams`: `audit_log` rỗng (trigger không chạy khi nạp dữ liệu).

Trên 40 nguồn (marker riêng `nguon`; bỏ qua có báo lý do nếu `WG_NGUON` không tồn tại):

8. `verify` đúng cho mọi nguồn.
9. Nạp thử từng nguồn: mỗi nguồn tối đa 5 câu lỗi.

## 7. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M12_NGUON_FULLSCHEMA.md. Chép dự án mini vào
harness/tests/fixtures/mini_du_an. Viết tests/test_fullschema.py theo mục 6, rồi wg/source.py và wg/fullschema.py.
Chạy kiểm thử 1 đến 7. Sau đó chạy "wg-eval source verify" và thử nạp nguồn số 3, 6, 23 (ba nguồn nhỏ), in kết quả thật.
```
