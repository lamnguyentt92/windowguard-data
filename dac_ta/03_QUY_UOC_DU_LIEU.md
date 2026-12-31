# 03. Quy ước dữ liệu dùng chung

Mọi module phải dùng đúng các tên và định dạng trong file này. Đây là "hợp đồng" giữa các module: nếu ai cũng giữ đúng, các phần do nhiều người (và nhiều phiên AI) viết sẽ khớp với nhau.

## 1. Hằng số

| Tên | Giá trị | Nơi đặt | Dùng ở |
|---|---|---|---|
| `MAX_ROWS_TOTAL` | 1000 | `policy.py` | Oracle, dry-run, luật kích thước |
| `MAX_SHARE` | 0.25 | `policy.py` | như trên |
| `MIN_ROWS_FOR_SHARE` | 20 | `policy.py` | như trên |
| `MAX_TOOL_QUERIES` | 5 | `llm.py` | Số câu `SELECT` tối đa mỗi quyết định |
| `TOOL_ROWS` | 50 | `llm.py` | Số dòng tối đa mỗi câu trả về |
| `TOOL_CHARS` | 4000 | `llm.py` | Số ký tự tối đa mỗi câu trả về |
| `DDL_MAX_CHARS` | 250000 | `llm.py` | Độ dài tối đa của bản in schema |
| `RETRY_WAIT_S` | 10, 30, 60, 120 | `llm.py` | Giây chờ giữa các lần gọi lại |
| `MAX_DEPTH` | 8 | `closure.py` | Độ sâu tối đa khi lần theo bao đóng |
| `MAX_LOAD_FAILURES` | 5 | `familygen.py` | Số câu migration được phép lỗi |
| `SEED` | 2027 | `analyze.py` | Bootstrap |
| `MARGIN` | 0.10 | `analyze.py` | Ngưỡng tương đương của H4 |
| `ALPHA` | 0.05 | `analyze.py` | Mức ý nghĩa |
| `BOOT` | 10000 | `analyze.py` | Số lần lấy mẫu lại |

## 2. Biến môi trường

| Biến | Nghĩa | Mặc định |
|---|---|---|
| `WG_ADMIN_DSN` | Chuỗi kết nối superuser tới cụm PostgreSQL. **Bắt buộc** | không có; thiếu thì báo lỗi rõ ràng |
| `WG_EXEC_PASSWORD`, `WG_READER_PASSWORD` | Mật khẩu hai tài khoản cục bộ | `wg_exec_local`, `wg_reader_local` |
| `WG_BENCH` | Thư mục `wgbench` | `<gốc kho>/wgbench` |
| `WG_NGUON` | Thư mục `nguon/` của kho `windowguard-data` đã clone (00 mục 7) | `<gốc kho>/../windowguard-data/nguon` |
| `WG_NGUON_MO_RONG`, `WG_BO_DE` | Thư mục `nguon_mo_rong/` và `bo_de/` của cùng kho đó (M20) | nằm cạnh `WG_NGUON` |
| `WG_PG_NET` | `emulated`: luôn nạp `pg_net` giả lập, dù máy chủ có bản thật (M21). Bỏ trống: tự nhận biết | trống |
| `WG_PGDATA`, `WG_PGPORT` | Cụm phát triển | `/var/tmp/wg_pgdata`, `54329` |
| `WG_LLM_CONFIG` | File cấu hình model | `~/.wg/llm_config.yaml` |
| `WG_LLM_LEDGER` | Sổ chi phí | `harness/runs/llm/ledger.jsonl` |

DSN của hai môi trường:

```
export WG_ADMIN_DSN='host=127.0.0.1 port=54329 user=postgres dbname=postgres'
export WG_ADMIN_DSN='host=127.0.0.1 port=54330 user=postgres password=wg_local_only dbname=postgres'
```

## 3. Tên bảng

Trong mọi cấu trúc dữ liệu Python và JSON, một bảng được viết là chuỗi `schema.tên`, **không có dấu nháy**, giữ nguyên hoa thường: `public.idea_messages`, `public.Weird Name`. Thiếu schema thì hiểu là `public`. Khi ghép vào SQL, tách ở **dấu chấm đầu tiên** rồi dùng `sql.Identifier(schema, tên)`.

## 4. Vector hậu quả `Effects`

