# 02. Kế hoạch theo từng mốc

Mỗi mốc có: làm module nào, xong thì phải có gì, và **điều kiện qua mốc**: một lệnh chạy được và kết quả phải thấy. Chưa qua mốc này thì chưa làm mốc sau. Riêng những việc ghi "song song được" thì chia cho nhiều bạn cùng làm.

## Sơ đồ phụ thuộc

```
VÒNG 1: bộ chính (40 dự án)
Mốc 0  Môi trường (M00, M01)
  │
Mốc 1  Kho dữ liệu, cơ sở dữ liệu (M02, M03)
  │
Mốc 2  Máy nhận HTTP, oracle (M04, M05)          ← oracle phải đúng trước mọi thứ khác
  │
  ├── Mốc 3  Bao đóng, guard đơn giản (M06, M07) ── Mốc 4  Dry-run, điều phối, đóng gói (M08, M10, M11)
  │                                                      │
  └── Mốc 5  Bộ nạp, bộ sinh họ thử, trên dự án mini (M12, M13)      (song song với mốc 3, 4)
                                                         │
                                          Mốc 6  Guard LLM (M09)
                                                         │
                                          Mốc 7  Các luật có đọc dữ liệu, bước kiểm tra kỹ hơn, phân tích, diễn tập
                                                 (M14 → M17 → M18;  M19;  M15, M16;  M20 mục 2 và 3)     (bốn nhánh song song được)
                                                         │
                                          Mốc 8  KHÓA 1 → dựng 40 họ → KHÓA 2
                                                         │
                                          Mốc 9  Lần chạy chính, phân tích, đóng băng vòng 1
                                                         │
                                          Mốc 10 Khám phá trên bộ chính; module của vòng 2 (M20, M21, M22, M23); KHÓA 3
VÒNG 2: các bộ đề có sẵn                                 │
                                          Mốc 11 Cặp trạng thái, phân tích, đóng băng vòng 2
                                                         │
                                          Mốc 12 Cặp cùng giá trị, lệnh của ứng dụng, lệnh của agent
                                                         │
                                          Mốc 13 Ca thử, rò rỉ, cách ly
                                                         │
                                          Mốc 14 Kiểm tra độc lập, viết báo cáo
```

**Vì sao M20 mục 2 và 3 nằm ở mốc 7?** Phần đó sửa các file của module cũ (`source.py`, `fullschema.py`, `bench.py`, `db.py`, `replay.py`, `cli.py`). Khóa 1 và Khóa 2 khóa chính các file đó, nên phải sửa xong **trước** Khóa 1. Những phần còn lại của M20 tới M23 là file mới, viết song song được từ mốc 7, miễn là chưa chạy guard nào trên các bộ đề có sẵn. Nhóm đông người nên làm vậy, để mốc 10 chỉ còn kiểm tra và khóa.

## Bảng các mốc

