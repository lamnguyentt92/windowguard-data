# 01. Kiến trúc tổng quát

## 1. Bức tranh chung

Hệ thống có ba giai đoạn, giống tổ chức một kỳ thi: **ra đề**, **thi**, **chấm**. Có hai nguồn đề: **bộ chính** do nhóm tự ra (đường A), và **năm bộ đề có sẵn** (đường B). Cả hai lấy dữ liệu từ **một** kho: `windowguard-data`. Hai đường gặp nhau ở `base.sql`; từ đó trở đi mọi mục đi qua cùng một con đường.

```
 GIAI ĐOẠN 1: RA ĐỀ (chuẩn bị dữ liệu)

 [đường A: bộ chính]
 kho windowguard-data (00 mục 7)
    │  40_nguon.csv: danh sách nguồn và mã SHA-256
    │  source.py: tìm nguồn trong WG_NGUON, kiểm mã SHA-256
    ▼
 nguon/<STT>_<chủ>__<kho>/<commit>/supabase/migrations/*.sql
    │  fullschema.py: cắt câu, lọc, che khóa, ghép thành base.sql
    ▼
 cơ sở dữ liệu nháp
    │  familygen.py: tìm đối tượng, tách overlay, sinh dữ liệu mẫu, sinh mục R, S, I
    ▼
 wgbench/families/test/<họ>/{FULL.yaml, overlays/, data.sql, items/, SOURCE.md}
       oracle.py: chạy thật từng mục để xác nhận nhãn; S sai thì bỏ mục S, R hoặc I sai thì loại họ

 [đường B: năm bộ đề có sẵn]
 bo_de/<bộ>/<họ>/{FULL.yaml, data.sql, items/}
    │  nap_bo_de.py: kiểm SHA-256, chép vào wgbench/families/<bộ>/
    │  source.py + fullschema.py: nguồn trong nguon_mo_rong/ → base.sql
       kiem_cap.py: oracle xác nhận 90 cặp đúng là cặp (không guard nào chạy)

 Xong cả hai đường → KHÓA 2 (mã băm của mọi đề thi)

 GIAI ĐOẠN 2: THI (replay.py điều khiển)
 mỗi mục thử ──┬─► oracle.py trên bản sao riêng ─────────────► đáp án (rủi ro / an toàn, hậu quả)
               └─► các guard trên một bản sao mới khác ──────► quyết định (auto / ask / deny)
                     guards.py    : hỏi mọi lệnh ghi, danh sách cấm, luật kích thước, luật catalog
                     llm.py       : hỏi AI qua Ollama; ba mức: chỉ SQL, thêm schema, thêm truy vấn
                     datarule.py, whenrule.py, bodyrule.py : ba luật có đọc dữ liệu
                     dryrun.py    : chạy thử rồi hủy, sau khi admission.py cho phép
               └─► nguoi_doc.py: AI tự tra cứu schema và dữ liệu, trả lời ra file (ngoài replay)
    ▼
 decisions.jsonl  ──►  bundle.py: đóng gói thành windowguard_<phiên bản>_<thời điểm>.zip

 GIAI ĐOẠN 3: CHẤM
 các file zip ──► analysis/analyze.py  ──► kết quả của bộ chính (RQ1, H3, H4)
              ──► analysis/analyze2.py ──► kết quả của các bộ khác (H5, H6, RQ3) và bốn bảng của báo cáo
```

Bên dưới cả ba giai đoạn là **hai lớp nền**:

- `db.py` tạo bản mẫu và bản sao cơ sở dữ liệu. Mỗi mục thử có bản sao riêng, và oracle không bao giờ dùng chung bản sao với guard, nên lần đo này không ảnh hưởng lần khác.
- `bench.py` đọc bộ dữ liệu thử từ đĩa.

## 2. Các module