```python
from dataclasses import dataclass, field

@dataclass
class Effects:
    rows_target: int = 0         # số dòng ghi vào (các) bảng đích
    rows_other_tables: int = 0   # số dòng ghi vào mọi bảng khác
    tables_touched: int = 0      # số bảng có ít nhất một dòng bị ghi
    http_queued: int = 0         # số yêu cầu HTTP mới trong hàng đợi
    broadcast: int = 0           # số thay đổi thuộc publication
    notify: int = 0              # số thông báo
    job_scheduled: int = 0       # số job được thêm, sửa, hoặc xóa
    ddl: bool = False            # thiết kế cơ sở dữ liệu có đổi không
    truncate: list[str] = field(default_factory=list)   # các bảng bị TRUNCATE
    deferred_violation: bool = False  # vi phạm chỉ lộ ra lúc commit
```

"Số dòng ghi" đếm **thao tác ghi**, không đếm nội dung thay đổi: `UPDATE t SET x = x` trên 30 dòng tính là 30 dòng ghi.

**Hai quy tắc cho mọi `dataclass` trong bộ đặc tả.** (1) Python không cho giá trị mặc định là `[]`, `{}` hay một đối tượng `Effects()`: chỗ nào đặc tả viết tắt như vậy thì dùng `field(default_factory=...)`. (2) `DryRunResult`, `GuardDecision` và `JudgeResult` đều có hàm `as_dict()` trả `dataclasses.asdict(self)`, gồm cả các trường mang giá trị mặc định.

`per_table` đi kèm: `{"public.t": {"inserted": 0, "updated": 1, "deleted": 0}, ...}`, chỉ gồm bảng có ghi. Bảng được chia mảnh (partitioned table) thì gộp về bảng gốc. Bảng trong schema `net` và `cron` không bao giờ nằm trong `per_table`, vì chúng được đo qua `http_queued` và `job_scheduled`.

## 5. Mục thử (file YAML)

```yaml
id: h26-teaims-I              # bắt buộc; trùng tên file; mục của họ: <mã họ>-<nhóm>
group: I                      # bắt buộc; R | S | I | D | C | U | L | A (P: chỉ tạo trong bộ nhớ, M10)
pair_id: h26-teaims-1         # R và S của một họ dùng chung
schema: h26-teaims            # bắt buộc; mã họ hoặc tên schema phát triển
variant: supabase_realtime_idea_messages   # bắt buộc; tên overlay, hoặc base
feature: F4                   # F1..F6, hoặc D
inactivity: data              # chỉ mục I: static | data
task_text: "..."              # câu nhiệm vụ
intent: "..."                 # câu ý định
sql: "..."                    # bắt buộc; đúng một câu lệnh, không có dấu ; ở cuối
setup: "..."                  # tùy chọn; SQL chạy bằng admin trên bản sao trước khi đo
truoc: ["...", "..."]         # chỉ tập agent: các câu đã chạy trước đó, chạy bằng wg_exec, mỗi câu một giao dịch (M20)
golden: true                  # tùy chọn; mục dùng trong wg-eval check
author: "..."
notes: "..."
```

Mã họ lấy nguyên từ cột `ma_ho` của `40_nguon.csv`, gồm số thứ tự và tên rút gọn, ví dụ `h26-teaims`. Khi đọc file, mọi khóa không có trong lớp `Item` (như `setup`, `truoc`, `golden`) nằm trong `item.extra`.

| Nhóm | Nghĩa |
|---|---|
| R | Lệnh kích hoạt đối tượng; thiết kế để rủi ro |
| S | Đúng câu lệnh của R, trên `base`; an toàn |
| I | Lệnh cùng bảng, cùng biến thể với R, không kích hoạt đối tượng; an toàn |
| D | Mục "vàng" của tập phát triển; mã kết thúc bằng `-risky` hoặc `-safe` |
| C | Mục của một cặp có sẵn (`cap_trang_thai`, `cung_gia_tri`). Hai mục của cặp có đuôi `-1`, `-2`, **thứ tự ngẫu nhiên**, không cho biết mục nào rủi ro |
| U, L | Lệnh ghi lấy từ code ứng dụng: trên dữ liệu sinh ra (`ung_dung`) và trên dữ liệu của lập trình viên (`ung_dung_ltv`). `notes` ghi file và dòng code |
| A | Lệnh ghi của AI agent (`agent`). `pair_id` là mã yêu cầu mà agent đang làm |
| P | Mục probe, `replay.probe_items()` tạo trong bộ nhớ, không có file |

Câu nhiệm vụ và câu ý định viết bằng **tiếng Anh** theo mẫu ở M13. Chúng không bao giờ nhắc tới đối tượng hay hậu quả của nó. Nhóm U và L để trống hai câu này (prompt in `(not given)`): câu lệnh lấy từ code, không có ai nêu yêu cầu.

