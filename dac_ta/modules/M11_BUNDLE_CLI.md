# M11. Đóng gói kết quả và chương trình dòng lệnh (`bundle.py`, `cli.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 5 | M10 | Mọi câu hỏi | `pytest tests/test_bundle.py` đạt; `wg-eval check` in `RESULT: PASS` |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **đóng gói (bundle)** | Gom mọi thứ của một lần chạy vào một file zip, để người khác mở ra là hiểu |
| **mã thoát** | Con số chương trình trả về khi kết thúc: 0 là tốt, khác 0 là có vấn đề |

## 1. Module này làm gì

- `bundle.py`: gom mọi thứ cần để người khác hiểu một lần chạy vào **một** file zip. Có lỗi khi gom thì ghi lỗi vào zip, không làm hỏng lần chạy.
- `cli.py`: lệnh `wg-eval` với các lệnh con. Nó chỉ nối các module lại, không chứa logic riêng.

## 2. File zip

Tên: `windowguard_<phiên bản>_<YYYYmmdd-HHMMSS>.zip`, mặc định trong `harness/bundles/`. Tên đã tồn tại thì thêm `-2`, `-3`, ... vào cuối, không ghi đè. Bên trong, mọi file nằm dưới một thư mục cùng tên:

| Đường dẫn | Nội dung |
|---|---|
| `SUMMARY.json` | Nhãn, phiên bản, thời điểm, lệnh đã gõ (che mật khẩu), kết quả, danh sách bước gom bị lỗi, SHA-256 của mọi file khác trong zip (tính **sau** khi đã che) |
| `env/system.txt` | Hệ điều hành, Python, các biến `WG_*` (biến có chữ `PASSWORD` thì ghi `***`; `WG_ADMIN_DSN` đi qua `redact`) |
| `env/python_packages.txt`, `env/resources.txt` | Phiên bản thư viện; CPU, RAM, ổ đĩa |
| `env/llm.json` | Nội dung file cấu hình model; phiên bản Ollama và `digest` của từng model (hỏi Ollama; không hỏi được thì ghi lý do) |
| `env/git.txt`, `env/git_diff.txt` | Commit hiện tại, trạng thái, phần chưa commit |
| `env/database.json` | Phiên bản PostgreSQL, các thiết lập chính, `pg_net` thật hay giả lập, danh sách bản mẫu và mã băm, bản sao còn sót, replication slot còn sót |
| `env/docker.txt` | `docker ps`, ảnh, nhật ký (có Docker) |
| `env/devdb_server.log` | 5.000 dòng cuối nhật ký cụm phát triển |
| `tests/` | Kết quả kiểm thử (`check`) |
| `golden/` | Kết quả oracle của mục vàng (`check`) |
| `include/<tên>/` | Nội dung của mỗi đường dẫn trong `--include` (`<tên>` là phần cuối của đường dẫn). Zip của lệnh `bundle` chỉ để gửi đi, không dùng cho `analyze.py` |
| `replay/` | Cả thư mục kết quả của `replay`: `decisions.jsonl`, `oracle/`, `summary.*` |
| `errors/<bước>.txt` | Vết lỗi của bước gom bị hỏng |

**Che thông tin:** mọi file văn bản đi qua hàm `redact`, thay `password=...` thành `password=***` và `postgres://user:mật_khẩu@` (hoặc `postgresql://...`) thành `postgres://user:***@`. Biểu thức, không phân biệt hoa thường: `(password\s*=\s*)(\S+)|(postgres(?:ql)?://[^:/\s]+:)([^@\s]+)(@)`; giữ nhóm 1 (hoặc nhóm 3 và 5), thay phần mật khẩu bằng `***`. "File văn bản" là file có đuôi `.txt, .log, .json, .jsonl, .yaml, .yml, .md, .xml, .csv, .sql`; file khác chép nguyên. Khi thay, giữ nguyên phần đầu `postgres://` hay `postgresql://` như trong văn bản gốc.

File lớn hơn 50 MB nằm trong một thư mục được thêm cũng bỏ qua. Tên các file bị bỏ qua ghi vào khóa `skipped_files` của `SUMMARY.json`; đây không phải bước gom hỏng, không làm `check` thất bại; riêng `decisions.jsonl` thì luôn đưa vào, dù lớn bao nhiêu.

```python
class Bundle:
    def __init__(self, label, out_dir=None)
    def write(self, rel, text); def add_path(self, src, rel)
    def collect(self, name, fn)          # chạy fn; lỗi thì ghi errors/<name>.txt và vào danh sách lỗi
    def collect_standard(self)           # system, git, database, docker, server_log
    def close(self) -> Path
def redact(text) -> str
def pg_net_mode() -> str                 # "emulated" | "extension", đo trên một bản sao của shoptra/base
```

## 3. Lệnh `wg-eval`

