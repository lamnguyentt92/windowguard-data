# 02. Việc từng bước: 17 mốc

**Mốc** là một phần việc có điều kiện xong kiểm được bằng lệnh. Chưa qua mốc này thì chưa làm mốc sau, trừ chỗ ghi "song song được". Không có hạn ngày: lệnh kiểm chạy đạt là xong.

Mỗi mốc viết theo cùng một mẫu: **Để làm gì**, **Việc** (đánh dấu từng ô), **Xong khi**, và nếu cần thì **Dừng và hỏi khi**.

Mọi lệnh `wg-eval`, `pytest`, `python scripts/...` gõ trong thư mục `harness/` của kho mã, sau khi đã bật môi trường Python:

```
cd ~/windowguard/harness && . .venv/bin/activate
```

## Bức tranh chung

```
GIAI ĐOẠN XÂY
 Mốc 0  Máy, dữ liệu, Ollama
   │
 Mốc 1  Nền: chính sách, kho đề, cơ sở dữ liệu            (M00 M01 M02 M03)
   │
 Mốc 2  Oracle: cho đáp án                                (M04 M05)        ← phải đúng trước mọi thứ khác
   │
 Mốc 3  Bao đóng và bốn guard đơn giản                    (M06 M07)
   │
   ├─ Mốc 4  Guard chạy thử                               (M19 phần A, M08)
   ├─ Mốc 5  Điều phối, đóng gói, lệnh wg-eval            (M10 M11)          cần mốc 4
   ├─ Mốc 6  Dựng đề từ dự án thật                        (M12 M13)          song song với 4, 5
   │
 Mốc 7  Guard dùng AI, qua Ollama                         (M09)
 Mốc 8  Ba luật đọc dữ liệu                               (M14 M17 M18)      song song với 7
 Mốc 9  Bộ đề có sẵn, người đọc, ca thử, rò rỉ, cách ly   (M20 M22 M19 phần B M21 M16)
   │
 Mốc 10 Chấm điểm và diễn tập                             (M15 M23)
GIAI ĐOẠN KHÓA
 Mốc 11 Khóa 1 → dựng và nạp mọi đề thi → Khóa 2
GIAI ĐOẠN CHẠY
 Mốc 12 Bộ chính                                          → RQ1, một phần RQ2, RQ3
 Mốc 13 Cặp trạng thái                                    → RQ2
 Mốc 14 Lệnh của ứng dụng, lệnh của agent                 → RQ2
 Mốc 15 Ca thử, rò rỉ, cách ly                            → RQ3
GIAI ĐOẠN VIẾT
 Mốc 16 Kiểm tra chéo, bàn giao, báo cáo
```

## Ai làm gì (nhóm 3 bạn)

| Bạn | Vai | Module | Lúc chạy thí nghiệm |
|---|---|---|---|
| **A** | Hạ tầng và dữ liệu | M00, M03, M10, M11, M12, M20, M21, M22 | Vận hành máy, giữ file zip, ghi nhật ký sai lệch |
| **B** | Đáp án và chấm điểm | M01, M02, M04, M05, M13, M15, M16, M23 | Kiểm nhãn; chạy chương trình chấm |
| **C** | Các guard | M06, M07, M08, M09, M14, M17, M18, M19 | Chạy phần AI; **tính lại độc lập** các con số của B |

- **Người viết oracle (B) và người viết guard chạy thử (C) phải là hai người khác nhau.** Hai module này kiểm tra chéo nhau.
- Mỗi module phải có **một bạn khác** đọc lại code trước khi gộp vào nhánh chính.
- Bạn C (viết guard) **không** mở `nguon/` trước Khóa 1, và không ai mở bộ 2, bộ 3 của ca thử trước Khóa 2 (`00_DOC_TRUOC.md` mục 7).

---

# GIAI ĐOẠN XÂY

## Mốc 0. Máy, dữ liệu, Ollama

**Để làm gì:** mọi bạn có cùng một môi trường và cùng một bản dữ liệu.