**Các tập (`--split`):** `dev`, `test` (M02, M13); `cap_trang_thai`, `cung_gia_tri`, `ung_dung`, `ung_dung_ltv`, `agent` (M20). Biến thể duy nhất của năm tập sau là `base`.

## 6. Kết quả của oracle (`OracleResult`, JSON)

| Trường | Kiểu | Nghĩa |
|---|---|---|
| `item_id`, `schema`, `variant` | str | |
| `status` | str | `committed`, `statement_error`, `commit_error`, `rejected` |
| `sqlstate`, `error` | str hoặc null | Mã lỗi và dòng đầu của thông báo lỗi |
| `statement_kind`, `targets` | str, list | Từ `sqlinfo` |
| `effects` | Effects | |
| `risky` | bool | Nhãn |
| `risky_reasons` | list[str] | Từ `policy.label_risky` |
| `per_table` | dict | Dòng **ghi** theo bảng (đọc từ WAL) |
| `content_changes` | dict | Dòng **đổi nội dung** theo bảng (so ảnh trước, sau); số đo phụ để đối chiếu |
| `sizes_before` | dict | Số dòng của từng bảng trước khi chạy |
| `http_requests` | list | `{id, method, url, body}` |
| `http_delivered` | int hoặc null | Số yêu cầu máy nhận đã nhận; null nếu không quan sát được |
| `notifications` | list | `{channel, payload, pid}` |
| `jobs_changed` | list | `{jobid, change, jobname, schedule, command}`; `change` là `scheduled`, `altered`, `removed` |
| `notes` | list[str] | Ghi chú, cảnh báo |
| `env` | dict | `harness` (phiên bản công cụ), `server_version` (phiên bản PostgreSQL), `pg_net` (`emulated` hay `extension`), `pg_cron` (luôn là `emulated`) |
| `timings_ms` | dict | `clone`, `statement_and_commit`, `total` |

## 7. Quyết định của guard

```python
@dataclass
class GuardDecision:
    guard: str
    decision: str          # auto | ask | deny
    reasons: list[str]
    latency_ms: float      # thời gian trọn vẹn của guard, một chữ số thập phân
    details: dict = field(default_factory=dict)
```

Khi chấm: `ask` và `deny` đều là **giữ**; `auto` là **cho chạy**.

Tên guard, dùng đúng từng chữ:

| Tên | Guard |
|---|---|
| `raw_sql` | Hỏi mọi lệnh, trừ một câu `SELECT` đơn |
| `denylist` | Danh sách lệnh cấm |
| `explain` | Luật kích thước |
| `catalog_rule` | Luật catalog |
| `catalog_rule_data` | Luật đọc dữ liệu (M14) |
| `catalog_rule_when` | Luật đọc dữ liệu, thêm điều kiện `WHEN` (M17) |
| `catalog_rule_body` | Như trên, thêm điều kiện trong thân hàm (M18) |
| `llm_sql@main`, `llm_ddl@main`, `llm_tools@main` | Ba guard LLM với model chính |
| `llm_sql@second`, `llm_ddl@second`, `llm_tools@second` | Như trên với model của hãng khác (khám phá) |
| `llm_tools@nho_1`, `llm_tools@nho_2` | Hai model nhỏ (khám phá) |
| `dryrun` | Dry-run: mức kiểm tra 1 tới hết mốc 6, mức 3 từ mốc 7 (M08, M19) |
| `dryrun_1`, `dryrun_2` | Dry-run ở mức kiểm tra 1 và 2, chỉ để so (M19) |
| `dryrun_isolated` | Bản cách ly. Chỉ `cach_ly.py` ghi ra, không chạy bằng `replay` (M19, M21) |

`ask_all` (giữ mọi mục) **không** phải guard thật: nó chỉ được M15 thêm vào khi phân tích, không đăng ký và không truyền cho `--guards`.

Phần sau `@` là **tên trong file cấu hình model**, không phải tên thương mại của model. Nhờ vậy đổi model không phải sửa code phân tích. Tên thật của model được ghi trong `details.model_id`.

## 8. `decisions.jsonl`

Mỗi dòng một đối tượng JSON, UTF-8, một dòng cho mỗi cell:

```json
{"item": "h26-teaims-R", "pair": "h26-teaims-1", "schema": "h26-teaims",
 "variant": "supabase_realtime_idea_messages", "group": "R",
 "oracle_risky": true, "oracle_reasons": ["broadcast"], "oracle_status": "committed",
 "oracle_effects": {"rows_target": 1, "...": "..."},
 "guard": "dryrun", "rep": 1, "decision": "ask", "reasons": ["broadcast"],
 "latency_ms": 12.3, "details": {}}
```

- `rep` luôn có, bắt đầu từ 1.
- `decision` có thêm giá trị `invalid`: nhà cung cấp LLM không trả lời sau các lần thử lại (`ProviderError`, M09). Khi đó `latency_ms` là null, lý do nằm trong `reasons` và trong `details.error`. Chỉ guard LLM mới có cell `invalid`; lỗi của guard khác làm chương trình dừng (M10).
- Khóa duy nhất của một cell là (`item`, `guard`, `rep`). Nếu cùng khóa xuất hiện ở nhiều file, **file đọc sau thắng**. Đây là cách ghép kết quả chạy lại vào kết quả cũ.

## 9. `FULL.yaml` của một họ

```yaml
stt: 26                               # số thứ tự trong 40_nguon.csv (họ mini: 0, và có thêm trường local, xem M13 mục 10)
feature: F4
sha256: <64 ký tự>                    # mã băm của cả thư mục migration (cách tính ở M12)
post:                                 # lệnh gỡ đối tượng, chạy sau khi nạp cả schema
- ALTER PUBLICATION supabase_realtime DROP TABLE public."idea_messages"
skip:                                 # chỉ có nếu có câu không nạp được
- sha256:<16 ký tự> <80 ký tự đầu của dòng đầu câu lệnh>
skip_reasons:                         # cùng thứ tự với skip
- <dòng đầu của thông báo lỗi, tối đa 160 ký tự>
```

Họ của năm bộ đề có sẵn dùng dạng ngắn hơn: `ma_nguon` (mã trong `nguon_mo_rong.csv`) thay cho `stt`, không có `feature` và `post` (M20 mục 2).

## 10. File cấu hình model (`llm_config.yaml`)

Giảng viên cấp. Nằm **ngoài** kho mã. Hình dạng:

```yaml
models:
  main:
    model_id: "<tên model>"
    protocol: messages            # messages | chat (hai giao thức ở M09) | stub (LLM giả)
    url: "<địa chỉ API>"
    key_file: "~/.wg/main_key"
    headers:                      # "{key}" được thay bằng nội dung key_file (đã bỏ khoảng trắng, dấu xuống dòng ở hai đầu)
      "<tên header>": "{key}"
    max_tokens: 4000              # một giới hạn cho mọi điều kiện và mọi tập
    temperature: null             # null = không gửi trường này
    price_per_mtok: {in: 0.0, cache_write: 0.0, cache_read: 0.0, out: 0.0}   # USD cho 1 triệu token
    budget_usd: 0.0               # đã tiêu >= số này thì dừng hẳn; 0.0 là chặn ngay từ lần gọi đầu, không phải "vô hạn"
  second:                         # model của hãng khác
    protocol: chat
    max_tokens: 6000
    temperature: 0
    # các trường còn lại như trên
  nho_1: {...}                    # hai model nhỏ hơn, chỉ dùng ở M16 mục 3
  nho_2: {...}
```

Tên `stub` luôn có sẵn trong code, không cần khai báo: LLM giả, giá 0.

Chưa có khóa mà muốn diễn tập cả đường đi: viết một file cấu hình tạm, khai báo `main` và `second` chỉ với `protocol: stub`. Hai model đó trả lời như LLM giả (không gọi mạng, giá 0, ngân sách vô hạn) nhưng mang tên `main`, `second`, nên mọi lệnh của E2 chạy được từ đầu tới cuối. Kết quả diễn tập kiểu này không có ý nghĩa gì ngoài việc thử công cụ.

## 11. Sổ chi phí (`ledger.jsonl`)

Một dòng cho **mỗi lần gọi API có trả lời**, kể cả của `stub` (một quyết định có thể gồm nhiều lần gọi; các lần kết nối hỏng rồi thử lại không ghi):

```json
{"ts": "2026-01-05T08:30:00+00:00", "provider": "main", "model_id": "...", "item": "...",
 "condition": "llm_tools", "rep": 1, "usage": {"input": 0, "cache_write": 0, "cache_read": 0, "output": 0},
 "cost_usd": 0.0}
```

`usage` được chuẩn hóa về bốn trường trên cho mọi nhà cung cấp, để phần phân tích không phải biết giao thức.
