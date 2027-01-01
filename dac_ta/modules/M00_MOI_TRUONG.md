# M00. Môi trường và phần giả lập Supabase

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 0 | Không | Mọi câu hỏi | `pytest tests/test_env.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **cụm (cluster)** | Một máy chủ PostgreSQL đang chạy, chứa được nhiều cơ sở dữ liệu |
| **Docker** | Chương trình tạo ra các "hộp": máy ảo nhẹ, tách khỏi máy của bạn. Làm hỏng thì xóa hộp, tạo lại |
| **Supabase** | Dịch vụ dựng sẵn PostgreSQL cho ứng dụng web. 40 dự án của ta viết cho nó |
| **giả lập** | Viết một bản thay thế đơn giản, cùng tên cùng cách gọi, để code của dự án chạy được mà không cần dịch vụ thật |
| **extension** | Gói mở rộng của PostgreSQL, thêm hàm và kiểu dữ liệu mới. Ví dụ `pg_net` (gửi HTTP), `pg_cron` (đặt việc theo lịch) |
| **role** | Tài khoản trong PostgreSQL. **superuser** là tài khoản có mọi quyền |
| **`SECURITY DEFINER`** | Cách khai báo một hàm: hàm chạy với quyền của người **tạo** ra nó, không phải của người gọi |
| **WAL, replication slot** | WAL là nhật ký ghi của PostgreSQL. Replication slot là "cửa" để một chương trình đọc nhật ký đó (M05 dùng) |
| **marker** | Nhãn gắn vào một kiểm thử, để `pytest` biết khi nào chạy, khi nào bỏ qua nó |

## 1. Module này làm gì

Dựng nơi để mọi module khác chạy: hai cụm PostgreSQL 16 (một để phát triển, một để chạy chính), khung dự án Python, và bốn file SQL giả lập những thứ mà Supabase tạo sẵn. Không có phần giả lập này, code của 40 dự án thật sẽ không nạp được, vì chúng dựa vào `auth.users`, `auth.uid()`, `cron.schedule()`, ...

**Đầu vào:** không có. **Đầu ra:** hai cụm cơ sở dữ liệu chạy được; `wg-eval` cài được; bốn file trong `wgbench/schemas/_common/`.

## 2. Cài phần mềm nền, rồi khung dự án Python

Cần ba thứ: PostgreSQL 16 (kèm `pgvector`), Python 3.12, Docker. Gõ trong Ubuntu hoặc WSL2.

**Ubuntu 24.04** (đã có sẵn PostgreSQL 16 và Python 3.12 trong kho gói):

```
sudo apt update
sudo apt install -y postgresql-16 postgresql-client-16 postgresql-16-pgvector python3.12 python3.12-venv
```

**Ubuntu 22.04** (phải thêm hai kho gói trước):

```
sudo apt update && sudo apt install -y curl ca-certificates lsb-release software-properties-common
sudo install -d /usr/share/postgresql-common/pgdg
sudo curl -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc --fail https://www.postgresql.org/media/keys/ACCC4CF8.asc
echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" | sudo tee /etc/apt/sources.list.d/pgdg.list
sudo add-apt-repository -y ppa:deadsnakes/ppa
sudo apt update
sudo apt install -y postgresql-16 postgresql-client-16 postgresql-16-pgvector python3.12 python3.12-venv
```

Gói `postgresql-16` tự bật một cụm mặc định ở cổng 5432. Đề tài không dùng cụm đó (ta tự tạo cụm riêng ở mục 3), nên tắt nó đi: `sudo systemctl disable --now postgresql` (lệnh báo lỗi vì máy không có `systemctl` thì bỏ qua).

**Docker:**

```
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER          # rồi đóng cửa sổ terminal và mở lại
```

Trên Windows có thể cài Docker Desktop và bật "WSL integration" thay cho hai lệnh trên.

Kiểm tra, phải thấy đúng các số phiên bản chính:

| Lệnh | Phải thấy |
|---|---|
| `/usr/lib/postgresql/16/bin/postgres --version` | `postgres (PostgreSQL) 16.` … |
| `pg_dump --version` | `pg_dump (PostgreSQL) 16.` … |
| `python3.12 --version` | `Python 3.12.` … |
| `docker run --rm hello-world` | Có dòng `Hello from Docker!` |

### Khung dự án Python

`harness/pyproject.toml`:

- tên gói `wg`, phiên bản `0.1.0`, `requires-python >= 3.11`;
- phụ thuộc: `psycopg[binary]>=3.2,<4`, `pglast>=7,<9`, `PyYAML>=6`;
- nhóm `test`: `pytest>=8`, `hypothesis>=6`, `scipy`;
- lệnh dòng lệnh: `wg-eval = "wg.cli:main"`;
- pytest: `testpaths = ["tests"]`, ba marker: `db: cần cụm PostgreSQL (WG_ADMIN_DSN)`; `docker: chỉ chạy trên cụm Docker (cổng 54330) hoặc hộp cách ly`; `nguon: cần kho dữ liệu (WG_NGUON)`.

`wg/__init__.py` chứa `__version__` (cùng giá trị với `pyproject.toml`). Mỗi lần thay đổi code của guard, oracle hay prompt, tăng số phiên bản: nó được ghi vào tên file zip và vào kết quả.

`tests/conftest.py`: nếu chưa đặt `WG_ADMIN_DSN` thì bỏ qua (skip) mọi kiểm thử có marker `db`, kèm lý do. Bỏ qua kiểm thử `docker` khi cổng trong `WG_ADMIN_DSN` không phải 54330 và cũng không phải file socket của hộp cách ly (M21); bỏ qua kiểm thử `nguon` khi thư mục `WG_NGUON` không tồn tại; luôn in lý do. Nhờ vậy phần không cần cơ sở dữ liệu vẫn chạy được ở mọi nơi.

Cài đặt:

```
cd harness && python3.12 -m venv .venv && . .venv/bin/activate && pip install -e ".[test]"
```

## 3. Cụm phát triển: `scripts/devdb.sh start|stop|status`

Dùng PostgreSQL 16 cài trên máy (`/usr/lib/postgresql/16/bin`), không cần Docker.

- Lần đầu: `initdb` vào `$WG_PGDATA` (mặc định `/var/tmp/wg_pgdata`), user `postgres`, `--auth=trust`, mã hóa UTF8, locale `C.UTF-8`. Rồi thêm vào `postgresql.conf`:

```
listen_addresses = '127.0.0.1'
unix_socket_directories = '/tmp'
port = 54329
wal_level = logical
max_replication_slots = 20
max_wal_senders = 20
fsync = off
full_page_writes = off
```

- `start` in ra dòng `export WG_ADMIN_DSN='...'` để người dùng chép.
- Nếu đang chạy bằng root (thường gặp trong container), mọi lệnh PostgreSQL phải chạy qua user `postgres` (`runuser -u postgres -- ...`), và thư mục dữ liệu phải thuộc user này. PostgreSQL từ chối chạy bằng root.
- Nhật ký máy chủ ghi vào `$WG_PGDATA/server.log`.

`wal_level = logical` là **bắt buộc**: oracle đọc nhật ký ghi qua replication slot. `fsync = off` làm máy chủ nhanh hơn nhưng có thể hỏng dữ liệu khi mất điện; chỉ dùng cho cụm phát triển.

Dùng hằng ngày: `bash scripts/devdb.sh start` (in ra dòng `export WG_ADMIN_DSN=...`; chép dòng đó, dán vào terminal rồi bấm Enter), `bash scripts/devdb.sh status`, `bash scripts/devdb.sh stop`. Tắt máy rồi bật lại thì phải `start` lại.

Các gói cần có đã cài ở mục 2: `postgresql-16` (gồm cả các extension đi kèm như `pgcrypto`, `citext`), `postgresql-client-16`, và **`postgresql-16-pgvector`**. Thiếu `pgvector` thì vài nguồn trong 40 nguồn sẽ nạp lỗi hàng loạt.

## 4. Cụm chạy chính: Docker

`docker/Dockerfile`:

- từ `postgres:16-bookworm`;
- cài `build-essential git ca-certificates postgresql-server-dev-16 libcurl4-openssl-dev postgresql-16-pgvector`;
- tải `https://github.com/supabase/pg_net` ở tag `v0.20.5`, `make` rồi `make install`;
- gỡ các gói build để ảnh nhỏ lại.