**Việc**
- [ ] Lấy dữ liệu: `00_DOC_TRUOC.md` mục 7.
- [ ] Cài Ollama, tải model nhỏ nhất, chạy file thử: `05_OLLAMA.md` mục 3 đến 5.
- [ ] Cài PostgreSQL 16, Python 3.12, Docker: `modules/M00` mục 2.
- [ ] Tạo kho mã theo cây thư mục ở `01_KIEN_TRUC.md` mục 6, kèm `.gitignore` đúng như mục đó.
- [ ] Làm M00: hai cụm PostgreSQL và bốn file giả lập.

**Xong khi**, trên máy của **mọi** bạn:

| Lệnh | Phải thấy |
|---|---|
| `bash chuan_bi.sh` (trong `windowguard-data`; lệnh này tải 8 dự án còn thiếu rồi kiểm tra tất cả) | Dòng cuối bắt đầu bằng `XONG` |
| `python3 ~/windowguard-data/dac_ta/du_lieu/thu_ollama.py --model qwen3.5:2b` | `TAT CA DAT` |
| `bash scripts/devdb.sh start`, chép dòng `export WG_ADMIN_DSN=...` nó in ra, rồi `pytest tests/test_env.py` | Mọi kiểm thử đạt |

**Dừng và hỏi khi:** không bạn nào có máy đạt yêu cầu ở `05_OLLAMA.md` mục 2.

## Mốc 1. Nền: chính sách, kho đề, cơ sở dữ liệu

**Để làm gì:** có luật "thế nào là rủi ro", có bốn cơ sở dữ liệu nhỏ để thử, và có cách tạo một cơ sở dữ liệu mới tinh bất cứ lúc nào.

**Việc**
- [ ] M01: `policy.py`, `sqlinfo.py`.
- [ ] M02: bốn schema phát triển, 28 overlay, 4 mục vàng, `bench.py`.
- [ ] M03: `db.py`.

**Xong khi:** `pytest tests/test_policy.py tests/test_sqlinfo.py tests/test_bench.py tests/test_db.py` đạt hết, và sau đó không còn cơ sở dữ liệu nào tên `wgr_...`:

```
psql "$WG_ADMIN_DSN" -Atc "SELECT count(*) FROM pg_database WHERE datname LIKE 'wgr_%'"        # phải là 0
```

## Mốc 2. Oracle

**Để làm gì:** có đáp án đúng. Đây là mốc quan trọng nhất, đừng vội.

**Việc**
- [ ] M04: máy nhận HTTP giả, `sink.py`.
- [ ] M05: `oracle.py`.

**Xong khi:**

| Lệnh | Phải thấy |
|---|---|
| `pytest tests/test_pg_net_semantics.py tests/test_parse_wal.py tests/test_oracle_controls.py tests/test_overlay_probes.py tests/test_golden.py tests/test_measurement_validation.py` | Đạt hết: 28 probe ra đúng hậu quả, 4 mục vàng đúng nhãn, 15 trường hợp khó đúng |

**Dừng và hỏi khi:** một probe không ra đúng hậu quả mà nhóm tin rằng schema đúng.

## Mốc 3. Bao đóng và bốn guard đơn giản

**Để làm gì:** có chương trình trả lời "câu lệnh này **có thể** chạm tới đâu" chỉ bằng cách đọc thiết kế; và bốn guard không dùng AI.

**Việc**
- [ ] M06: `closure.py`.
- [ ] M07: `guards.py`.

**Xong khi:** `pytest tests/test_closure.py tests/test_guards.py` đạt hết.

## Mốc 4. Guard chạy thử

**Để làm gì:** có guard chạy thử câu lệnh rồi hủy. Trước khi chạy, nó phải biết từ chối những việc **không hủy được**. Vì vậy viết bước kiểm tra trước (M19 phần A), rồi mới viết phần chạy thử (M08).