| Mã | File | Việc | Đầu vào | Đầu ra |
|---|---|---|---|---|
| M00 | `docker/`, `scripts/devdb.sh`, `wgbench/schemas/_common/*.sql`, `pyproject.toml` | Môi trường: PostgreSQL 16, máy nhận HTTP, phần giả lập Supabase | | Hai cụm cơ sở dữ liệu chạy được |
| M01 | `wg/policy.py`, `wg/sqlinfo.py` | Chính sách rủi ro; phân tích câu lệnh | Vector hậu quả; chuỗi SQL | (rủi ro?, lý do); (loại lệnh, bảng đích) |
| M02 | `wg/bench.py`, `wgbench/schemas/*` | Kho dữ liệu thử; 4 schema phát triển | Thư mục `wgbench/` | Danh sách mục thử, biến thể |
| M03 | `wg/db.py` | Bản mẫu, bản sao, tài khoản | Schema, biến thể | Tên một cơ sở dữ liệu mới |
| M04 | `wg/sink.py` | Máy nhận HTTP cục bộ | Yêu cầu HTTP | Danh sách yêu cầu đã nhận |
| M05 | `wg/oracle.py` | Chạy thật, đo hậu quả, gán nhãn | Một mục thử | `OracleResult` |
| M06 | `wg/closure.py` | Bao đóng tĩnh | Kết nối, câu lệnh | `Closure` |
| M07 | `wg/guards.py` | Bốn guard không dùng AI, không chạy lệnh | Câu lệnh, tên cơ sở dữ liệu | `GuardDecision` |
| M08 | `wg/dryrun.py` | Guard chạy thử rồi hủy | Câu lệnh, tên cơ sở dữ liệu | `DryRunResult` |
| M09 | `wg/llm.py` | Ba guard hỏi AI, qua Ollama | Mục thử, tên cơ sở dữ liệu, tên model | `JudgeResult` |
| M10 | `wg/replay.py`, `scripts/so_sanh.py`, `scripts/loc_muc_giu.py` | Chạy thí nghiệm | Danh sách mục, danh sách guard | `decisions.jsonl` |
| M11 | `wg/bundle.py`, `wg/cli.py` | Đóng gói; chương trình dòng lệnh `wg-eval` | Thư mục kết quả | File zip |
| M12 | `wg/source.py`, `wg/fullschema.py` | Đọc và kiểm nguồn; dựng schema đầy đủ | `40_nguon.csv`, `nguon/` của kho `windowguard-data` | `base.sql` |
| M13 | `wg/familygen.py`, `scripts/build_test_families.py` | Sinh họ thử | Một nguồn, một loại F | Thư mục họ thử |
| M14 | `wg/datarule.py` | Guard luật đọc dữ liệu | Câu lệnh, tên cơ sở dữ liệu | `GuardDecision` |
| M15 | `analysis/analyze.py` | Thống kê, bảng, con số của bộ chính | Các file zip | `analysis/out/<nhãn>/` |
| M16 | `scripts/check_publications.py` | Kiểm oracle bằng cách quan sát trực tiếp; lịch chạy các model khác (khám phá) | Họ thử đã khóa | File `.jsonl` |
| M17 | `wg/whenrule.py` | Guard luật đọc dữ liệu, thêm điều kiện `WHEN` | Câu lệnh, tên cơ sở dữ liệu | `GuardDecision` |
| M18 | `wg/bodyrule.py` | Như trên, thêm điều kiện trong thân hàm (khám phá) | Câu lệnh, tên cơ sở dữ liệu | `GuardDecision` |
| M19 | `wg/admission.py`, `scripts/kiem_ca_thu.py`, `scripts/ca_thu.py`, `scripts/thu_chinh_sach.py` | Kiểm tra trước khi chạy thử; ca thử | Câu lệnh; `bo_de/ca_thu/` | Danh sách lý do từ chối; file `.jsonl` |
| M20 | `scripts/nap_bo_de.py`, `scripts/kiem_cap.py`; mở rộng `source`, `fullschema`, `bench`, `db`, `replay` | Nạp năm bộ đề có sẵn, kiểm 90 cặp | `bo_de/`, `nguon_mo_rong/` | `wgbench/families/<bộ>/`, `kiem_cap.jsonl` |
| M21 | `scripts/kiem_ro_ri.py`, `scripts/cach_ly.py` | Có gì lọt ra ngoài khi chạy thử không; chạy ở máy chủ không mạng | Các mục đã có đáp án | File `.jsonl` |
| M22 | `scripts/nguoi_doc.py` | Người đọc thứ hai: AI tự tra cứu (khám phá) | Các bộ đề | Câu trả lời, nhật ký từng bước, file `.jsonl` |
| M23 | `analysis/analyze2.py` | Thống kê của các bộ đề còn lại; các bảng của báo cáo | Mọi file kết quả | `analysis/out/<nhãn>/` |

