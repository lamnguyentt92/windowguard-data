# Kho dữ liệu chung của đề tài WindowGuard

Kho này để cả nhóm dùng **đúng một bản** dữ liệu và một bản đặc tả. Kho chỉ dành cho thành viên đề tài.

| Thư mục, file | Nội dung |
|---|---|
| `nguon/` | Các file migration SQL của những dự án Supabase dùng làm nguồn, đúng commit đã ghim |
| `dac_ta/` | Bộ đặc tả. Đọc `dac_ta/00_DOC_TRUOC.md` trước |
| `dac_ta/du_lieu/40_nguon.csv` | Danh sách 40 nguồn: kho gốc, commit, số file, mã SHA-256, đối tượng cần xét |
| `kiem_tra_nguon.py` | Kiểm tra các nguồn trên máy có đúng từng byte không |

## Cách dùng

Trên Windows, làm trong WSL (Ubuntu), đừng clone vào ổ `C:`.

```
git clone https://github.com/lamnguyentt92/windowguard-data.git
cd windowguard-data
bash dac_ta/du_lieu/tai_40_nguon.sh nguon     # tải nốt các nguồn 12, 18, 35 từ kho gốc
python3 kiem_tra_nguon.py                     # phải đủ 40/40
export WG_NGUON="$PWD/nguon"                  # để công cụ của nhóm đọc nguồn ở đây
```

Kho mã của nhóm là một kho **riêng**. Chép `dac_ta/` và `dac_ta/AGENTS.md` sang đó theo hướng dẫn trong `00_DOC_TRUOC.md`; không chép `nguon/`. Khi kho này có bản mới thì `git pull`, rồi chạy lại `kiem_tra_nguon.py`.

## Nguồn chưa có sẵn trong kho

| Nguồn | Vì sao | Cách lấy |
|---|---|---|
| 12, 18, 35 | Giấy phép của tác giả cấm phân phối lại | Lệnh `tai_40_nguon.sh` ở trên tải thẳng từ kho gốc. Không commit chúng vào bất kỳ kho nào |
| 14 | Kho gốc không còn trên GitHub | Giảng viên bổ sung sau; khi có thì `git pull`. Trong lúc chờ, `kiem_tra_nguon.py` báo 39/40 |

## Quy định

1. **Không** chuyển kho này sang công khai, không gửi `nguon/` cho người ngoài nhóm. Bản quyền các file SQL thuộc về tác giả của từng dự án; phần lớn dự án không kèm giấy phép.
2. Một số file có địa chỉ email, đường dẫn hoặc khóa của dự án gốc. **Không** truy cập, không dùng, không liên hệ. Chỉ nạp các file này vào PostgreSQL trên máy của mình.
3. **Không sửa** file nào trong `nguon/`, kể cả dấu xuống dòng: đổi một byte là sai mã SHA-256.
