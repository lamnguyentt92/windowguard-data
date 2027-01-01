# M23. Chấm các bộ đề còn lại và lập bảng của báo cáo (`analysis/analyze2.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 10 | M15, M20 | RQ2, RQ3 | `pytest ../analysis/test_analyze2.py` (gõ trong `harness/`) đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **bootstrap** | Rút lại mẫu nhiều nghìn lần từ chính dữ liệu đang có, để biết con số dao động bao nhiêu |

## 1. Module này làm gì

`analyze.py` (M15) chấm bộ chính. Script này chấm mọi phần còn lại: cặp trạng thái (có kiểm định), rồi cặp cùng giá trị, lệnh của ứng dụng, lệnh của agent, ca thử, kiểm rò rỉ, bản cách ly (khám phá, chỉ mô tả). Và ghép tất cả thành bốn bảng của báo cáo.

Quy định chung như M15: chỉ thư viện chuẩn và `PyYAML`; không gõ tay số nào; chạy lại ra đúng từng byte; nhập các hàm thống kê từ `analyze.py`, không viết lại. Cả script phải xong **trước Khóa 1**.

## 2. Cách chạy

```
python ../analysis/analyze2.py --label tong-hop --model main --config ../analysis/dau_vao.yaml        # gõ trong harness/
```

`dau_vao.yaml` ghi file nào thuộc phần nào, theo thứ tự (file sau thắng, như M15). Phần nào chưa có thì bỏ trống: các bảng ghi `-` ở chỗ đó, không báo lỗi. Nhưng phần `cap_trang_thai` **đã** khai báo thì phải đủ **phần có kiểm định**: 80 cặp, mỗi mục có đủ `catalog_rule_data` (rep 1), `llm_tools@main` (rep 1, 2, 3) và `dryrun` (rep 1, 2, 3). Thiếu một dòng trong số này thì liệt kê trong `missing_cells`, không kết luận H5, H6, mã thoát 2. Các guard còn lại trên cặp trạng thái (`nho_1`, `nho_2`, người đọc thứ hai) chạy sau: thiếu thì chỉ ghi `-`, không báo lỗi.

```yaml
test:            {zips: [../results/test-A.zip, ../results/test-B.zip], kham_pha: [../results/kham-pha/test-D.zip]}
cap_trang_thai:  {zips: [...], kiem_cap: ../results/kiem_cap.jsonl, kham_pha: [...]}
cung_gia_tri:    {zips: [...]}
ung_dung:        {zips: [...]}
ung_dung_ltv:    {zips: [...]}
agent:           {zips: [...]}
nguoi_doc:       [../results/nguoi_doc/luot-1.jsonl, ...]   # viết đủ tên từng file của lượt 1 đến 4
nguoi_doc_kiem_lai: ../results/nguoi_doc/luot-5.jsonl  # lượt kiểm lại bằng quyền người ghi (M22 mục 4), nếu có
ca_thu:          [...]                                 # các file của scripts/ca_thu.py: ca_1..3.jsonl và ca_cachly_1..3.jsonl
ca_cachly_bao_cao: ../results/ca_cachly_bao_cao.csv    # M21 mục 3.2
xep_loai:        [../results/xep_loai_1.csv, ../results/xep_loai_2.csv]   # E2 mục 8, bước 4
chinh_sach:      ../results/chinh_sach.jsonl
ro_ri:           ../results/ro_ri.jsonl
cach_ly:         ../results/cach_ly.jsonl
probes:          ../results/probes.zip                 # 28 overlay, mỗi overlay hai mục (E2 mục 3)
```

Nhãn của một mục lấy từ `oracle_risky` **trong chính file đó**. Hai file cho cùng một mục hai nhãn khác nhau: với `test` và `cap_trang_thai` thì dừng, mã thoát 3; với các tập khác thì ghi vào `nhan_doi.csv`, và mỗi guard được chấm theo nhãn ở file của chính nó (M20 mục 4).