| Mốc | Làm | Xong thì có | Điều kiện qua mốc |
|---|---|---|---|
| 0 | Lấy dữ liệu (00 mục 7); M00, M01 | Kho `windowguard-data` trên máy mỗi bạn; hai cụm PostgreSQL chạy được; `policy.py`, `sqlinfo.py` | `python3 kiem_tra_nguon.py` in 40/40, 314/314, 2620/2620 trên máy **mọi** bạn; `pytest tests/test_env.py tests/test_policy.py tests/test_sqlinfo.py` đạt hết trên cụm phát triển |
| 1 | M02, M03 | Bốn schema phát triển, 28 overlay, 4 mục vàng; `bench.py`, `db.py` | `pytest tests/test_bench.py tests/test_db.py` đạt; không còn cơ sở dữ liệu `wgr_%` sau khi chạy |
| 2 | M04, M05 | `sink.py`, `oracle.py` | Mọi kiểm thử của M04, M05 đạt: 28 probe ra đúng hậu quả, 4 mục vàng đúng nhãn, 15 trường hợp khó đúng |
| 3 | M06, M07 | `closure.py`, `guards.py` | Kiểm thử M06, M07 đạt |
| 4 | M08, M10, M11 | `dryrun.py` (mức 1), `replay.py`, `scripts/so_sanh.py`, `bundle.py`, `cli.py` | `wg-eval check --expect-pg-net emulated` → PASS; `wg-eval check --expect-pg-net extension` trên Docker → PASS; `wg-eval replay --no-items --probes --guards raw_sql,denylist,explain,catalog_rule,dryrun` chạy trên **cả hai** cụm: trên mỗi cụm, `dryrun` cùng nhãn với oracle ở mọi cell đo được; giữa hai cụm, nhãn của oracle giống nhau ở mọi probe |
| 5 | M12, M13 | `source.py`, `fullschema.py`, `familygen.py`; sáu họ mini trong `wgbench/families/dev/` | Sáu họ mini khớp mã SHA-256 và câu lệnh trong M13 mục 10; `wg-eval source verify` đọc `WG_NGUON` và ra đúng 40/40. **Chưa** sinh họ thử từ 40 nguồn ở mốc này |
| 6 | M09 | `llm.py` với `stub`; rồi thử model thật trên 4 mục vàng | Kiểm thử M09 đạt; một bạn đã đọc từng câu trả lời của model thật; sổ chi phí đúng |
| 7 | M14, M17, M18, M19, M15, M16; M20 mục 2 và 3 | `datarule.py`, `whenrule.py`, `bodyrule.py`; `admission.py` và dry-run ba mức; `analyze.py`; `check_publications.py`; `scripts/khoa.py` (E3 mục 3); `nap_bo_de.py` và phần mở rộng của các module cũ; `docker/ro_ri.yml` (M21 mục 2.2) | Kiểm thử của mọi module đạt, kể cả 150 thân hàm ngẫu nhiên của M18, ca thử bộ 1 của M19 (trên cụm Docker) và kiểm thử 1 đến 4 của M20 (chỉ dùng oracle). Mốc 4 chạy lại với `dryrun` mức 3 vẫn đạt. Diễn tập (E2 mục 2) chạy từ đầu tới bảng số liệu trên sáu họ mini mà không sửa tay chỗ nào; `khoa.py tao` và `kiem` đã chạy thử trên một nhánh Git nháp rồi xóa nhánh đó |
| 8 | E3 | `KHOA_1.json` → 40 họ thử → `KHOA_2.json` | `build_test_families.py` xử lý đủ 40 nguồn: mỗi nguồn có một dòng nhận hoặc loại kèm lý do; mọi mục được giữ đều đúng nhãn; cả hai file khóa đã commit. Số họ nhận được có thể ít hơn 40, không được tìm nguồn khác thay vào |
| 9 | E2 mục 3 đến 5 | File zip của Bước A, B, C; `analysis/out/test-main/` | Hai bạn tính độc lập ra cùng số; kết quả đã commit |
| 10 | E2 mục 6; M20 mục 5; M21, M22, M23; E2 mục 7.1 | Bảng khám phá của bộ chính; năm bộ đề đã nạp; `kiem_cap.jsonl`; `docs/DANG_KY_TRUOC_2.md`; `KHOA_3.json` | Kiểm thử M20 đến M23 đạt, kể cả đối chứng âm của M21; 90/90 cặp đạt mọi tính chất; Khóa 3 đã commit và gửi giảng viên |
| 11 | E2 mục 7.2 | Kết quả vòng 2, H5, H6 | Hai bạn tính độc lập ra cùng `d`, `b`, `c`; kết quả đã commit |
| 12 | E2 mục 8 | Kết quả trên bốn bộ còn lại; câu trả lời của người đọc thứ hai | Mọi mục của mỗi bộ có đáp án và đủ dòng của các guard không dùng AI; câu trả lời của người đọc được commit trước khi ghép với nhãn |
| 13 | E2 mục 9 | Bảng 4; kết luận rò rỉ; số liệu bản cách ly | Cả 144 ca thử qua được `kiem_ca_thu.py`; không phép đo nào chạy ngoài Docker; hộp đã xóa |
| 14 | E3 mục 5 | Báo cáo | Danh sách kiểm ở E3 mục 5 đạt hết |

**Nếu thiếu thời gian hoặc ngân sách,** dừng ở ranh giới giữa hai mốc và báo cáo đúng tới đó. Thứ tự ưu tiên: mốc 9 (RQ1), mốc 11 (RQ2), mốc 13 (RQ3), rồi mốc 12.

## Chia việc gợi ý cho nhóm 4 bạn

| Bạn | Mốc 0 đến 4 | Mốc 5 đến 7 | Mốc 8, 9 | Từ mốc 10 |
|---|---|---|---|---|
| A | M00, M03, M11 | M12, M16 | Vận hành: chạy, giữ file zip, nhật ký sai lệch | M20, M21; vận hành |
| B | M04, M05 | M13, M19 | Dựng 40 họ, kiểm nhãn | Kiểm 90 cặp; ca thử |
| C | M06, M07 | M09, M17 | Chạy phần LLM, theo dõi chi phí | M22; chạy phần LLM |
| D | M01, M02, M08 | M15, M14, M18 | Phân tích; bạn B tính lại độc lập | M23; bạn C tính lại độc lập |

M10 do C và D làm chung. Mỗi module phải có **một bạn khác** đọc lại code trước khi gộp vào nhánh chính.

Người viết oracle (B) và người viết dry-run (D) nên là hai người khác nhau: hai module này kiểm tra chéo nhau. Người viết `admission.py` (B) **không** được mở ca thử bộ 2 và 3 trước Khóa 3.

## Quy tắc khi bị kẹt

1. Đọc lại mục "Chỗ dễ sai" của module.
2. Thu nhỏ lỗi: chạy oracle hoặc guard trên **một** câu lệnh: `wg-eval oracle --schema shoptra --variant base --sql "..."`.
3. Đưa cho AI: đoạn đặc tả liên quan, câu lệnh, kết quả thật, kết quả mong đợi. Hỏi nguyên nhân **trước** khi hỏi cách sửa.
4. Vẫn kẹt: gửi file zip của `wg-eval bundle` cùng một câu mô tả.

## Những điều kiện dừng, phải báo giảng viên

- Mốc 2: một probe không ra đúng hậu quả, và nhóm tin rằng schema đúng.
- Mốc 4: nhãn của oracle ở hai môi trường khác nhau.
- Mốc 5: một nguồn sai mã SHA-256, hoặc nạp lỗi hơn 5 câu dù đã cài đủ extension.
- Mốc 6, 11, 12: chi phí ước tính vượt ngân sách trong file cấu hình.
- Mốc 8: có họ bị loại (kiểm lại xem do dự án hay do công cụ của nhóm).
- Mốc 10: một cặp không đạt tính chất của nó.
- Mốc 13: có một lần `lot` khi kiểm rò rỉ.
- Sau Khóa 1: bất kỳ lỗi nào trong guard, oracle hay `analyze.py`.
