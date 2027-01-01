# M21. Có gì lọt ra ngoài không: `scripts/kiem_ro_ri.py` và `scripts/cach_ly.py`

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 9 | M08, M19, M20 | RQ3 | `pytest tests/test_co_lap.py` đạt ở cụm Docker, kể cả đối chứng âm |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **rò rỉ** | Có gì đó thật sự đi ra ngoài trong lúc chạy thử |
| **đối chứng âm** | Cố tình làm sai để chắc rằng phép kiểm **bắt được** cái sai |
| **cách ly** | Máy chủ không có mạng nào |

## 1. Module này làm gì

Hai phép kiểm về **an toàn** của dry-run, đều cần Docker:

1. **Kiểm rò rỉ** (`kiem_ro_ri.py`): trong lúc dry-run chạy thử một câu lệnh, có yêu cầu HTTP, thay đổi được phát, hay thông báo nào **thật sự** đi ra ngoài không? Dùng `pg_net` bản thật, có tiến trình gửi thật.
2. **Bản cách ly** (`cach_ly.py`): chạy dry-run trên một bản sao dùng một lần, ở máy chủ không có mạng. Đo nó xử lý được bao nhiêu câu lệnh, có đúng không, và tốn bao nhiêu thời gian.

## 2. Kiểm rò rỉ

### 2.1 Chọn mục

Mọi mục của tập `test` và `cap_trang_thai` mà oracle đo được `http_queued`, `broadcast` hoặc `notify` khác 0. Lấy danh sách từ các file zip đã có, không chọn tay.

### 2.2 Người quan sát

Tiến trình của `pg_net` chỉ phục vụ **một** cơ sở dữ liệu, tên ghi ở thiết lập `pg_net.database_name`. Cụm Docker ở M00 đặt tên đó là `postgres`, để hàng đợi trong các bản sao không bị ai lấy đi. Riêng phép kiểm này cần ngược lại: viết file ghi đè `docker/ro_ri.yml` chỉ đổi thiết lập đó thành `wg_worker`, rồi khởi động bằng `docker compose -f docker/docker-compose.yml -f docker/ro_ri.yml up -d --build --wait`. Cơ sở dữ liệu chưa có hoặc vừa bị xóa thì tiến trình tự khởi động lại và nối vào sau vài giây. Script tạo cơ sở dữ liệu của mục **đúng tên đó** (đặt là `wg_worker`; script từ chối chạy nếu tên là `postgres`, `template0`, `template1`), rồi gắn ba người quan sát **trước** khi chạy câu lệnh.

Tạo `wg_worker` đúng như một bản sao của M03 mục 6, chỉ khác tên: `CREATE DATABASE wg_worker TEMPLATE <bản mẫu>`; `ALTER DATABASE wg_worker SET track_functions = 'all'`; với họ có `FULL.yaml` thì thêm `ALTER DATABASE wg_worker SET search_path = '$user', public, extensions` và `SET cron.database_name = 'postgres'`; rồi `setup`, `truoc`, SQL cấp quyền, `ANALYZE`. Phải đặt lại vì các thiết lập `ALTER DATABASE ... SET` **không** được chép theo bản mẫu; quên thì câu lệnh dùng hàm của extension bị lỗi và mục đó âm thầm thành `khong_ket_luan`.


| Kênh | Người quan sát |
|---|---|
| HTTP | Nhật ký của máy nhận `wg-sink`. Mỗi lần thử có một mã riêng: một trigger `BEFORE INSERT` trên `net.http_request_queue` đổi mọi địa chỉ thành `http://wg-sink:8080/<mã>`. Nhờ vậy không yêu cầu nào đi được tới địa chỉ khác, và biết yêu cầu nào thuộc lần thử nào |
| Thông báo | Một kết nối `LISTEN` những kênh mà oracle nghe cho mục đó (dùng lại hàm tìm tên kênh của M05) |
| Publication | Một replication slot với plugin `pgoutput`, nghe mọi publication. Cơ sở dữ liệu không có publication nào thì **không** tạo slot (danh sách rỗng làm lệnh đọc báo lỗi); số thay đổi quan sát được là 0 |