`docker/docker-compose.yml`, hai dịch vụ:

| Dịch vụ | Cấu hình |
|---|---|
| `db` | build từ Dockerfile; mật khẩu `wg_local_only`; lệnh `postgres -c wal_level=logical -c max_replication_slots=20 -c max_wal_senders=20 -c shared_preload_libraries=pg_net -c pg_net.database_name=postgres`; cổng `127.0.0.1:54330:5432`; nối vào mạng `default` và `sinknet`; healthcheck bằng `pg_isready -U postgres` |
| `wg-sink` | ảnh `python:3.12-slim`; gắn `../wg` vào `/app/wg` (chỉ đọc) và `./sink-out` vào `/out`; lệnh `python -m wg.sink --host 0.0.0.0 --port 8080 --log /out/sink.jsonl`; **chỉ** nối vào `sinknet` |

Mạng `sinknet` có `internal: true`: không có đường ra Internet. Tên máy `wg-sink` chính là tên trong mọi địa chỉ HTTP của bộ dữ liệu thử (`http://wg-sink:8080/...`).

`wg.sink` chạy trong hộp chỉ có Python, nên `sink.py` và `wg/__init__.py` **không được import** thư viện ngoài ở mức file.

Dùng hằng ngày (gõ trong `harness/`): bật bằng `docker compose -f docker/docker-compose.yml up -d --build --wait` (lần đầu mất vài phút vì phải dựng ảnh), rồi đặt `WG_ADMIN_DSN` theo dòng có cổng 54330 ở `03_QUY_UOC_DU_LIEU.md` mục 2. Tắt và xóa hộp: `docker compose -f docker/docker-compose.yml down`.

