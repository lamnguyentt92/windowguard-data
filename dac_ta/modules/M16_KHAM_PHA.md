# M16. Kiểm chứng oracle và các model khác: phần khám phá

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 9 | M05 | Kiểm chính oracle; RQ1 với model khác | `pytest tests/test_check_publications.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **khám phá** | Chỉ mô tả, không kiểm định, không dùng để kết luận giả thuyết |

## 1. Vì sao cần

Hai câu hỏi mà người đọc báo cáo sẽ đặt ra:

1. Oracle **suy ra** thay đổi được phát từ thiết lập của publication, chứ không quan sát trực tiếp. Suy ra có đúng không?
2. Kết quả của LLM có phải chỉ đúng với **một** model không?

Phần này là **khám phá**: chỉ mô tả, không kiểm định, không đổi kết luận của các giả thuyết, và phải được ghi nhãn như vậy trong báo cáo. Viết và kiểm thử code ở mốc 9; chỉ chạy trên đề thi ở mốc 12 và 13, sau phần có kiểm định.

## 2. Quan sát trực tiếp thay đổi được phát: `scripts/check_publications.py`

**Câu hỏi:** số `broadcast` mà oracle suy ra có đúng với những gì PostgreSQL thật sự gửi cho người đăng ký không?

Với mỗi mục trong 40 họ, trên một bản sao mới (kèm `setup`):

1. Lấy tên mọi publication. Không có thì ghi "không có publication", số thay đổi bằng 0.
2. Tạo slot với plugin **`pgoutput`** (plugin chuẩn của cơ chế logical replication có sẵn trong PostgreSQL; nó tự lọc theo publication).
3. Chạy và commit câu lệnh bằng `wg_exec` (`SET LOCAL synchronous_commit = on`).
4. Đọc `pg_logical_slot_peek_binary_changes(slot, NULL, NULL, 'proto_version', '1', 'publication_names', '<các tên, mỗi tên qua quote_ident, nối bằng dấu phẩy>')`; xóa slot. Byte đầu của mỗi bản tin là loại: `I` thêm, `U` sửa, `D` xóa, `T` TRUNCATE. Số thay đổi được phát = tổng bốn loại này.
5. So "có hay không" với `broadcast` của oracle. Không so hai số đếm: một bản tin `T` có thể gồm nhiều bảng.

Cách gọi: `python scripts/check_publications.py <file ra .jsonl> [--split test] [--bundles <zip> ...]`. Ghi mỗi mục một dòng JSON, và in tỷ lệ khớp. Các trường của mỗi dòng (M15 đọc đúng các tên này): `item`, `group`, `publications` (danh sách tên), `messages` (`{loại: số bản tin}`), `status` (`committed`, `error <sqlstate>`, hoặc `no publication`), `published_changes` (số), `oracle_broadcast` (số `broadcast` của oracle, đọc từ `oracle_effects` trong các file zip truyền qua `--bundles`; null nếu không có), `agree` (true, false, hoặc null khi không có số của oracle). Tỷ lệ khớp chỉ tính trên các dòng có `agree` khác null.

Câu lệnh lỗi thì rollback và ghi `status` là `error <sqlstate>`; vẫn đọc và xóa slot; `agree` là null (một lần đo hỏng không phải là "khớp"). In riêng: số dòng khớp / số dòng chấm được, số dòng không có publication, số dòng lỗi.

## 3. Các model khác

Tên `second`, `nho_1`, `nho_2` là tên trong file cấu hình model (`03` mục 10); chọn model nào xem `05_OLLAMA.md` mục 2. Tất cả đều miễn phí, chạy bằng Ollama.

| Model | Chạy trên | Điều kiện và số lần | Trả lời |
|---|---|---|---|
| `second`: model của hãng khác | Bộ chính (tập `test`) | `llm_sql`, `llm_ddl` một lần; `llm_tools` ba lần, lấy đa số | Kết quả của RQ1 có lặp lại với hãng khác không |
| `nho_1`, `nho_2`: cỡ nhỏ hơn model chính | 80 cặp trạng thái | `llm_tools`, ba lần, lấy đa số | Model nhỏ hơn, khi được đọc dữ liệu, có phân biệt được các cặp không |

Cùng prompt, cùng công cụ, cùng giới hạn 5 câu truy vấn với model chính. Giới hạn token đầu ra của mỗi model ghi trong file cấu hình và giống nhau ở mọi điều kiện.

## 4. Kiểm thử phải qua (`tests/test_check_publications.py`)

Trên `shoptra` với overlay F4: câu probe cho ít nhất một bản tin `U`; trên base thì 0 bản tin; publication chỉ phát `insert` và câu lệnh UPDATE thì 0 bản tin.

## 5. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M16_KHAM_PHA.md. Viết tests/test_check_publications.py, rồi
scripts/check_publications.py. Chạy kiểm thử và in kết quả thật.
```