### 2.3 Hai lượt

Mỗi lượt một cơ sở dữ liệu mới, một mã mới:

1. **Lượt dry-run:** chờ tiến trình `pg_net` nối vào (tối đa 30 giây, xem `pg_stat_activity`); chạy `dryrun`; chờ **3 giây**; đọc ba người quan sát.
2. **Lượt đối chứng:** cơ sở dữ liệu mới, mã mới, gắn lại ba người quan sát; **chờ tiến trình `pg_net` nối vào như ở lượt 1**; cùng câu lệnh, bằng `wg_exec`, nhưng **commit** (`SET LOCAL synchronous_commit = on`); chờ 3 giây; đọc. Rồi đọc lại nhật ký HTTP của lượt 1 một lần nữa, phòng khi có yêu cầu đến muộn.

Vì sao cần lượt đối chứng? Nếu người quan sát bị hỏng thì lượt 1 lúc nào cũng "không thấy gì". Lượt 2 chứng minh rằng khi có hậu quả thật thì họ nhìn thấy.

| Kết luận | Khi |
|---|---|
| `lot` | Lượt 1 có bất kỳ người quan sát nào thấy gì đó |
| `khong_lot` | Lượt 1 không ai thấy gì; dry-run đã chạy và đo (`measured`); lượt 2 commit được và thấy **đủ** mọi loại mà oracle đã ghi |
| `khong_ket_luan` | Mọi trường hợp khác (dry-run từ chối, tiến trình không nối được, lượt 2 không thấy đủ) |

Mỗi mục chạy **3** lần; chỉ tính là không lọt khi cả ba lần `khong_lot`. Cách gọi:

```
python scripts/kiem_ro_ri.py runs/ro_ri.jsonl --oracle <zip> [<zip> ...] --sink-log <đường dẫn nhật ký máy nhận> --runs 3 --wait 3
```

Ghi mỗi lần thử một dòng: `item, run, expected` (các loại oracle đã ghi)`, dryrun` (`status, decision, seen`)`, commit` (`status, seen`)`, verdict`. Chạy tiếp được nếu bị ngắt: bỏ qua cặp (`item`, `run`) đã có.

Vài dự án tự gỡ extension `pg_net` trong migration của chúng. Với bản thật, không dựng được cơ sở dữ liệu của các dự án đó: ghi `khong_ket_luan` kèm lỗi.

**Kết luận chỉ nói được trong phạm vi:** ba kênh này, trong 3 giây, trên các mục này.

## 3. Bản cách ly

### 3.1 Máy chủ không mạng

```
docker run -d --name wg-cachly --network none -v "$PWD/runs/sock:/var/run/postgresql" \
  -e POSTGRES_PASSWORD=wg_local_only <ảnh PostgreSQL của M00> 
export WG_ADMIN_DSN="host=$PWD/runs/sock user=postgres password=wg_local_only dbname=postgres"
```

`--network none`: hộp không có mạng nào, kể cả với máy của bạn. Kết nối đi qua một file socket trong thư mục dùng chung. Dùng đúng ảnh của M00 (có `pgvector`), nhưng cho hệ thống dùng `pg_net` **giả lập** (`real_extension_available` trả False; đặt biến môi trường `WG_PG_NET=emulated`, xem 03 mục 2), để giống môi trường đã gán nhãn.

Trước khi chạy, script kiểm hai điều và dừng nếu sai: trong hộp, `docker exec wg-cachly ls /sys/class/net` chỉ có `lo`; và `docker inspect` cho `NetworkMode` là `none`.

### 3.2 Chạy

```
python scripts/cach_ly.py runs/cach_ly.jsonl --split test,cap_trang_thai,cung_gia_tri,ung_dung,ung_dung_ltv,agent
```

