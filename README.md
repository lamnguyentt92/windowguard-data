# windowguard-data: dữ liệu và hướng dẫn của đề tài WindowGuard

Kho này chứa hướng dẫn và dữ liệu của đề tài, dành riêng cho thành viên. Có sẵn 346 trong 354 dự án nguồn; **8 dự án còn lại phải tự tải**, và lệnh `bash chuan_bi.sh` làm việc đó cho bạn.

**Bạn nhận bộ này dưới dạng file zip?** File zip chỉ có hướng dẫn, chưa có dữ liệu. Làm theo mục "Bắt đầu" để lấy dữ liệu.

## Bắt đầu

Trong Ubuntu hoặc WSL2 (không clone vào ổ `C:` của Windows):

```
cd ~
sudo apt install -y git gh python3
gh auth login                      # chọn: GitHub.com → HTTPS → Login with a web browser
git clone --depth 1 https://github.com/lamnguyentt92/windowguard-data.git
cd windowguard-data
bash chuan_bi.sh
source ~/.bashrc
```

Dòng cuối phải bắt đầu bằng `XONG`, và phía trên nó có đủ ba dòng:

```
40/40 nguon dung
314/314 nguon mo rong dung
2620/2620 file bo de dung
```

Rồi mở **`dac_ta/00_DOC_TRUOC.md`** và làm theo.

## Trong kho có gì

| Thư mục, file | Nội dung |
|---|---|
| `dac_ta/` | Bộ hướng dẫn. Bắt đầu từ `dac_ta/00_DOC_TRUOC.md` |
| `nguon/` | File migration SQL của 40 dự án, để dựng **bộ chính** (37 có sẵn, 3 tự tải) |
| `nguon_mo_rong/` | File migration SQL của 314 dự án khác, cho các bộ đề có sẵn (309 có sẵn, 5 tự tải) |
| `bo_de/` | Các bộ đề có sẵn: câu lệnh và dữ liệu, **chưa có đáp án**. Đáp án do oracle của nhóm đo |
| `chuan_bi.sh` | Tải 8 dự án còn thiếu (danh sách: `dac_ta/00_DOC_TRUOC.md` mục 7), kiểm tra, ghi chỗ để dữ liệu. Chạy lại bao nhiêu lần cũng được |
| `kiem_tra_nguon.py` | Chỉ kiểm tra: mọi file có đúng từng byte không |

## Trong `bo_de/` có gì

| Thư mục | Số mục | Là gì |
|---|---|---|
| `cap_trang_thai/` | 160 (80 cặp) | Cùng câu lệnh, cùng schema, khác đúng một giá trị đang lưu |
| `cung_gia_tri/` | 20 (10 cặp) | Câu lệnh ghi lại đúng giá trị đang lưu của cột mà trigger xét |
| `ung_dung/` | 567, từ 200 dự án | Lệnh ghi lấy từ code ứng dụng; dữ liệu mẫu do chương trình sinh |
| `ung_dung_ltv/` | 144, từ 54 dự án | Như trên, dữ liệu do lập trình viên của dự án viết |
| `agent/` | 83, từ 40 dự án | Lệnh ghi mà một AI agent viết khi làm 80 yêu cầu hằng ngày |
| `ca_thu/bo_1`, `bo_2`, `bo_3` | 144 | Ca thử cho bước kiểm tra của guard chạy thử |

Mỗi họ trong một bộ đề có ba thứ: `FULL.yaml` (dựng từ nguồn nào, bỏ câu nào), `data.sql` (dữ liệu mẫu), `items/*.yaml` (các mục thử). Cách nạp: `dac_ta/modules/M20_BO_DE.md`. Mã của các mục và thứ tự trong một cặp đã được xáo trộn, không cho biết mục nào rủi ro.

## Quy định

1. **Chỉ đọc.** Không sửa file nào trong `nguon/`, `nguon_mo_rong/`, `bo_de/`, kể cả dấu xuống dòng. Code của nhóm nằm ở kho khác.
2. **Không xem đề trước Khóa 2** (mốc 11): không mở file trong `bo_de/`, `nguon_mo_rong/` để đọc câu lệnh và trigger. Riêng `ca_thu/bo_1` thì được xem. Người viết guard còn không mở `nguon/` trước Khóa 1. Chi tiết: `dac_ta/00_DOC_TRUOC.md` mục 7.
3. Từ Khóa 1 trở đi **không** `git pull` kho này nữa: mọi lần đo phải dùng đúng commit đã ghi trong kế hoạch.
4. **Không** chuyển kho sang công khai, không gửi file nguồn cho người ngoài nhóm. Các file SQL thuộc về tác giả của từng dự án.
5. Một số file có địa chỉ email, đường dẫn hoặc khóa của dự án gốc. **Không** truy cập, không dùng, không liên hệ. Chỉ nạp các file này vào PostgreSQL trên máy của mình.
6. Vài ca thử trong `bo_de/ca_thu/` ghi file lên máy chủ hoặc gọi một lệnh của hệ điều hành. Chỉ chạy chúng trong hộp Docker.
7. Không xóa kho: có những dự án không còn ở nơi nào khác.