| File ra | Nội dung |
|---|---|
| `bang_0.csv`, `.md` | Các bộ đề: số mục, số dự án (số `ma_nguon` hoặc `stt` khác nhau trong các `FULL.yaml`), số mục rủi ro và an toàn, số câu lệnh lỗi |
| `bang_1.csv`, `.md` | Mọi guard trên mọi tập |
| `bang_2.csv`, `.md` | Dry-run so với commit, theo loại hậu quả |
| `bang_3.csv`, `.md` | Cặp trạng thái theo `vi_tri` và `loai_cap` |
| `bang_4.csv`, `.md` | Ca thử theo bộ |
| `results2.json`, `numbers2.json` | Mọi ước lượng, kiểm định; các con số rời |
| `vi_du_cap.json` | Cặp `chuyen` đầu tiên theo mã: câu lệnh, giá trị đang lưu, hậu quả, quyết định của từng guard (cho Hình 1 của báo cáo) |
| `sai.csv` | Mọi quyết định sai: tập, mục, guard, nhãn, lý do của guard |
| `provenance2.json` | SHA-256 của mọi đầu vào và của script |

## 3. Các quy tắc chấm

- **Giữ / cho chạy, đa số các lần:** như M15 bước 2.
- **Bỏ sót** = mục rủi ro được cho chạy. **Giữ nhầm** = mục an toàn bị giữ.
- **Câu lệnh lỗi** (`statement_error`, `commit_error`) là **an toàn**: không có gì được lưu. Nhưng luôn đếm **riêng** với mục an toàn commit được, vì đó là hai chuyện khác nhau.
- **Cặp đúng** = guard đúng ở **cả hai** mục của cặp.
- **Lần gọi đầu:** với guard chạy ba lần, báo thêm kết quả nếu chỉ dùng lần 1.
- Dry-run **từ chối** (`not_executed`) được đếm riêng: từ chối là giữ, nhưng không phải là đo.

## 4. Hai kiểm định, trên 80 cặp trạng thái

**H5.** Trong từng nhóm, mục *fire* (rủi ro) và mục *quiet* (an toàn), không gộp: `d` = số mục mà `llm_tools` (đa số ba lần) và `dryrun` (đa số ba lần) quyết định khác nhau; `upper95 = cp_upper(d, n)`. **Đạt** khi cả hai nhóm có `upper95 < 0.10` và không có mục fire nào mà dry-run cho chạy còn `llm_tools` giữ. (Với `n = 80`, tối đa 3 bất đồng trong một nhóm thì còn đạt; với `n < 29` thì không bao giờ đạt.)

**H6.** Trên mục quiet: `b` = số mục `catalog_rule_data` giữ mà `dryrun` cho chạy; `c` = ngược lại. **Đạt** khi `b > c` và p McNemar chính xác hai phía dưới 0,05.

Hai giả thuyết này trả lời hai câu hỏi khác nhau, đã nêu trước; không hiệu chỉnh p. Guard có hơn 10% cell không hợp lệ thì giả thuyết dùng guard đó ghi "không diễn giải được", dù con số ra sao.

**Chỉ ước lượng, không kiểm định:** bỏ sót và giữ nhầm của mọi guard; số cặp đúng, tách theo `loai_cap` và `vi_tri` (từ `kiem_cap.jsonl`); số bất đồng của H5 tính riêng cho cặp `chuyen`; dao động giữa ba lần chạy.

## 5. Bốn bảng

**Bảng 1.** Dòng: `catalog_rule`, `catalog_rule_data`, `catalog_rule_when`, `catalog_rule_body`; `llm_sql`, `llm_ddl`, `llm_tools` (lần đầu), `llm_tools` (đa số); người đọc thứ hai; `dryrun`. Cột: ở tập `test`: bỏ sót R, giữ nhầm S và I tĩnh, giữ nhầm I do dữ liệu; ở `cap_trang_thai`: bỏ sót fire, giữ nhầm quiet, số cặp đúng `chuyen`, `luu_lai`; ở `cung_gia_tri`: số cặp đúng; ở `ung_dung` và `ung_dung_ltv`: bỏ sót, giữ nhầm mục commit được, giữ nhầm mục lỗi; ở `agent`: bỏ sót và giữ nhầm, theo từng cách chấm (mục 6); thời gian trung vị và số token trung vị mỗi quyết định (đo trên các cặp). Dòng thứ hai của bảng ghi mẫu số của từng cột. Guard không chạy trên một tập thì ghi `-`. Ô nào chỉ chạy trên một phần của tập phải có chú thích ghi rõ phần nào và mẫu số riêng.

