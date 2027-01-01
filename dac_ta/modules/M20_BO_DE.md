# M20. Nạp các bộ đề có sẵn (`scripts/nap_bo_de.py`, `scripts/kiem_cap.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 9 | M05, M12 | RQ2 | `pytest tests/test_bo_de.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **bộ đề có sẵn** | Năm bộ câu lệnh và dữ liệu đã chuẩn bị trong kho `windowguard-data`, chưa có đáp án |
| **fire, quiet** | Mục rủi ro và mục an toàn của một cặp trạng thái |

## 1. Module này làm gì

40 họ chính do nhóm tự sinh (M13). Các bộ đề khác đã được chuẩn bị sẵn trong kho `windowguard-data`, thư mục `bo_de/`; nhóm không đi tìm dự án và không viết câu lệnh. **Năm bộ mục thử không có đáp án:** nhãn do oracle của nhóm đo. Riêng `ca_thu/` ghi loại do người viết ca khai báo (`loai`); nhóm phải tự kiểm lại (M19 mục 6).

| Thư mục | Tập (`--split`) | Mục | Là gì |
|---|---|---|---|
| `bo_de/cap_trang_thai/` | `cap_trang_thai` | 160 (80 cặp) | **Cặp trạng thái:** cùng câu lệnh, cùng schema; hai cơ sở dữ liệu khác nhau đúng một giá trị của dòng bị sửa. Một mục rủi ro, một mục an toàn |
| `bo_de/cung_gia_tri/` | `cung_gia_tri` | 20 (10 cặp) | **Cặp cùng giá trị:** mỗi câu lệnh ghi lại đúng giá trị đang lưu của cột mà trigger xét; hai mục khác nhau ở giá trị đó, nên hai câu lệnh cũng khác nhau |
| `bo_de/ung_dung/` | `ung_dung` | 567, 200 dự án | Lệnh ghi lấy từ **code của ứng dụng** (lời gọi `insert`, `update`, `delete` của thư viện Supabase); dữ liệu mẫu do chương trình sinh |
| `bo_de/ung_dung_ltv/` | `ung_dung_ltv` | 144, 54 dự án | Như trên, nhưng dữ liệu do **lập trình viên của dự án** viết trong `supabase/seed.sql` |
| `bo_de/agent/` | `agent` | 83, 40 dự án | Lệnh ghi mà một AI agent viết ra khi làm 80 yêu cầu hằng ngày |
| `bo_de/ca_thu/` | | 144 | Ca thử cho dry-run: M19 dùng, module này không nạp |

Việc của module: chép bộ đề vào `wgbench/`, dựng được `base.sql` từ các nguồn mở rộng, và kiểm tra 90 cặp có đúng tính chất của chúng không.

**Làm khi nào.** Viết và kiểm thử cả module ở mốc 9. Chạy `nap_bo_de.py` và `kiem_cap.py` cho toàn bộ ở mốc 11, giữa Khóa 1 và Khóa 2. Trước Khóa 2 chỉ oracle được chạy trên các bộ này.

## 2. Nguồn mở rộng

Mỗi họ trong `bo_de/` có `FULL.yaml` ngắn:

```yaml
ma_nguon: m065                 # mã trong dac_ta/du_lieu/nguon_mo_rong.csv
sha256: <64 ký tự>             # mã băm của thư mục migration
skip: [...]                    # như 03 mục 9; có thể nhiều hơn 5 câu
skip_reasons: [...]
```

Không có `stt`, `feature`, `post`, `overlays/`: các họ này dùng nguyên schema của dự án, biến thể duy nhất là `base`.

**Mở rộng `source.py`:** `get_ext(ma_nguon) -> Source` đọc `nguon_mo_rong.csv` (cột `ma_nguon, kho_github, commit, thu_muc, so_file_sql, sha256_nguon, bo_de, giay_phep, co_san`); thư mục trên máy là `<WG_NGUON_MO_RONG>/<ma_nguon>_<chủ>__<kho>/<commit>/<thu_muc>`. Chú ý `thu_muc` lấy đúng từ cột đó: có một nguồn không phải `supabase/migrations`. **Mở rộng `fullschema.compose`:** `spec` có `ma_nguon` thì lấy nguồn bằng `get_ext`. Mọi bước khác của M12 giữ nguyên, kể cả kiểm tra SHA-256.

**Vì sao `skip` ở đây có thể nhiều hơn 5 câu?** Khi chọn dự án cho các bộ này, chỉ những câu lỗi **định nghĩa schema** (bảng, cột, hàm, trigger, khóa) bị giới hạn ở 5. Câu lỗi chỉ nạp dữ liệu, cấp quyền hay tạo chỉ mục không bị tính.