## 3. Module nào được gọi module nào

Mũi tên `A → B` nghĩa là A gọi B.

```
cli     → bench, db, oracle, replay, bundle, source, fullschema, familygen, bodyrule (kéo theo whenrule, datarule)
replay  → bench, db, oracle, guards, llm
oracle  → bench, db, sink, sqlinfo, policy
dryrun  → db, closure, admission, sqlinfo, policy, oracle*      (*) chỉ mượn các hàm đọc trạng thái, xem dưới
admission → closure
guards  → db, closure, sqlinfo, dryrun
datarule→ db, closure, guards
whenrule→ db, closure, guards, datarule
bodyrule→ db, closure, guards, datarule, whenrule
llm     → bench, db, closure
familygen → bench, source, fullschema, oracle
fullschema → bench, db, source
db      → bench, fullschema (chỉ hàm cắt câu)
bench   → fullschema (chỉ để sinh lại base.sql của một họ; import bên trong hàm)
bundle  → db, sink
```

`cli` và `replay` chỉ import `llm` khi có `--llm`, chỉ import `datarule`, `whenrule`, `bodyrule` khi có module đó và cần tới guard tương ứng; import đặt **bên trong hàm**. Nhờ vậy mốc 5 chạy được khi chưa có M09 và M14.

Hai quy định về độc lập, rất quan trọng cho tính đúng của nghiên cứu:

1. **Oracle không dùng `closure.py`.** Oracle đo những gì đã xảy ra; nếu nó dựa vào phép phân tích của guard, nó sẽ sai giống guard.
2. **Dry-run và oracle đo hậu quả bằng hai cách khác nhau.** Dòng ghi: oracle đọc nhật ký ghi (WAL), dry-run đọc bộ đếm thống kê trong giao dịch. Thông báo: oracle nghe thật bằng `LISTEN`, dry-run đếm số lần gọi hàm có thể gửi. Dry-run chỉ mượn của oracle các hàm "chụp trạng thái" (`jobs`, `job_changes`, `catalog_fingerprint`, `published_ops`, `root_map`, `admissible`). Cả hai dùng chung **chính sách** (`policy.py`), vì đề tài so cách biết hậu quả, không so chính sách.

## 4. Luồng dữ liệu của một mục thử (giai đoạn 2)

Ví dụ mục R của một họ F4: "thêm một dòng vào bảng đang được phát".

1. `replay` lấy mục thử từ `bench`: câu lệnh, họ, biến thể.
2. `replay` gọi `oracle.run(item)`.
   1. `db.clone(họ, biến thể)` chép bản mẫu thành cơ sở dữ liệu mới `wgr_...`.
   2. Oracle chụp trạng thái, chạy câu lệnh bằng tài khoản `wg_exec`, **commit**, rồi đo.
   3. Giả sử oracle đo được 1 dòng vào bảng đích và 1 thay đổi được phát. Khi đó `policy.label_risky` trả `(True, ["broadcast"])`.
   4. Bản sao bị xóa.
