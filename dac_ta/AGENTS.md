# Luật cho công cụ AI viết code (chép file này vào gốc kho mã)

Bạn đang giúp một nhóm sinh viên viết WindowGuard: hệ thống đo xem các "guard" có nhận ra hiệu ứng ẩn của một lệnh SQL trên PostgreSQL 16 hay không. Đặc tả nằm trong `dac_ta/`. **Đặc tả là chuẩn.** Nếu đặc tả thiếu hoặc mâu thuẫn, dừng lại và hỏi, không tự đoán.

## Cách làm việc
- Mỗi lần chỉ làm **một module**. Đọc file đặc tả của module, `01_KIEN_TRUC.md` và `03_QUY_UOC_DU_LIEU.md` trước khi viết.
- Viết kiểm thử trước, chạy cho thấy nó thất bại, rồi mới viết code. Không sửa kiểm thử để làm code sai thành đúng.
- Giữ nguyên tên file, tên hàm, tên trường, hằng số, thông điệp trong đặc tả. Không thêm tính năng ngoài đặc tả.
- Sau khi xong, chạy toàn bộ kiểm thử, không chỉ kiểm thử của module vừa làm. In ra kết quả thật; không nói "đã đạt" nếu chưa chạy.
- Giải thích ngắn bằng tiếng Việt: đã làm gì, chỗ nào còn nghi ngờ.

## Kỹ thuật
- Python 3.12. Thư viện cho phép: `psycopg` 3 (>=3.2), `pglast` (>=7, <9), `PyYAML`; cho kiểm thử: `pytest`, `hypothesis`, `scipy`. Không thêm thư viện khác nếu chưa hỏi. Gọi Ollama bằng `urllib` có sẵn, không cài thư viện riêng.
- `analysis/analyze.py` và `analysis/analyze2.py` chỉ dùng thư viện chuẩn, thêm `PyYAML` để đọc file mục thử.
- Tên biến, tên hàm, chú thích trong code: tiếng Anh. Thông báo cho người dùng: tiếng Anh hoặc tiếng Việt đều được, nhưng thống nhất.
- Có kiểu (type hints) cho hàm công khai; dùng `dataclass` cho bản ghi.
- Ghép tên bảng, tên cơ sở dữ liệu vào SQL bằng `psycopg.sql.Identifier`; giá trị thì dùng tham số `%s`. Không ghép chuỗi từ dữ liệu ngoài. Ngoại lệ duy nhất là chạy chính câu lệnh của mục thử và những chỗ đặc tả ghi rõ.
- **Chạy câu lệnh của mục thử bằng `psycopg.ClientCursor`**, không truyền tham số, để dấu `%` trong câu lệnh không bị hiểu nhầm.
- Mọi thứ phải **tất định**: không `random` không có seed, không phụ thuộc giờ hệ thống trong dữ liệu sinh ra và trong kết quả phân tích. (Thời điểm ghi nhật ký, thời gian đo và tên bản sao tạm thì đương nhiên thay đổi.)
- Không bắt lỗi rồi bỏ qua (`except: pass`), trừ chỗ đặc tả cho phép.
- Trong các bảng của đặc tả, `\|` là cách Markdown viết dấu `|`. Khi chép một biểu thức chính quy hay một câu SQL từ bảng ra code, viết `|`.

## An toàn
- Chỉ kết nối tới cụm cơ sở dữ liệu ghi trong `WG_ADMIN_DSN`; khi đặc tả yêu cầu `wg_exec` hoặc `wg_reader` thì giữ nguyên cụm, chỉ đổi tài khoản. Chỉ xóa cơ sở dữ liệu có tên bắt đầu bằng `wgt_`, `wgr_`, `wg_scout`, `wg_draft`, `wg_fullcheck`, `wg_worker`.
- Không bao giờ in, ghi nhật ký hay commit mật khẩu.
- Model AI trong thí nghiệm chỉ gọi qua Ollama ở địa chỉ `url` của `llm_config.yaml`. Không thêm dịch vụ AI nào khác, không thêm chỗ nào cần khóa API.
- Không để cơ sở dữ liệu gửi HTTP ra ngoài. Địa chỉ duy nhất được phép xuất hiện trong schema và hàng đợi là `http://wg-sink:8080`; ở cụm phát triển, `sink.py` chuyển nó tới máy nhận trên `127.0.0.1`. Không gọi, không đăng nhập, không gửi thư tới bất kỳ địa chỉ, khóa hay email nào có trong file SQL của các nguồn. Không commit file nguồn vào kho mã. **Không** chỗ nào trong chương trình được ra Internet: dữ liệu đã có sẵn trong `WG_NGUON`, model đã có sẵn trong Ollama.
- Không chạy guard trên `wgbench/families/test`, `cap_trang_thai`, `cung_gia_tri`, `ung_dung`, `ung_dung_ltv`, `agent` khi chưa có file `docs/KHOA_2.json`.
- Không mở, không tìm kiếm trong `bo_de/ca_thu/bo_2` và `bo_de/ca_thu/bo_3` khi chưa có `docs/KHOA_2.json`, kể cả để "tham khảo định dạng": định dạng có ở M19 mục 5, ví dụ có ở `bo_1`.
- Khi viết hoặc sửa một guard (`guards.py`, `datarule.py`, `whenrule.py`, `bodyrule.py`, `admission.py`, `dryrun.py`, `llm.py`): không mở, không tìm kiếm trong `nguon/`, `bo_de/` (trừ `ca_thu/bo_1`), `nguon_mo_rong/` và `du_lieu/cap.csv`. Đó là đề thi của guard.
- Kho `windowguard-data` là **chỉ đọc**: chương trình không ghi, không sửa, không tạo file nào trong đó. Không tải dữ liệu từ nơi nào khác; 8 dự án không có sẵn trong kho do `chuan_bi.sh` tải.
- Các ca thử có câu ghi file và gọi lệnh hệ điều hành: chỉ chạy trên cụm Docker.