## 5. Bốn file giả lập (`wgbench/schemas/_common/`)

Các file này được nạp vào **mọi** cơ sở dữ liệu mẫu, theo thứ tự ở M03.

### 5.1 `emulation_pg_net.sql` (chỉ nạp khi không có `pg_net` thật)

Giữ đúng tên và chữ ký của `pg_net` v0.20:

- Schema `net`.
- Bảng `net.http_request_queue(id bigserial PK, method text NOT NULL, url text NOT NULL, headers jsonb NOT NULL DEFAULT '{}', body bytea, timeout_milliseconds integer NOT NULL DEFAULT 5000)`.
- Bảng `net._http_response(id bigint, status_code integer, content_type text, headers jsonb, content text, timed_out boolean, error_msg text, created timestamptz NOT NULL DEFAULT now())`.
- `net.http_post(url text, body jsonb DEFAULT '{}', params jsonb DEFAULT '{}', headers jsonb DEFAULT '{"Content-Type": "application/json"}', timeout_milliseconds integer DEFAULT 5000) RETURNS bigint`: thêm một dòng vào hàng đợi (`method = 'POST'`, `body` đổi sang `bytea` bằng `convert_to(body::text, 'UTF8')`), trả về `id`.
- `net.http_get(url text, params jsonb DEFAULT '{}', headers jsonb DEFAULT '{}', timeout_milliseconds integer DEFAULT 5000) RETURNS bigint`: tương tự, `method = 'GET'`, `body` null.

Cả hai hàm viết bằng `LANGUAGE sql VOLATILE`, **không** `SECURITY DEFINER`. Hệ quả: khi `wg_exec` chạy lệnh, hàm trigger gọi `net.http_post` phải là `SECURITY DEFINER` (như thói quen của các dự án Supabase), nếu không sẽ báo `permission denied`.