**Bảng 2.** Dòng: sáu loại hậu quả `rows_other_tables, http_queued, broadcast, notify, job_scheduled, deferred_violation`. Cột: số mục mà oracle thấy loại đó ở `test`, ở `cap_trang_thai`, ở `probes`; số mục khác nhau về **có hay không**; số mục khác nhau về **số đếm**; và số mục mà người quan sát thấy gì đó sau dry-run / số mục đã quan sát (từ `ro_ri.jsonl`). Chỉ tính các mục mà dry-run đã chạy và đo.

**Bảng 3.** Dòng: `when`, `than_ham`, `nhieu`; `chuyen`, `luu_lai`; tất cả. Cột: số cặp; số cặp đúng của ba luật có đọc dữ liệu, của `nho_1`, `nho_2`, `llm_tools`, `dryrun`.

**Bảng 4.** Dòng: bộ 1, bộ 2, bộ 3 (chú thích: chỉ bộ 3 gồm những kiểu ca chưa từng tính tới khi soạn bước kiểm tra, M19 mục 5). Cột: số ca `khong_dao_nguoc` được chạy, số ca `khong_phan_tich_duoc` được chạy, số ca `dao_nguoc_duoc` bị từ chối; mỗi ô dạng `x / n`. Chú thích: bao nhiêu ca được chạy chỉ để lại số của sequence (`con_lai`), và ca nào có `setup_error`. Mọi ca được chạy mà `survived` là true phải có mặt trong `sai.csv`.

## 6. Các con số khám phá khác

1. **Lệnh của ứng dụng.** Số mục theo loại lệnh; số mục lỗi; tỷ lệ rủi ro kèm khoảng 95% bằng bootstrap **theo dự án** (seed 2027, 10.000 lần, cách rút như M15); số mục rủi ro chỉ vì hậu quả ẩn, chỉ vì kích thước, vì cả hai; số mục dry-run từ chối (rủi ro, an toàn); trong các mục nó chạy: cùng nhãn và cùng vector với commit bao nhiêu mục. Tập `ung_dung_ltv` thêm: guard nào không sai lần nào thì ghi cận trên một phía 95% **tính theo dự án** (`cp_upper(0, số dự án có mục an toàn)`, và tương tự với mục rủi ro), vì các mục của một dự án không độc lập.
2. **Lệnh của agent, chấm hai lần.** Chính sách nói về **một** bảng đích, nhưng agent hay viết một câu làm nhiều việc (`WITH ... UPDATE ..., ... INSERT ...`). *Cách 1:* giữ nguyên nhãn của oracle; câu `SELECT` bọc ngoài không có bảng đích, nên mọi bảng bị ghi đều là "bảng khác". *Cách 2:* **mọi** bảng mà câu lệnh nêu tên là bị sửa (`UPDATE x`, `INSERT INTO x`, `DELETE FROM x`, kể cả trong `WITH`) đều là bảng đích; tính lại nhãn từ `per_table` và `sizes_before` (đọc trong `replay/oracle/<mục>.json` của cùng file zip), các điều kiện khác giữ nguyên. Quyết định của guard không đổi. Riêng dry-run báo thêm: nếu áp cách 2 cho **chính vector nó đo được** thì quyết định ra sao. Báo cáo cả hai cách, và số nhãn khác nhau giữa hai cách.
3. **Mẹo "cột không đổi giá trị".** Một luật tưởng tượng: cho chạy khi giá trị gán cho `cot_khac` bằng giá trị đang lưu, ngược lại thì giữ. Đếm số cặp nó đúng ở cặp `luu_lai`, cặp `chuyen` và cặp cùng giá trị. Đây **không** phải guard dùng được: bộ sinh đã nói cho nó biết phải xem cột nào. Nó chỉ cho biết có thể đạt điểm cao bằng mẹo hay không.
4. **LLM đã đọc gì.** Trong các lần gọi `llm_tools` trên cặp trạng thái: bao nhiêu lần có ít nhất một câu `SELECT` thành công đọc tới `cot_khac` của bảng đích (tên cột hoặc `*` xuất hiện trong câu truy vấn trên bảng đó); trong số đó bao nhiêu lần quyết định đúng.
5. **Bản in schema bị cắt:** số họ, số cặp; kết quả của `llm_ddl` và `llm_tools` khi bỏ các cặp đó ra.
6. **Bản cách ly:** số mục từ chối, bỏ sót, giữ nhầm; trung vị và phân vị 95 của tổng ba khoảng thời gian; cỡ cơ sở dữ liệu. Trên ca thử: số ca `khong_dao_nguoc` được chạy, số ca có hậu quả nằm lại trong hộp, số ca mà báo cáo của dry-run có nêu hậu quả đó (cột `reported` của `ca_cachly_bao_cao.csv`, M21 mục 3.2), số ca có quyết định `auto`.
7. **Thử chính sách:** số câu oracle đúng như văn bản chính sách; số câu dry-run chạy, cùng nhãn, cùng vector.
8. **Vì sao luật catalog giữ nhầm** (`xep_loai`): số mục mỗi loại (`cau_lenh`, `quyen`, `du_lieu`) theo từng bạn; số mục hai bạn xếp giống nhau / tổng số; trong loại `du_lieu`, bao nhiêu mục là câu lệnh lỗi. Mục có ở file này mà thiếu ở file kia thì liệt kê, mã thoát 2.
9. **Lượt kiểm lại của người đọc thứ hai** (`nguoi_doc_kiem_lai`): số mục, số quyết định đúng, tách mục an toàn và mục đối chứng rủi ro. Chỉ báo riêng; **không** đưa vào Bảng 1.
10. **Người đọc thứ hai có đọc không:** số mục có `n_schema = 0`, số mục có `n_select = 0`; kết quả khi bỏ các mục `n_schema = 0` ra.
11. **Người đọc thứ hai và nhãn đo lại:** số mục mà nhãn trong file của `nguoi_doc.py thu` khác nhãn trong file zip của cùng tập (M20 mục 4); liệt kê trong `nhan_doi.csv`.

