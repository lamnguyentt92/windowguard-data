# Dữ liệu đi kèm

Mã SQL của các dự án **không** nằm ở thư mục này mà ở `nguon/`, `nguon_mo_rong/`, còn các bộ đề ở `bo_de/`, ngay gốc kho `windowguard-data`. Cách lấy và kiểm tra: `00_DOC_TRUOC.md` mục 7.

| File | Dùng ở | Nội dung |
|---|---|---|
| `40_nguon.csv` | M12, M13 | 40 nguồn của bộ chính: kho, commit, số file, mã SHA-256 của thư mục migration, đối tượng |
| `nguon_mo_rong.csv` | M20 | 314 nguồn của năm bộ đề có sẵn: mã `m001` đến `m314`, kho, commit, thư mục, số file, SHA-256, dùng cho bộ nào, giấy phép, có sẵn trong kho không |
| `bo_de_sha256.txt` | M20 | SHA-256 của từng file trong `bo_de/` |
| `cap.csv` | M20 mục 5 | Mỗi cặp được dựng quanh trigger nào, trên bảng nào. Chỉ dùng khi phân tích |
| `tai_40_nguon.sh`, `tai_nguon_mo_rong.sh` | 00 mục 7 | Tải nốt những nguồn mà giấy phép không cho để trong kho; nguồn đã có thì bỏ qua |
| `prompt/policy.txt`, `tool_note.txt`, `extensions_note.txt` | M09, M22 | Prompt nguyên văn. Không sửa, kể cả một dấu cách |
| `mini_du_an/` | M12, M13 | Ba file migration tự viết, để kiểm tra bộ nạp và bộ sinh |

Khi chép vào kho mã: `40_nguon.csv`, `nguon_mo_rong.csv`, `cap.csv`, `bo_de_sha256.txt` vào `wgbench/`; `prompt/` vào `harness/wg/prompts/`; `mini_du_an/` vào `harness/tests/fixtures/`. Không để trình soạn thảo đổi dấu xuống dòng của các file này (đặt `* -text` cho chúng trong `.gitattributes`): đổi một byte là sai mã SHA-256.

Cột của `40_nguon.csv`: `ma_ho` là tên thư mục họ thử; `bang` là bảng mà mục R ghi vào; `ten_doi_tuong` là tên ràng buộc, trigger, hoặc bảng được phát.