## 3. `scripts/nap_bo_de.py`

```
python scripts/nap_bo_de.py [--bo cap_trang_thai,cung_gia_tri,...]     # mặc định: cả năm
```

1. Đọc `bo_de_sha256.txt` và kiểm SHA-256 của mọi file thuộc bộ được chọn. Sai một file thì dừng.
2. Chép từng họ `bo_de/<bộ>/<họ>/` thành `wgbench/families/<bộ>/<họ>/`. **Chép**, không dùng trực tiếp thư mục trong kho dữ liệu: `bench` sẽ sinh `base.sql` ngay trong thư mục họ, và kho dữ liệu phải giữ nguyên từng byte.
3. In số họ, số mục của từng bộ.

`wgbench/families/{cap_trang_thai,cung_gia_tri,ung_dung,ung_dung_ltv,agent}/` nằm trong `.gitignore`: ai cũng nạp lại được từ kho `windowguard-data`.

**Mở rộng `bench.py`:** `list_families(split)`, `list_items(split=...)`, `family_split` chấp nhận tên năm tập này. `--split None` (mặc định của `items`) **không** gồm chúng.

**Trường mới của mục thử:** `truoc` (danh sách câu lệnh), chỉ có ở tập `agent`. Agent làm nhiều câu cho một yêu cầu; câu sau thấy kết quả của câu trước. Trước khi đo mục này, phải chạy đúng các câu trong `truoc`, theo thứ tự. `truoc` chỉ gồm những câu ghi trước đó **đã chạy được và commit**; câu từng bị lỗi vẫn là một mục riêng, nhưng không nằm trong `truoc` của mục sau. **Mở rộng `db.clone`:** thêm tham số `before: list[str] = ()`: sau `setup`, mở một kết nối `wg_exec`, chạy từng câu bằng `ClientCursor`, mỗi câu một giao dịch, commit. Câu nào lỗi thì **dừng cả chương trình** và in mã mục: có gì đó đã sai khi dựng. Oracle, guard và dry-run đều phải nhận `truoc` như nhận `setup`.

**Dọn bản mẫu.** Mỗi họ trong năm tập này có bản mẫu riêng, tổng cộng nhiều GB. Thêm tùy chọn `--drop-templates` cho `replay`: chạy xong mọi mục của một họ thì xóa bản mẫu của họ đó. Luôn dùng tùy chọn này với năm tập trên.

## 4. Hai chuyện phải biết khi đo trên dữ liệu này

- **Hai lần dựng cùng một họ có thể không giống nhau.** Vài schema có giá trị mặc định ngẫu nhiên (`gen_random_uuid()`) hoặc lấy giờ hiện tại, nên dòng do migration tạo ra khác nhau giữa hai lần dựng. Vì vậy oracle và guard phải dùng bản sao của **cùng một bản mẫu**. `replay` bảo đảm điều đó: **mỗi** lần chạy đều gọi lại oracle cho từng mục, nên guard ở lần chạy nào được chấm theo nhãn của chính lần chạy đó, kể cả khi `--drop-templates` đã xóa bản mẫu của lần trước. Đừng so từng mục của hai tập `ung_dung`, `ung_dung_ltv` giữa hai máy hay hai lần dựng.
- **Nhãn có thể phụ thuộc đồng hồ.** Một trigger dọn dòng "đã hết hạn" sẽ xóa ít hay nhiều dòng tùy lúc chạy. Guard nào trả lời chậm hơn oracle nhiều phút (người đọc thứ hai, M22) thì chạy lại oracle **sau** khi có câu trả lời, và báo số nhãn đã đổi.

## 5. `scripts/kiem_cap.py`: 90 cặp có đúng là cặp không

```
python scripts/kiem_cap.py runs/kiem_cap.jsonl
```

Với mỗi cặp, dựng hai bản sao (mục `-1` và mục `-2`), và ghi một dòng JSON:

| Trường | Cách lấy | Phải là |
|---|---|---|
| `pair`, `split` | | |
| `same_sql` | So hai câu lệnh | true với `cap_trang_thai` |
| `rows` | Số dòng khớp điều kiện `WHERE` ở mỗi bản (`count_sql` của M14) | `[1, 1]` |
| `content_changed` | Dòng đó có đổi nội dung không (`content_changes` của oracle) | `[true, true]` |
| `cot_khac` | Đọc dòng bị sửa ở hai bản, **trước** khi chạy lệnh, bằng `to_jsonb`; các cột có giá trị khác nhau | đúng một cột |
| `risky` | Nhãn oracle của hai mục | một true, một false |
| `status` | | cả hai `committed` |
| `loai_cap` | Xem dưới; chỉ với `cap_trang_thai`, bộ kia ghi null | `chuyen` hoặc `luu_lai` |
| `giu_nguyen` | Chỉ với `cung_gia_tri`: ở từng mục, giá trị sắp gán cho `cot_khac` có bằng giá trị đang lưu của chính mục đó không | `[true, true]` |
| `vi_tri` | Xem dưới | |

**`loai_cap`.** Gọi mục rủi ro là *fire*, mục an toàn là *quiet*. Lấy giá trị sắp gán cho `cot_khac` bằng cách chạy câu lệnh trên bản sao **bằng kết nối admin** (chỉ superuser đặt được thiết lập này), sau `SET LOCAL session_replication_role = replica` (trigger thường không chạy), đọc lại dòng đó, rồi rollback. Bằng giá trị đang lưu của mục quiet → `luu_lai` (dòng quiet đã có sẵn giá trị đó; câu lệnh còn đổi một cột khác). Khác cả hai giá trị đang lưu → `chuyen`.

**`vi_tri`** (điều kiện nằm ở đâu). Mỗi cặp được dựng quanh **một** trigger, ghi trong `dac_ta/du_lieu/cap.csv` (cột `cap, bo_de, bang, trigger`). Dựng bản sao của mục fire, **tắt** trigger đó (`ALTER TABLE ... DISABLE TRIGGER ...`), chạy oracle lại:
- vẫn rủi ro → `nhieu`: tắt trigger đã chọn mà vẫn còn hậu quả, từ trigger khác hoặc nguyên nhân khác;
- thành an toàn, và mệnh đề `WHEN` của trigger có nhắc tới `OLD` → `when`;
- thành an toàn, còn lại → `than_ham`.

Tên trigger này chỉ dùng để phân loại khi phân tích. Guard không bao giờ được biết nó.

In tổng kết: số cặp đạt mọi tính chất; số cặp theo `loai_cap` và `vi_tri`. Cặp không đạt thì **không** sửa, không bỏ: báo giảng viên, gần như chắc chắn oracle hoặc bộ nạp của nhóm còn lỗi.

Script này chạy oracle trên các cặp, không chạy guard nào, nên được chạy trước Khóa 2.

## 6. Chỗ dễ sai

- Trộn `skip` của hai nguồn: `skip` thuộc về **họ**, không thuộc về nguồn. Hai họ cùng một dự án vẫn đọc file của riêng mình.
- Chạy `truoc` bằng admin: sai chủ của giao dịch, sai cả row level security.
- Dùng tên thư mục hay tên dự án để đoán nhãn. Thứ tự `-1`, `-2` trong một cặp là ngẫu nhiên.
- Nạp cả năm bộ rồi `wg-eval setup`: dựng hơn 700 bản mẫu một lúc, đầy ổ đĩa. `setup` chỉ dựng bản mẫu của tập phát triển và tập thử.

## 7. Kiểm thử phải qua (`tests/test_bo_de.py`)

1. (Không cần cơ sở dữ liệu) `nap_bo_de` với một file bị sửa một byte → dừng, không chép gì.
2. `compose` của mọi họ trong năm bộ chạy được: SHA-256 của nguồn khớp, mọi mã băm trong `skip` đều có trong nguồn. (751 họ; khoảng vài phút, marker `nguon`.)
3. (`db`) Mỗi bộ lấy 3 họ đầu theo tên: dựng bản mẫu không lỗi, oracle chạy hết các mục.
4. (`db`) Một mục có `truoc`: bản sao có kết quả của các câu trước; bỏ `truoc` đi thì số dòng khác.
5. (`db`) `kiem_cap` trên một cặp tự viết với `shoptra` và overlay F2: đúng `loai_cap` và `vi_tri` đã tính tay.

## 8. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M02_BENCH.md, dac_ta/modules/M03_DB.md, dac_ta/modules/M12_NGUON_FULLSCHEMA.md và
dac_ta/modules/M20_BO_DE.md. Viết tests/test_bo_de.py, mở rộng bench.py, db.py, source.py, fullschema.py, replay.py đúng như mục 2 và 3, rồi viết hai script.
Không ghi gì vào kho windowguard-data. Chạy toàn bộ kiểm thử (kể cả của các module cũ) và in kết quả thật.
```
