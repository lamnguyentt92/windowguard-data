# M04. Máy nhận HTTP cục bộ (`sink.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 2 | M00, M03 | RQ3: chứng minh yêu cầu HTTP có đi ra hay không | `pytest tests/test_pg_net_semantics.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **yêu cầu HTTP** | Một lời gọi tới một địa chỉ web, ví dụ để nhờ dịch vụ khác gửi email |
| **máy nhận giả (sink)** | Chương trình đứng ở địa chỉ đó, chỉ ghi lại những gì nhận được |
| **hàng đợi** | Nơi yêu cầu nằm chờ. `pg_net` chỉ gửi **sau khi** commit |

## 1. Module này làm gì

Một máy chủ HTTP rất nhỏ: nhận mọi yêu cầu, ghi lại, trả lời "đã nhận" (mã 204). Nó thay cho các dịch vụ thật (gửi email, thông báo đẩy, ...) mà 40 dự án gọi tới, để không có gì đi ra Internet.

Nó chạy theo hai cách:

- **Trong chương trình** (môi trường phát triển): oracle mở một `Sink`, rồi đóng vai "nhân viên gửi" của `pg_net` giả lập, lấy các yêu cầu đã commit trong hàng đợi gửi tới đó.
- **Thành dịch vụ riêng** (môi trường Docker): `python -m wg.sink --host 0.0.0.0 --port 8080 --log /out/sink.jsonl`. `pg_net` thật tự gửi tới.

## 2. Giao diện

```python
SINK_HOST_IN_SCHEMAS = "http://wg-sink:8080"

class Sink:                          # dùng với "with"; cổng ngẫu nhiên trên 127.0.0.1
    requests: list[dict]             # {"method", "path", "body"}
    base_url: str

def is_emulated_pg_net(conn) -> bool         # True nếu extension pg_net không có trong cơ sở dữ liệu này
def deliver_emulated_queue(conn, sink) -> int
def main() -> None                   # chế độ dịch vụ
```

## 3. Các bước

**Máy chủ:** `ThreadingHTTPServer` của thư viện chuẩn. `GET, POST, PUT, DELETE` xử lý giống nhau: đọc thân theo `Content-Length`, thêm vào `requests` (có khóa `threading.Lock`), trả 204. Không in nhật ký ra màn hình. Chế độ dịch vụ thì ghi mỗi yêu cầu thành một dòng JSON vào file `--log`.

**`deliver_emulated_queue(conn, sink)`**, với `conn` là kết nối admin ở chế độ autocommit:

1. Đọc mọi dòng của `net.http_request_queue` theo thứ tự `id` (chỉ thấy dòng đã commit).
2. Với mỗi dòng: tách địa chỉ bằng `urllib.parse.urlsplit`; giao thức, tên máy hoặc cổng khác với `SINK_HOST_IN_SCHEMAS` thì không gửi (đừng chỉ so phần đầu chuỗi: `http://wg-sink:8080.vi-du.com` cũng bắt đầu như vậy), ghi vào `net._http_response` một dòng có `error_msg = 'blocked: not the sink'`. Ngược lại, thay phần đầu địa chỉ bằng `sink.base_url`, gửi bằng `urllib` với đúng `method`, `headers` và `body` của dòng đó (thời gian chờ 5 giây), ghi `status_code` vào `net._http_response`.
3. Xóa dòng đó khỏi hàng đợi.
4. Trả số dòng đã xử lý.

## 4. Chỗ dễ sai

- `sink.py` không được import `psycopg` hay module `wg` khác ở đầu file: hộp Docker chạy nó không có các thư viện đó.
- Cột `body` là `bytea`: đọc bằng `convert_from(body, 'UTF8')`; có thể null (`GET`).

## 5. Kiểm thử phải qua (`tests/test_pg_net_semantics.py`, marker `db`)

Đây là kiểm thử nền tảng của cả đề tài: **yêu cầu bị rollback không bao giờ được gửi.**

1. *Giả lập.* Trên một bản sao của `shoptra/base`: gọi `net.http_post(url := 'http://wg-sink:8080/semantics', body := {"marker": "rb"})` trong một giao dịch, thấy 1 dòng trong hàng đợi, rồi rollback. Hàng đợi rỗng; `deliver_emulated_queue` không gửi gì. Làm lại với marker `ok` rồi commit: máy nhận có đúng một yêu cầu, marker `ok`.
2. *Bản thật (chỉ chạy trong môi trường Docker).* `pg_net` thật chỉ phục vụ **một** cơ sở dữ liệu, tên lấy từ thiết lập `pg_net.database_name` (ở đây là `postgres`). Vì vậy kiểm thử chạy ngay trên cơ sở dữ liệu đó: `CREATE EXTENSION IF NOT EXISTS pg_net`; thử `SELECT net.worker_restart()` (bỏ qua lỗi nếu hàm không tồn tại); một yêu cầu rollback, một yêu cầu commit; chờ tối đa 20 giây tới khi `net._http_response` có dòng của yêu cầu commit với mã 204; yêu cầu rollback không có dòng nào. Nếu đọc được `docker/sink-out/sink.jsonl` thì kiểm tra thêm: có marker của yêu cầu commit, không có marker của yêu cầu rollback.
3. `http://example.test/x` và `http://wg-sink:8080.example.test/x` đều bị chặn, không có kết nối nào ra ngoài.

## 6. Prompt mẫu

```
Đọc AGENTS.md và dac_ta/modules/M04_SINK.md. Viết tests/test_pg_net_semantics.py theo mục 5, rồi viết wg/sink.py.
Chỉ dùng thư viện chuẩn trong sink.py. Chạy kiểm thử trên cụm phát triển; phần dành cho Docker thì skip nếu pg_net
đang là bản giả lập.
```