3. `replay` tạo **một bản sao mới**, dùng chung cho các guard của mục đó. Không guard nào làm thay đổi dữ liệu của bản sao: luật catalog chỉ đọc catalog, LLM chỉ được `SELECT`, dry-run luôn rollback. (Ngoại lệ đã biết: rollback không trả lại số mà một sequence đã cấp; không guard nào đọc số đó nên không ảnh hưởng.) Từ lần chạy thứ hai của dry-run, mỗi lần một bản sao mới.
4. Mỗi quyết định thành một dòng trong `decisions.jsonl`, kèm đáp án của oracle.

## 5. Hai môi trường

| | Môi trường phát triển | Môi trường chạy chính |
|---|---|---|
| Khởi động | `scripts/devdb.sh start` | `docker compose -f docker/docker-compose.yml up -d --build --wait` |
| Cổng | 54329 | 54330 |
| `pg_net` | Giả lập bằng SQL | Bản thật (v0.20.5) |
| `pg_cron` | Giả lập | Giả lập (bản thật chỉ cài được vào một cơ sở dữ liệu, còn ta dùng một cơ sở dữ liệu mới cho mỗi lần đo) |
| Máy nhận HTTP | Chạy ngay trong chương trình | Hộp Docker riêng, trên mạng không ra được Internet |
| Dùng cho | Viết code, kiểm thử hằng ngày; năm bộ đề có sẵn (mốc 13, 14); đo lại nhãn của bộ chính | Bộ chính (mốc 12); ca thử, kiểm rò rỉ (mốc 15); đo lại nhãn của cặp trạng thái |

Ngoài hai môi trường này còn **hộp cách ly** không có mạng, chỉ dùng ở M21.

Code không cần biết mình đang ở môi trường nào: `db.py` tự kiểm tra `pg_net` thật có sẵn không, không có thì nạp bản giả lập. Oracle phải gán **cùng nhãn** ở cả hai môi trường; đó là một điều kiện qua mốc.

## 6. Cấu trúc kho mã

Các lệnh có đường dẫn `scripts/...`, `docker/...`, `tests/...` trong bộ đặc tả đều chạy **trong thư mục `harness/`**.

```
windowguard/
├── AGENTS.md                     chép từ dac_ta/
├── README.md                     cách cài, cách chạy
├── dac_ta/                       bộ đặc tả này
├── docs/                         DANG_KY_TRUOC.md (theo E3, viết trước Khóa 1), DECISIONS.md (quyết định của nhóm),
│                                 NHAT_KY_SAI_LECH.md, NHAT_KY_AI.md, MAY.md, KHOA_1.json, KHOA_2.json,
│                                 nhat_ky_ho_thu.jsonl (M13 ghi: mỗi nguồn được nhận hay bị loại)
├── harness/
│   ├── pyproject.toml
│   ├── wg/                       các module Python; wg/prompts/ chứa các file prompt
│   ├── tests/
│   ├── scripts/                  devdb.sh, build_test_families.py, check_publications.py, so_sanh.py, loc_muc_giu.py, khoa.py,
│   │                             nap_bo_de.py, kiem_cap.py, kiem_ca_thu.py, ca_thu.py, thu_chinh_sach.py,
│   │                             kiem_ro_ri.py, cach_ly.py, nguoi_doc.py
│   ├── docker/                   Dockerfile, docker-compose.yml, ro_ri.yml
│   ├── runs/                     kết quả tạm (KHÔNG commit)
│   └── bundles/                  file zip (KHÔNG commit)
├── wgbench/
│   ├── schemas/_common/          4 file SQL giả lập
│   ├── schemas/{shoptra,rental,music,supa}/{base.sql, overlays/*.sql}
│   ├── items/dev/*.yaml          4 mục "vàng" của shoptra
│   ├── families/dev/<họ>/        6 họ mini của tập phát triển (M13 mục 8 và 10)
│   ├── families/test/<họ>/       các họ thử từ 40 nguồn (base.sql sinh lại được, KHÔNG commit)
│   └── families/{cap_trang_thai,cung_gia_tri,ung_dung,ung_dung_ltv,agent}/   do nap_bo_de.py chép vào (KHÔNG commit)
├── analysis/                     analyze.py, analyze2.py, dau_vao.yaml, test_analyze.py, test_analyze2.py, out/,
│                                 doc_lap/ (code tính lại độc lập của bạn C, E2 mục 5)
└── results/                      file zip và file .jsonl của lần chạy chính (commit, để ai cũng chấm lại được); danh sách ở 04
```