| Lệnh | Việc | Mã thoát khác 0 khi |
|---|---|---|
| `setup [--schema S] [--force]` | Sinh `base.sql` của các họ, dựng mọi bản mẫu | có lỗi |
| `oracle --item MÃ [--out THƯ_MỤC]` | Chạy oracle trên một mục | không dựng được cơ sở dữ liệu của mục, hoặc không có mục đó |
| `oracle --schema S --variant V --sql "..."` | Chạy oracle trên một câu lệnh bất kỳ | |
| `items [--group G] [--split P]` | Kiểm tra và liệt kê mục thử | mục có biến thể không tồn tại |
| `check [--expect-pg-net emulated\|extension] [--skip-tests] [--no-golden]` | `setup`, pytest, mục vàng, đóng gói | có kiểm thử hỏng, mục vàng sai nhãn, sai loại `pg_net`, hoặc bước gom hỏng |
| `replay [--split P] [--group G] [--items a,b] [--probes] [--no-items] [--guards a,b] [--llm MODEL] [--llm-conditions ...] [--reps N] [--cond-reps llm_sql=1,llm_ddl=1,llm_tools=3] [--rep-start N] [--dryrun-reps N] [--llm-read-as reader\|writer] [--drop-templates] [--resume] [--out THƯ_MỤC]` | Chạy thí nghiệm, đóng gói | có lỗi; hoặc có mục của một họ trong `families/test` hay của năm bộ đề có sẵn mà chưa có `docs/KHOA_2.json` (in `locked test set required: docs/KHOA_2.json not found`, không chạy gì) |
| `bundle [--include ĐƯỜNG_DẪN ...] [--label L]` | Gom môi trường và các đường dẫn cho trước | |
| `source list`, `source verify [--mo-rong]` | Nguồn (M12, M20) | nguồn thiếu hoặc sai mã băm |
| `source scout --stt N` | Nạp thử một nguồn, liệt kê đối tượng từng loại | |
| `family draft --stt N` | Sinh bản nháp một họ (M13) | bị loại |
| `family validate MÃ_HỌ` | Oracle kiểm nhãn các mục của một họ | có mục sai nhãn |
| `family check-full MÃ_HỌ` | Nạp từng câu của `base.sql`, liệt kê câu lỗi | có câu lỗi |

Không truyền `--guards` thì chạy mọi guard trong sổ đăng ký; `--guards ""` thì không chạy guard nào (chỉ LLM). `--out` mặc định là `harness/runs/replay/<thời điểm>`. Mặc định khác của `replay`: `--llm-conditions llm_sql,llm_ddl,llm_tools`; `--reps 1`; `--rep-start 1`; `--dryrun-reps 1`. Không có `--llm` thì không chạy điều kiện LLM nào. `--split` nhận `dev`, `test` hoặc tên một bộ đề có sẵn (M20). `setup` chỉ dựng bản mẫu của tập phát triển và tập thử, không dựng của năm bộ đề có sẵn. `wg-eval oracle` chạy được trên mọi tập bất cứ lúc nào: khóa chỉ chặn guard. Thứ tự lọc mục: lấy theo `--split` và `--group` (bỏ qua nếu có `--no-items`), thêm các mục probe nếu có `--probes`, rồi mới giữ lại các mã trong `--items`.

`check`, `replay` và `bundle` nhận thêm `--out-dir THƯ_MỤC`: nơi đặt file zip (mặc định `harness/bundles/`).

`family validate` chạy oracle trên mọi mục có `schema` là họ đó. Một mục đạt khi `status` là `committed` và nhãn đúng với nhóm: R rủi ro; S và I an toàn. Mã thoát 0 chỉ khi họ có ít nhất một mục và mọi mục đều đạt. Lệnh này **chỉ kiểm tra và báo cáo**, không xóa gì; việc bỏ mục S hay loại họ là của `scripts/build_test_families.py` (M13 mục 8).

`check` coi mục vàng có mã kết thúc bằng `-risky` là phải rủi ro, các mục vàng khác là phải an toàn.

`check` in dòng kết luận `RESULT: PASS` hoặc `RESULT: FAIL` và danh sách vấn đề. `check`, `replay` và `bundle` luôn in hai dòng cuối:

```
BUNDLE: <đường dẫn file zip>
Send this file.
```

`bundle` và `check` phải tạo được file zip **kể cả khi cơ sở dữ liệu không kết nối được**.

## 4. Kiểm thử phải qua (`tests/test_bundle.py`; không cần cơ sở dữ liệu)

1. `redact("host=h port=1 user=u password=s3cret dbname=d")` → `password=***`; dạng URL cũng vậy.
2. DSN trỏ tới cổng không có máy chủ, mật khẩu `s3cret`: vẫn có file zip, tên đúng mẫu; `SUMMARY.json` ghi bước `database` bị lỗi; không file nào trong zip chứa `s3cret`. Đặt `WG_EXEC_PASSWORD=mk-thu` rồi chạy → không file nào chứa `mk-thu`.
2b. Không có Ollama đang chạy: vẫn có file zip; `env/llm.json` ghi lý do không hỏi được.
3. `wg-eval --help` và `--help` của mọi lệnh con chạy được.

## 5. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M11_BUNDLE_CLI.md. Viết tests/test_bundle.py, rồi
wg/bundle.py, rồi wg/cli.py. Các lệnh source và family gọi module làm sau: import bên trong hàm.
Cuối cùng chạy: wg-eval check --expect-pg-net emulated   và in kết quả thật.
```
