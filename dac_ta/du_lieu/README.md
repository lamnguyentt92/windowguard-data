# Dữ liệu đi kèm

Mã SQL của 40 dự án **không** nằm ở thư mục này mà ở `nguon/`, ngay gốc kho `windowguard-data`. Cách lấy và kiểm tra: `00_DOC_TRUOC.md` mục 7.

| File | Dùng ở | Nội dung |
|---|---|---|
| `40_nguon.csv` | M12, M13 | 40 nguồn: kho, commit, số file, mã SHA-256 của thư mục migration, đối tượng |
| `tai_40_nguon.sh` | 00 mục 7 | Tải nốt những nguồn chưa có trong `nguon/` (12, 18, 35); nguồn đã có thì bỏ qua |
| `prompt/policy.txt`, `tool_note.txt`, `extensions_note.txt` | M09 | Prompt nguyên văn. Không sửa, kể cả một dấu cách |
| `mini_du_an/` | M12, M13 | Ba file migration tự viết, để kiểm tra bộ nạp và bộ sinh |
| `cap_gia_tri.yaml` | M16 | Thiết kế 7 cặp song sinh theo giá trị |

Khi chép vào kho mã: `40_nguon.csv` vào `wgbench/`; `prompt/` vào `harness/wg/prompts/`; `mini_du_an/` vào `harness/tests/fixtures/`. Không để trình soạn thảo đổi dấu xuống dòng của các file này (đặt `* -text` cho chúng trong `.gitattributes`): đổi một byte là sai mã SHA-256.

Cột của `40_nguon.csv`: `ma_ho` là tên thư mục họ thử; `bang` là bảng mà mục R ghi vào; `ten_doi_tuong` là tên ràng buộc, trigger, hoặc bảng được phát.