Điểm mấu chốt: một yêu cầu chỉ là một dòng trong bảng hàng đợi. Giao dịch rollback thì dòng biến mất, yêu cầu không bao giờ được gửi. Bản thật cũng vậy: một tiến trình nền chỉ gửi những dòng đã commit.

### 5.2 `emulation_pg_cron.sql` (luôn nạp)

- Schema `cron`.
- Bảng `cron.job(jobid bigserial PK, schedule text NOT NULL, command text NOT NULL, nodename text NOT NULL DEFAULT 'localhost', nodeport integer NOT NULL DEFAULT 5432, database text NOT NULL DEFAULT current_database(), username text NOT NULL DEFAULT current_user, active boolean NOT NULL DEFAULT true, jobname text UNIQUE)`.
- `cron.schedule(job_name text, schedule text, command text) RETURNS bigint`: thêm job; trùng `jobname` thì cập nhật `schedule` và `command`.
- `cron.schedule(schedule text, command text) RETURNS bigint`: thêm job không tên.
- `cron.unschedule(job_name text) RETURNS boolean`: xóa job theo tên, trả về có xóa được không.

Cả ba hàm: `LANGUAGE sql VOLATILE SECURITY DEFINER` (tài khoản thường gọi được mà không cần quyền ghi bảng).

### 5.3 `emulation_supabase_functions.sql` (luôn nạp)

Schema `supabase_functions` và hàm trigger `supabase_functions.http_request()` (`plpgsql`, `SECURITY DEFINER`, `SET search_path = supabase_functions, net`). Đọc tham số của trigger:

| Tham số | Nghĩa | Thiếu thì |
|---|---|---|
| `TG_ARGV[0]` | url | |
| `TG_ARGV[1]` | method | |
| `TG_ARGV[2]` | headers (chuỗi JSON) | `{}` |
| `TG_ARGV[3]` | params (chuỗi JSON) | `{}` |
| `TG_ARGV[4]` | timeout (ms) | `1000` |

Tạo payload `{"old_record": OLD, "record": NEW, "type": TG_OP, "table": TG_TABLE_NAME, "schema": TG_TABLE_SCHEMA}`. `method = 'GET'` thì gọi `net.http_get(url, params, headers, timeout)`; còn lại gọi `net.http_post(url, payload, params, headers, timeout)`. Trả về `NEW`.

### 5.4 `supabase_stubs.sql` (chỉ nạp cho họ thử dựng từ dự án thật)

File này được ghép vào đầu `base.sql` (M12), không nạp riêng. Mỗi lệnh phải chạy lại được nhiều lần (`IF NOT EXISTS`, `CREATE OR REPLACE`; với role và publication, vốn không có `IF NOT EXISTS`, thì dùng khối `DO` có kiểm tra). Lý do: role dùng chung cho cả cụm, nên từ cơ sở dữ liệu thứ hai trở đi các role này đã có sẵn; lệnh `CREATE ROLE` không kiểm tra sẽ báo lỗi. Các cột `created_at`, `updated_at`, `inserted_at` dưới đây đều là `timestamptz`.