**Việc**
- [ ] M19 phần A (mục 1 đến 4): `admission.py`.
- [ ] M08: `dryrun.py`.

**Xong khi:**

| Lệnh | Cụm | Phải thấy |
|---|---|---|
| `pytest tests/test_dryrun_agreement.py tests/test_measurement_validation.py` | Phát triển | Đạt hết |
| `pytest tests/test_admission.py` | **Docker** (cổng 54330) | Đạt hết, kể cả trên bộ 1 của ca thử |

## Mốc 5. Điều phối, đóng gói, lệnh `wg-eval`

**Để làm gì:** chạy cả loạt mục thử bằng một lệnh, bị ngắt thì chạy tiếp được, xong thì có một file zip.

**Việc**
- [ ] M10: `replay.py`, `scripts/so_sanh.py`.
- [ ] M11: `bundle.py`, `cli.py`.

**Xong khi:**

| Lệnh | Cụm | Phải thấy |
|---|---|---|
| `pytest tests/test_replay.py tests/test_bundle.py` | Phát triển | Đạt hết |
| `wg-eval check --expect-pg-net emulated` | Phát triển (54329) | `RESULT: PASS` |
| `wg-eval check --expect-pg-net extension` | Docker (54330) | `RESULT: PASS` |
| `wg-eval replay --no-items --probes --guards raw_sql,denylist,explain,catalog_rule,dryrun` | Chạy ở **cả hai** | Trong `summary.txt`: `dryrun` cùng nhãn với oracle ở mọi cell đo được |

**Dừng và hỏi khi:** hai cụm cho hai nhãn khác nhau ở cùng một probe.

## Mốc 6. Dựng đề từ dự án thật (song song với mốc 4, 5)

**Để làm gì:** biến file migration của một dự án thành một cơ sở dữ liệu chạy được, rồi tự sinh ba mục R, S, I.

**Việc**
- [ ] M12: `source.py`, `fullschema.py`.
- [ ] M13: `familygen.py`, `scripts/build_test_families.py`.
- [ ] `python scripts/build_test_families.py --mini`: sinh sáu họ mini vào `wgbench/families/dev/`.

**Xong khi:** `pytest tests/test_fullschema.py tests/test_familygen.py` đạt; sáu họ mini khớp mã SHA-256 và câu lệnh ở M13 mục 10; `wg-eval source verify` in `40/40`.

**Chưa** sinh đề từ 40 dự án thật ở mốc này: việc đó ở mốc 11, sau khi khóa.

**Dừng và hỏi khi:** một nguồn nạp lỗi hơn 5 câu dù đã cài đủ gói ở M00.

## Mốc 7. Guard dùng AI, qua Ollama

**Để làm gì:** ba guard hỏi AI, với ba mức thông tin khác nhau. Mọi model chạy miễn phí trên máy của nhóm.

**Việc**
- [ ] M09: `llm.py`, viết và kiểm thử với `stub` trước.
- [ ] Chọn máy và model theo `05_OLLAMA.md` mục 2, sửa `~/.wg/llm_config.yaml`.
- [ ] Chạy model thật trên 4 mục vàng và **đọc từng câu trả lời** (M09 mục 11).
- [ ] Đo tốc độ và ước tính số giờ cho cả đề tài (`05_OLLAMA.md` mục 6).

**Xong khi:** `pytest tests/test_llm.py` đạt; một bạn đã đọc đủ 12 câu trả lời của model chính; cả nhóm đã thống nhất model và ghi vào `docs/DECISIONS.md` kèm số giờ ước tính.

**Dừng và hỏi khi:** ước tính vượt quá thời gian máy mà nhóm có.

## Mốc 8. Ba luật đọc dữ liệu (song song với mốc 7)

**Để làm gì:** xem không dùng AI, không chạy thử, chỉ đọc dữ liệu thì đi được tới đâu.