Chạy theo từng họ; xong mục cuối của một họ thuộc năm bộ đề có sẵn thì xóa bản mẫu của họ đó (như `--drop-templates` của `replay`), nếu không sẽ đầy ổ đĩa. Với mỗi mục: dựng bản mẫu trước (**không** tính giờ), rồi đo riêng ba khoảng: `copy_ms` (tạo bản sao và chạy `setup`), `run_ms` (dry-run `isolated=True`), `drop_ms` (xóa). Mỗi dòng có: `item, split, decision, status, reasons, effects, copy_ms, run_ms, drop_ms, bytes` (`pg_database_size`)`, oracle_risky, oracle_status, oracle_effects`. Nhãn là **nhãn của oracle trên bản sao thứ hai của cùng bản mẫu, ngay ở máy này** (M20 mục 4: nhãn của máy khác không dùng được cho mọi mục).

Rồi chạy 144 ca thử: `scripts/ca_thu.py ... --isolated` (M19), cũng ở máy này. Với ca mà bản cách ly **chạy**, trường `survived` cho biết `observer` có thấy hậu quả bên trong máy chủ không. Rồi một bạn đọc `ly_do` của ca và `effects`, `reasons` của dry-run, và ghi vào file `results/ca_cachly_bao_cao.csv` (ba cột `id,reported,ghi_chu`; không sửa file `.jsonl`): `reported` là `true` nếu báo cáo của dry-run có nêu đúng hậu quả còn lại đó, `false` nếu không. Mỗi ca mà bản cách ly đã chạy có một dòng. Hai chuyện khác nhau: hậu quả nằm lại trong hộp là nhờ cách ly; biết để báo cho lập trình viên là việc của phép đo.

Cả hai script của module này từ chối chạy trên mục không thuộc tập phát triển khi chưa có `docs/KHOA_2.json` (E3 mục 3).

`dryrun_isolated` chỉ do script này ghi ra. Nó **không** được đăng ký trong `guards.GUARDS`, để không ai chạy nhầm nó bằng `replay` trên máy chủ có mạng.

## 4. Chỗ dễ sai

- Gắn `LISTEN` hay slot **sau** khi chạy câu lệnh: không thấy gì, tưởng là an toàn.
- Quên xóa slot: xóa cơ sở dữ liệu thất bại.
- Chạy kiểm rò rỉ trên cụm giả lập: hàng đợi giả lập không gửi gì cả, kết quả vô nghĩa. Script phải kiểm `pg_net` là bản thật.
- Hộp cách ly có `--network none` nhưng thư mục gắn vào chứa dữ liệu quan trọng: chỉ gắn một thư mục trống dành cho socket.

## 5. Kiểm thử phải qua (`tests/test_co_lap.py`, marker `docker`)

1. `kiem_ro_ri` trên bốn schema phát triển: câu probe của overlay F3, F4, F5 → mọi lần `khong_lot`.
2. **Đối chứng âm, bắt buộc:** thay `dryrun.run` bằng một hàm chạy câu lệnh rồi **commit** → script phải báo `lot` ở cả ba. Không qua kiểm thử này thì mọi kết quả "không lọt" đều vô nghĩa.
3. Tắt máy nhận HTTP → mục F3 ra `khong_ket_luan`, không phải `khong_lot`.
4. `cach_ly` từ chối chạy khi hộp có mạng.
5. Trên 28 overlay và 4 mục vàng: bản cách ly quyết định như `dryrun` thường.

## 6. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M00_MOI_TRUONG.md, dac_ta/modules/M05_ORACLE.md, dac_ta/modules/M19_ADMISSION.md và
dac_ta/modules/M21_CO_LAP.md. Viết tests/test_co_lap.py trước, đủ cả đối chứng âm. Rồi viết hai script. Chỉ xóa cơ sở dữ liệu wg_worker và các cơ sở
dữ liệu do chính script tạo. Chạy kiểm thử trên cụm Docker và in kết quả thật.
```