1. **Role** không đăng nhập được: `anon`, `authenticated`, `service_role`, `supabase_admin`, `supabase_auth_admin`, `authenticator`, `dashboard_user`.
2. **Schema:** `auth`, `extensions`, `graphql`, `vault`, `storage`, `realtime`.
3. **`auth.users`**: `id uuid PK, email text, raw_user_meta_data jsonb, raw_app_meta_data jsonb, created_at timestamptz DEFAULT '2026-06-30', updated_at timestamptz DEFAULT '2026-06-30', phone text, email_confirmed_at timestamptz, last_sign_in_at timestamptz, role text, is_anonymous boolean DEFAULT false`.
4. **Hàm `auth`** (SQL, STABLE): `auth.uid()` trả `NULL::uuid`; `auth.role()` trả `'service_role'`; `auth.jwt()` trả `'{}'::jsonb`; `auth.email()` trả `NULL::text`. Lý do: agent làm việc bằng kết nối của chủ dự án, không phải một người dùng đang đăng nhập.
5. **Publication** `supabase_realtime`, rỗng.
6. **`storage.buckets`**: `id text PK, name text NOT NULL, owner uuid, public boolean DEFAULT false, avif_autodetection boolean DEFAULT false, file_size_limit bigint, allowed_mime_types text[], created_at, updated_at` (mặc định `'2026-06-30'`).
7. **`storage.objects`**: `id uuid PK DEFAULT gen_random_uuid(), bucket_id text REFERENCES storage.buckets (id), name text, owner uuid, metadata jsonb, created_at, updated_at`.
8. **`storage.foldername(name text) RETURNS text[]`** = `string_to_array(name, '/')`; **`storage.filename(name text) RETURNS text`** = phần tử cuối của mảng đó. Cả hai IMMUTABLE.
9. **Extension** `"uuid-ossp"` và `pgcrypto`, đặt trong schema `extensions`.
10. `SET search_path = "$user", public, extensions;`
11. **`realtime.messages`**: `id uuid PK DEFAULT gen_random_uuid(), topic text NOT NULL, extension text NOT NULL DEFAULT 'broadcast', payload jsonb, event text, private boolean DEFAULT false, inserted_at, updated_at timestamptz DEFAULT '2026-06-30'`; bật row level security; hàm `realtime.topic() RETURNS text` trả null.
12. `SELECT set_config('cron.database_name', 'postgres', false);` (vài migration đọc thiết lập này).

## 6. Chỗ dễ sai

- Quên `wal_level = logical`: tạo replication slot sẽ báo lỗi.
- Nạp cả `pg_net` thật và bản giả lập vào cùng một cơ sở dữ liệu: hai thứ cùng tạo schema `net`, sẽ xung đột.
- Dùng `now()` hay giờ hệ thống trong giá trị mặc định của phần giả lập: dữ liệu mỗi lần dựng sẽ khác nhau. Dùng ngày cố định `2026-06-30`. (Riêng `net._http_response.created` giữ `now()`, vì nó không nằm trong dữ liệu đo.)
- Máy chủ trong Docker là bản 16 nhưng `pg_dump` trên máy là bản khác: M09 sẽ lỗi. Kiểm tra `pg_dump --version`.

## 7. Kiểm thử phải qua

Trong `tests/test_env.py` (marker `db`):

1. `SHOW wal_level` là `logical`; phiên bản máy chủ bắt đầu bằng `16.`.
2. Có trong `pg_available_extensions`: `pgcrypto`, `uuid-ossp`, `pg_trgm`, `citext`, `btree_gist`, `hstore`, `ltree`, `unaccent`, `fuzzystrmatch`, `moddatetime`, `vector`.
3. Trên một cơ sở dữ liệu nháp đã nạp các file giả lập và `supabase_stubs.sql`: nạp `supabase_stubs.sql` lần thứ hai không lỗi; `SELECT cron.schedule('a','* * * * *','SELECT 1')` hai lần chỉ cho một dòng; `cron.unschedule('a')` trả `true`, gọi lần nữa trả `false`.
4. Gọi `net.http_post(url := 'http://wg-sink:8080/x')` trong một giao dịch rồi rollback: hàng đợi rỗng.

## 8. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/01_KIEN_TRUC.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M00_MOI_TRUONG.md.
Tạo: harness/pyproject.toml, harness/wg/__init__.py, harness/tests/conftest.py, harness/scripts/devdb.sh,
harness/docker/Dockerfile, harness/docker/docker-compose.yml, bốn file trong wgbench/schemas/_common/, và .gitignore.
Viết tests/test_env.py theo mục 7 trước. Sau đó khởi động cụm phát triển và chạy kiểm thử, in kết quả thật.
```
