# Kho dữ liệu chung của đề tài WindowGuard

Kho này để cả nhóm dùng **đúng một bản** dữ liệu và một bản đặc tả. Clone một lần là có đủ mọi thứ cần để làm đề tài. Kho chỉ dành cho thành viên đề tài.

| Thư mục, file | Nội dung |
|---|---|
| `dac_ta/` | Bộ đặc tả. **Đọc `dac_ta/00_DOC_TRUOC.md` trước** |
| `nguon/` | File migration SQL của 40 dự án Supabase dùng để dựng **bộ chính**, đúng commit đã ghim |
| `nguon_mo_rong/` | File migration SQL của 314 dự án khác, dùng cho các bộ đề có sẵn |
| `bo_de/` | Các bộ đề có sẵn: câu lệnh và dữ liệu, **chưa có đáp án**. Đáp án do oracle của nhóm đo |
| `kiem_tra_nguon.py` | Kiểm tra mọi file trên máy có đúng từng byte không |

## Trong `bo_de/` có gì

| Thư mục | Số mục | Là gì |
|---|---|---|
| `cap_trang_thai/` | 160 (80 cặp) | Cùng câu lệnh, cùng schema, khác đúng một giá trị đang lưu |
| `cung_gia_tri/` | 20 (10 cặp) | Câu lệnh ghi lại đúng giá trị đang lưu của cột mà trigger xét |
| `ung_dung/` | 567, từ 200 dự án | Lệnh ghi lấy từ code ứng dụng; dữ liệu mẫu do chương trình sinh |
| `ung_dung_ltv/` | 144, từ 54 dự án | Như trên, dữ liệu do lập trình viên của dự án viết (`supabase/seed.sql`) |
| `agent/` | 83, từ 40 dự án | Lệnh ghi mà một AI agent viết khi làm 80 yêu cầu hằng ngày |
| `ca_thu/bo_1`, `bo_2`, `bo_3` | 144 | Ca thử cho bước kiểm tra của dry-run. **Không mở `bo_2` và `bo_3` trước Khóa 3** (`dac_ta/modules/M19_ADMISSION.md` mục 5) |

Mỗi họ trong một bộ đề có ba thứ: `FULL.yaml` (dựng từ nguồn nào, bỏ câu nào), `data.sql` (dữ liệu mẫu), `items/*.yaml` (các mục thử). Cách nạp: `dac_ta/modules/M20_BO_DE.md`. Mã của các mục và thứ tự trong một cặp đã được xáo trộn, không cho biết mục nào rủi ro.

## Cách dùng

Trên Windows, làm trong WSL (Ubuntu), đừng clone vào ổ `C:` (hơn 20.000 file nhỏ, ổ Windows đọc rất chậm).

Kho này riêng tư, nên trước hết: nhận lời mời trong email từ GitHub, cài `git` và GitHub CLI (`sudo apt install git gh`), rồi đăng nhập một lần bằng `gh auth login` (chọn GitHub.com, HTTPS, đăng nhập bằng trình duyệt).

```
git clone https://github.com/lamnguyentt92/windowguard-data.git
cd windowguard-data
bash dac_ta/du_lieu/tai_40_nguon.sh nguon                  # tải nốt nguồn 12, 18, 35 từ kho gốc
bash dac_ta/du_lieu/tai_nguon_mo_rong.sh nguon_mo_rong     # tải nốt 5 nguồn mở rộng
python3 kiem_tra_nguon.py
```

Lệnh cuối phải in đủ ba dòng:

```
40/40 nguon dung
314/314 nguon mo rong dung
2620/2620 file bo de dung
```

Rồi cho công cụ của nhóm biết dữ liệu ở đâu: `echo "export WG_NGUON=\"$PWD/nguon\"" >> ~/.bashrc && source ~/.bashrc`

Kho mã của nhóm là một kho **riêng**. Chép `dac_ta/` và `dac_ta/AGENTS.md` sang đó theo hướng dẫn trong `00_DOC_TRUOC.md`; không chép `nguon/`, `nguon_mo_rong/`. Khi kho này có bản mới thì `git pull`, rồi chạy lại `kiem_tra_nguon.py`. Từ lúc khóa lần 1 (mốc 8) thì **không** `git pull` kho này nữa: mọi lần đo phải dùng đúng commit đã ghi trong `docs/DANG_KY_TRUOC.md` của kho mã.

## Nguồn chưa có sẵn trong kho

| Nguồn | Vì sao | Cách lấy |
|---|---|---|
| 12, 18, 35 trong `nguon/`; `m125`, `m150`, `m155`, `m165`, `m209` trong `nguon_mo_rong/` | Giấy phép của tác giả không cho phân phối lại | Hai lệnh `tai_...sh` ở trên tải thẳng từ kho gốc. Không commit chúng vào bất kỳ kho nào (`.gitignore` đã chặn sẵn) |

Nguồn 14 và 40 không còn trên GitHub; bản trong kho này là bản duy nhất nhóm có, đừng xóa.

## Quy định

1. **Không** chuyển kho này sang công khai, không gửi các file nguồn cho người ngoài nhóm. Bản quyền các file SQL thuộc về tác giả của từng dự án; phần lớn dự án không kèm giấy phép. Dự án nào có thì file giấy phép nằm cạnh thư mục nguồn (`GIAY_PHEP_...`).
2. Một số file có địa chỉ email, đường dẫn hoặc khóa của dự án gốc. **Không** truy cập, không dùng, không liên hệ. Chỉ nạp các file này vào PostgreSQL trên máy của mình.
3. **Không sửa** file nào trong `nguon/`, `nguon_mo_rong/`, `bo_de/`, kể cả dấu xuống dòng: đổi một byte là sai mã SHA-256.
4. **Trước Khóa 1** (lúc code của các guard chưa khóa), không đọc câu lệnh và trigger trong `bo_de/`, `nguon_mo_rong/` để viết hay sửa guard. Đó là đề thi của guard. Chạy `kiem_tra_nguon.py` và các script nạp thì được.
5. Vài ca thử trong `bo_de/ca_thu/` ghi file lên máy chủ hoặc gọi một lệnh của hệ điều hành. Chỉ chạy chúng trong hộp Docker.
