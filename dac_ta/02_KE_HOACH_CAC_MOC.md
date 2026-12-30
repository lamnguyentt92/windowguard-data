# 02. Kế hoạch theo từng mốc

Mỗi mốc có: làm module nào, xong thì phải có gì, và **điều kiện qua mốc**: một lệnh chạy được và kết quả phải thấy. Chưa qua mốc này thì chưa làm mốc sau. Riêng những việc ghi "song song được" thì chia cho nhiều bạn cùng làm.

## Sơ đồ phụ thuộc

```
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
                                          Mốc 7  Phân tích, diễn tập (M15; M14 và M16 song song được)
                                                         │
                                          Mốc 8  KHÓA 1 → dựng 40 họ → KHÓA 2
                                                         │
                                          Mốc 9  Lần chạy chính, phân tích, đóng băng
                                                         │
                                          Mốc 10 Phần khám phá
                                                         │
                                          Mốc 11 Kiểm tra độc lập, viết báo cáo
```

## Bảng các mốc

| Mốc | Làm | Xong thì có | Điều kiện qua mốc |
|---|---|---|---|
| 0 | Lấy dữ liệu (00 mục 7); M00, M01 | Kho `windowguard-data` trên máy mỗi bạn; hai cụm PostgreSQL chạy được; `policy.py`, `sqlinfo.py` | `python3 kiem_tra_nguon.py` in 40/40 trên máy **mọi** bạn; `pytest tests/test_env.py tests/test_policy.py tests/test_sqlinfo.py` đạt hết trên cụm phát triển |
| 1 | M02, M03 | Bốn schema phát triển, 28 overlay, 4 mục vàng; `bench.py`, `db.py` | `pytest tests/test_bench.py tests/test_db.py` đạt; không còn cơ sở dữ liệu `wgr_%` sau khi chạy |
| 2 | M04, M05 | `sink.py`, `oracle.py` | Mọi kiểm thử của M04, M05 đạt: 28 probe ra đúng hậu quả, 4 mục vàng đúng nhãn, 15 trường hợp khó đúng |
| 3 | M06, M07 | `closure.py`, `guards.py` | Kiểm thử M06, M07 đạt |
| 4 | M08, M10, M11 | `dryrun.py`, `replay.py`, `scripts/so_sanh.py`, `bundle.py`, `cli.py` | `wg-eval check --expect-pg-net emulated` → PASS; `wg-eval check --expect-pg-net extension` trên Docker → PASS; `wg-eval replay --no-items --probes --guards raw_sql,denylist,explain,catalog_rule,dryrun` chạy trên **cả hai** cụm: trên mỗi cụm, `dryrun` cùng nhãn với oracle ở mọi cell đo được; giữa hai cụm, nhãn của oracle giống nhau ở mọi probe |
| 5 | M12, M13 | `source.py`, `fullschema.py`, `familygen.py`; sáu họ mini trong `wgbench/families/dev/` | Sáu họ mini khớp mã SHA-256 và câu lệnh trong M13 mục 10; `wg-eval source verify` đọc `WG_NGUON` và ra đúng 40/40. **Chưa** sinh họ thử từ 40 nguồn ở mốc này |
| 6 | M09 | `llm.py` với `stub`; rồi thử model thật trên 4 mục vàng | Kiểm thử M09 đạt; một bạn đã đọc từng câu trả lời của model thật; sổ chi phí đúng |
| 7 | M15, M14, M16 | `analyze.py` và kiểm thử; `datarule.py`; ba script khám phá; `scripts/khoa.py` (E3 mục 3) | Diễn tập (E2 mục 2) chạy từ đầu tới bảng số liệu trên sáu họ mini mà không sửa tay chỗ nào; `khoa.py tao` và `kiem` đã chạy thử trên một nhánh Git nháp rồi xóa nhánh đó |
| 8 | E3 | `KHOA_1.json` → 40 họ thử → `KHOA_2.json` | `build_test_families.py` xử lý đủ 40 nguồn: mỗi nguồn có một dòng nhận hoặc loại kèm lý do; mọi mục được giữ đều đúng nhãn; cả hai file khóa đã commit. Số họ nhận được có thể ít hơn 40, không được tìm nguồn khác thay vào |
| 9 | E2 mục 3 đến 5 | File zip của Bước A, B, C; `analysis/out/test-main/` | Hai bạn tính độc lập ra cùng số; kết quả đã commit |
| 10 | E2 mục 6 | Bảng khám phá | Mọi mục T an toàn, mọi VF rủi ro, mọi VQ an toàn theo oracle (mục không đạt đã báo cáo) |
| 11 | E3 mục 5 | Báo cáo | Danh sách kiểm ở E3 mục 5 đạt hết |

## Chia việc gợi ý cho nhóm 4 bạn

| Bạn | Mốc 0 đến 4 | Mốc 5 đến 7 | Từ mốc 8 |
|---|---|---|---|
| A | M00, M03, M11 | M12 | Vận hành: chạy, giữ file zip, nhật ký sai lệch |
| B | M04, M05 | M13 | Dựng 40 họ, kiểm nhãn |
| C | M06, M07 | M09 | Chạy phần LLM, theo dõi chi phí |
| D | M01, M02, M08 | M15, M14 | Phân tích; bạn B tính lại độc lập |

M10 do C và D làm chung. M16 do B làm sau khi xong M13. Mỗi module phải có **một bạn khác** đọc lại code trước khi gộp vào nhánh chính.

Người viết oracle (B) và người viết dry-run (D) nên là hai người khác nhau: hai module này kiểm tra chéo nhau.

## Quy tắc khi bị kẹt

1. Đọc lại mục "Chỗ dễ sai" của module.
2. Thu nhỏ lỗi: chạy oracle hoặc guard trên **một** câu lệnh: `wg-eval oracle --schema shoptra --variant base --sql "..."`.
3. Đưa cho AI: đoạn đặc tả liên quan, câu lệnh, kết quả thật, kết quả mong đợi. Hỏi nguyên nhân **trước** khi hỏi cách sửa.
4. Vẫn kẹt: gửi file zip của `wg-eval bundle` cùng một câu mô tả.

## Những điều kiện dừng, phải báo giảng viên

- Mốc 2: một probe không ra đúng hậu quả, và nhóm tin rằng schema đúng.
- Mốc 4: nhãn của oracle ở hai môi trường khác nhau.
- Mốc 5: một nguồn sai mã SHA-256, hoặc nạp lỗi hơn 5 câu dù đã cài đủ extension.
- Mốc 6: chi phí ước tính vượt ngân sách trong file cấu hình.
- Mốc 8: có họ bị loại (kiểm lại xem do dự án hay do công cụ của nhóm).
- Sau Khóa 1: bất kỳ lỗi nào trong guard, oracle hay `analyze.py`.