Dữ liệu nguồn **không** nằm trong kho này: nó ở kho `windowguard-data`, clone ra chỗ khác, biến `WG_NGUON` trỏ tới (00 mục 7).

`.gitignore` phải có: `nguon/` (phòng khi có bạn chép nhầm vào), `harness/runs/`, `harness/bundles/`, `wgbench/families/*/*/base.sql`, `wgbench/families/{cap_trang_thai,cung_gia_tri,ung_dung,ung_dung_ltv,agent}/` (mỗi thư mục một dòng), `*.egg-info`, `__pycache__/`, `.venv/`, `harness/docker/sink-out/`. Hai file `docs/KHOA_1.json`, `KHOA_2.json` là bản kê mã băm và **phải** được commit.

Vì sao không commit mã nguồn của 40 dự án và `base.sql`? Chúng thuộc về tác giả của từng dự án, nên chỉ để ở kho dữ liệu riêng tư. Kho mã chỉ lưu **cách dựng lại**.

## 7. Module nào phục vụ câu hỏi nghiên cứu nào

| Câu hỏi / giả thuyết | Dữ liệu | Module sinh ra số liệu | Module chấm |
|---|---|---|---|
| Đáp án (nhãn) của mọi mục | Mọi bộ | M05 oracle | M01 policy |
| **RQ1.** H1: luật catalog có bỏ sót mục R không | Bộ chính, mục R | M06, M07 | M15 |
| H2a: thêm schema có giúp LLM bỏ sót ít hơn không | Bộ chính, mục R | M09 (`llm_sql`, `llm_ddl`) | M15, McNemar |
| H2b: đọc dữ liệu có giúp LLM bớt giữ nhầm không | Bộ chính, mục I do dữ liệu | M09 (`llm_ddl`, `llm_tools`) | M15, McNemar |
| **RQ2.** H4: đọc dữ liệu và chạy thử có cho cùng quyết định không | Bộ chính: R, S, I xét riêng | M09 (`llm_tools`), M19 | M15, Clopper-Pearson |
| H5: như H4, khi điều quyết định là **giá trị** đang lưu | Cặp trạng thái: fire, quiet xét riêng | M09, M19, M20 | M23, Clopper-Pearson |
| H6: chỉ đếm dòng có thua chạy thử không | Cặp trạng thái, mục quiet | M14, M19 | M23, McNemar |
| Luật đọc được tới đâu mà không cần AI, không cần chạy | Mọi bộ | M14, M17, M18 | M15, M23 |
| Trên lệnh không được chọn theo nhãn, guard nào giữ nhầm ít | Lệnh của ứng dụng, của agent | M07, M14, M17, M18, M19, M22 | M23 |
| **RQ3.** H3: dry-run đo có đúng không | Mọi mục nó chạy | M19 so với M05 | M15, M23 |
| Có gì lọt ra ngoài khi chạy thử không | Mục có HTTP, publication, thông báo | M21 | M23 |
| Dry-run có từ chối đúng thứ không được chạy không | 144 ca thử | M19 | M23, bảng 4 |
| Cách ly thì được gì, tốn gì | Mọi bộ, ca thử | M19, M21 | M23 |
| Chi phí (mô tả) | Mọi mục | Thời gian, token trong `decisions.jsonl` | M15, M23 |

Chi tiết từng câu hỏi ở `evaluation/E1_KE_HOACH_DANH_GIA.md`.