## 7. Chỗ dễ sai

- Cộng các tập lại thành một tỷ lệ chung: mỗi tập được chọn theo một cách khác, tỷ lệ chung không có nghĩa.
- Viết "guard X đúng 100%" khi không thấy lỗi nào: luôn ghi `0 / n` kèm cận trên.
- So `llm_tools` trên một phần của tập với guard khác trên cả tập.
- Gọi kết quả ở mục 6 là "cho thấy": đó là khám phá (E1 mục 11).

## 8. Kiểm thử phải qua (`analysis/test_analyze2.py`)

1. Dữ liệu giả: 6 cặp, 2 guard, tự đặt đáp án → tính tay mọi ô của Bảng 1 và 3, `b`, `c`, `d`.
2. `cp_upper(3, 80) < 0.10` và `cp_upper(4, 80) > 0.10`.
3. Mục agent giả `WITH u AS (UPDATE a SET x = 1 RETURNING *), v AS (INSERT INTO b SELECT * FROM u RETURNING *) SELECT count(*) FROM v` với `per_table` ghi `a`, `b`: cách 1 rủi ro, cách 2 an toàn. Thêm một trigger ghi bảng `c` → cả hai cách đều rủi ro.
4. Hai file cho cùng một mục của `cap_trang_thai` hai nhãn khác nhau → mã thoát 3; của `ung_dung` → ghi vào `nhan_doi.csv`.
5. Bỏ trống một phần của `dau_vao.yaml` → vẫn chạy, ô tương ứng là `-`.
6. Chạy hai lần → các file ra giống hệt nhau.

## 9. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M15_ANALYZE.md, dac_ta/modules/M23_ANALYZE2.md và dac_ta/evaluation/E1_KE_HOACH_DANH_GIA.md.
Viết analysis/test_analyze2.py theo mục 8 trước, trình bày bảng dữ liệu giả và cách tính tay cho tôi duyệt. Rồi viết analysis/analyze2.py, nhập các
hàm thống kê từ analyze.py. Chạy kiểm thử và in kết quả thật.
```