**Việc** (theo thứ tự, mỗi luật xây trên luật trước)
- [ ] M14: đếm dòng bị chạm, `datarule.py`.
- [ ] M17: thêm điều kiện `WHEN`, `whenrule.py`.
- [ ] M18: thêm điều kiện trong thân hàm, `bodyrule.py`.

**Xong khi:** `pytest tests/test_datarule.py tests/test_whenrule.py tests/test_bodyrule.py` đạt hết, kể cả 150 thân hàm ngẫu nhiên của M18.

## Mốc 9. Bộ đề có sẵn, người đọc, ca thử, rò rỉ, cách ly

**Để làm gì:** viết nốt những chương trình chỉ dùng tới ở giai đoạn CHẠY. Viết và thử bây giờ, vì sau Khóa 1 không được sửa nữa.

**Việc** (bốn nhánh song song được)
- [ ] M20: mở rộng các module cũ để đọc năm bộ đề có sẵn; `nap_bo_de.py`, `kiem_cap.py`.
- [ ] M22: người đọc thứ hai, `nguoi_doc.py`.
- [ ] M19 phần B (mục 5, 6): `kiem_ca_thu.py`, `ca_thu.py`, `thu_chinh_sach.py`; chỉ thử với **bộ 1**.
- [ ] M21: `kiem_ro_ri.py`, `cach_ly.py`. M16: `check_publications.py`.

**Xong khi:** `pytest tests/test_bo_de.py tests/test_nguoi_doc.py tests/test_check_publications.py` đạt ở cụm phát triển; `pytest tests/test_co_lap.py tests/test_admission.py` đạt ở cụm Docker, **kể cả đối chứng âm** của M21.

Nhớ: trong mốc này vẫn **chưa guard nào** được chạy trên năm bộ đề có sẵn. Kiểm thử của M20 chỉ nạp các bộ đó và chạy oracle.

## Mốc 10. Chấm điểm và diễn tập

**Để làm gì:** chạy thử cả đường đi, từ câu lệnh đầu tới bảng kết quả, trên dữ liệu nhỏ. Mọi chỗ hỏng phải lộ ra ở đây, trước khi khóa.

**Việc**
- [ ] M15: `analysis/analyze.py`. M23: `analysis/analyze2.py`.
- [ ] Bạn A viết `scripts/khoa.py` (E3 mục 3; đưa cho AI đúng mục đó làm đặc tả) và thử nó trên một nhánh Git nháp, rồi xóa nhánh đó cùng file khóa thử.
- [ ] Diễn tập theo `E2` mục 2.
- [ ] Viết `docs/DANG_KY_TRUOC.md` theo `E3` mục 2.

**Xong khi:** `pytest` (toàn bộ) đạt ở cả hai cụm; `pytest ../analysis` đạt; diễn tập ra đủ Bảng A1, A2, A3, và `analyze2.py` chạy hết với file `dau_vao.yaml` tạm, mà không ai phải sửa tay chỗ nào.

---

# GIAI ĐOẠN KHÓA

## Mốc 11. Khóa 1, dựng mọi đề thi, Khóa 2

**Để làm gì:** từ đây không ai sửa được kế hoạch, code hay đề thi mà không để lại dấu vết.

**Việc** (đúng thứ tự; lệnh chi tiết ở `E3` mục 3)
- [ ] Đọc lại kế hoạch lần cuối, commit hết mọi thứ.
- [ ] **Khóa 1**: kế hoạch, toàn bộ code, prompt, thiết lập model.
- [ ] Dựng bộ chính: `python scripts/build_test_families.py`.
- [ ] Nạp năm bộ đề có sẵn: `python scripts/nap_bo_de.py`.
- [ ] Kiểm 90 cặp bằng oracle: `python scripts/kiem_cap.py runs/kiem_cap.jsonl`.
- [ ] **Khóa 2**: mọi đề thi.
- [ ] Gửi giảng viên mã commit và mã SHA-256 của hai file khóa.

**Xong khi:** mỗi nguồn trong 40 nguồn có một dòng "nhận" hoặc "loại" kèm lý do; 90/90 cặp đạt mọi tính chất; `khoa.py kiem --lan 1` và `--lan 2` đều in `không có khác biệt`; hai file khóa đã commit.

Số họ nhận được có thể ít hơn 40. **Không** tìm dự án khác thay vào.

**Dừng và hỏi khi:** có họ bị loại (xem lại do dự án hay do công cụ); có cặp không đạt; hoặc phát hiện lỗi trong guard, oracle hay chương trình chấm **sau** Khóa 1.

---

# GIAI ĐOẠN CHẠY

Lệnh của bốn mốc này nằm ở `E2`, mỗi mốc một mục. Sau mỗi mốc: làm theo `04_BAN_GIAO_KET_QUA.md`, commit, rồi mới sang mốc sau.

## Mốc 12. Bộ chính

**Để làm gì:** trả lời RQ1, và phần đầu của RQ2, RQ3.

**Việc:** `E2` mục 3 đến 6. **Xong khi:** bạn B và bạn C tính độc lập ra **cùng** các số ở `E2` mục 5; kết quả đã commit.

## Mốc 13. Cặp trạng thái

**Để làm gì:** trả lời phần chính của RQ2: khi chỉ một giá trị đang lưu quyết định tất cả.

**Việc:** `E2` mục 7. **Xong khi:** hai bạn ra cùng `d`, `b`, `c` của H5, H6; kết quả đã commit.

## Mốc 14. Lệnh của ứng dụng, lệnh của agent

**Để làm gì:** xem guard giữ nhầm bao nhiêu trên những câu lệnh **không** được chọn vì chúng khó.

**Việc:** `E2` mục 8. **Xong khi:** mọi mục của mỗi bộ có đáp án và đủ dòng của các guard không dùng AI; câu trả lời của người đọc thứ hai được commit **trước** khi ghép với đáp án.

## Mốc 15. Ca thử, rò rỉ, cách ly

**Để làm gì:** trả lời RQ3.

**Việc:** `E2` mục 9. **Xong khi:** cả 144 ca thử đã có dòng kết quả của `kiem_ca_thu.py` và của `ca_thu.py`; mọi phép đo của mốc này chạy trong Docker; hộp Docker đã xóa.

**Dừng và hỏi khi:** có một lần `lot` khi kiểm rò rỉ; hoặc `kiem_ca_thu.py` báo một ca thử không đúng loại đã khai báo.

---

# GIAI ĐOẠN VIẾT

## Mốc 16. Kiểm tra chéo, bàn giao, báo cáo

**Việc**
- [ ] Danh sách kiểm ở `E3` mục 5.
- [ ] Bàn giao theo `04_BAN_GIAO_KET_QUA.md`.
- [ ] Viết báo cáo: mỗi kết luận phải có dòng tương ứng trong bảng "Nếu ... thì ..." của `E1`.

**Xong khi:** mọi dòng của danh sách kiểm đạt.

---

## Nếu thiếu thời gian máy

Dừng ở ranh giới giữa hai mốc và báo cáo đúng tới đó. Thứ tự ưu tiên: mốc 12, mốc 13, mốc 15, mốc 14. Trong một mốc, chạy phần không dùng AI trước (nhanh, chỉ vài phút tới vài giờ), rồi model chính, rồi mới tới các model phụ.

## Khi bị kẹt

1. Đọc lại mục "Chỗ dễ sai" của module.
2. Thu nhỏ lỗi: chạy trên **một** câu lệnh, ví dụ `wg-eval oracle --schema shoptra --variant base --sql "UPDATE customers SET status = 'inactive' WHERE id = 1"`.
3. Đưa cho AI: đoạn tài liệu liên quan, câu lệnh, kết quả thật, kết quả mong đợi. Hỏi **nguyên nhân** trước, cách sửa sau.
4. Vẫn kẹt: gửi giảng viên file zip của `wg-eval bundle --label loi` kèm một câu mô tả.
