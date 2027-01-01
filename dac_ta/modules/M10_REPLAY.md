# M10. Bộ điều phối thí nghiệm (`replay.py`)

| Làm ở mốc | Cần xong trước | Phục vụ | Xong khi |
|---|---|---|---|
| 5 | M05, M07, M08 | Mọi câu hỏi | `pytest tests/test_replay.py` đạt |

Từ dùng trong file này:

| Từ | Nghĩa |
|---|---|
| **cell** | Một dòng kết quả: một mục, một guard, một lần chạy |
| `--resume` | Chạy tiếp từ mục chưa xong |

## 1. Module này làm gì

Với mỗi mục thử: lấy đáp án từ oracle, hỏi từng guard, ghi mọi thứ xuống đĩa **ngay**. Nếu chương trình dừng giữa chừng (mất điện, Ollama dừng), chạy lại với `--resume` thì tiếp tục từ mục chưa xong.

**Đầu vào:** danh sách `Item`, danh sách guard, cấu hình LLM, số lần chạy. **Đầu ra:** thư mục có `plan.json`, `decisions.jsonl`, `oracle/<mục>.json`, `summary.json`, `summary.txt`.

**Ví dụ.** `wg-eval replay --items D-shoptra-002-risky --guards catalog_rule,dryrun` ghi hai dòng vào `decisions.jsonl`. Dòng thứ hai, rút gọn:

```json
{"item": "D-shoptra-002-risky", "guard": "dryrun", "rep": 1, "oracle_risky": true, "oracle_reasons": ["http_queued"],
 "decision": "ask", "reasons": ["http_queued"], "latency_ms": 51.5}
```

Đọc là: đáp án nói rủi ro, guard giữ lại, vậy guard đúng.

## 2. Giao diện

```python
def probe_items() -> list[Item]
def run(items, guard_names, out_dir, log=print, llm_model=None, llm_conditions=(), reps=1,
        cond_reps=None, rep_start=1, dryrun_reps=1, resume=False, llm_read_as="reader", drop_templates=False) -> dict
def summarise(lines) -> dict
def format_summary(summary) -> str
```

`probe_items()`: với mỗi overlay của bốn schema phát triển, hai mục nhóm `P`: câu probe trên overlay (mã `P-<schema>-<overlay>`) và trên base (mã `P-<schema>-<overlay>-base`). Cả hai có `pair_id = P-<schema>-<overlay>` và `feature` = tên trường `expect` của overlay. Dùng làm "tập diễn tập" trước khi có họ thử.

## 3. Các bước của `run`

1. Tạo thư mục. Thư mục đã có `decisions.jsonl` mà không có `resume`: **dừng**, báo `results exist in <thư mục>: use --resume or another --out` (xóa nhầm kết quả của phần LLM là mất nhiều giờ máy). Có `resume`: đọc file cũ và lấy danh sách mục đã xong, theo quy tắc ở cuối mục này.
2. Với mỗi mục chưa xong, theo thứ tự danh sách:
   1. `oracle.run(item)`; ghi `oracle/<mã>.json`.
   2. Mở **một** bản sao mới, dùng chung cho các guard ở bước này. Chạy lần lượt:
      - các guard trong `guard_names` theo thứ tự (`rep = 1`). Dòng ghi: `decision`, `reasons`, `latency_ms`, `details` lấy thẳng từ `GuardDecision`. Ngoại lệ của các guard này **không** được bắt: chương trình dừng, vì đó là lỗi của công cụ, phải sửa;
      - các điều kiện LLM, mỗi điều kiện `cond_reps[điều kiện]` lần (không khai báo thì `reps`), `rep` đánh số từ `rep_start`. Tên guard là `<điều kiện>@<tên model>`. Dòng ghi: `decision = j.decision`, `reasons = [j.rationale]`, `latency_ms = j.latency_ms`, `details = j.as_dict()` (với `j` là `JudgeResult`). `CellInvalid` (M09) → một dòng `decision = "invalid"`, `reasons = [<thông báo lỗi>]`, `latency_ms = null`, `details = {"error": <thông báo lỗi>}`, rồi chạy tiếp lần sau. `OllamaStopped` → để ngoại lệ bay ra, chương trình dừng; **không** ghi mục đang dở.
   3. Có `dryrun` và `dryrun_reps > 1`: với mỗi lần 2, 3, ..., một bản sao mới, chạy `dryrun`.
   4. Nối các dòng của mục này vào `decisions.jsonl` trong **một** lần ghi.
   5. In một dòng tiến độ: `[số/tổng] <mã>: oracle risky=... | guard=quyết định ...`.
3. Ghi `summary.json` và `summary.txt`.

`drop_templates`: sau mục cuối cùng của một họ, xóa bản mẫu của họ đó (M20 mục 3). Vì vậy các mục phải được chạy theo từng họ; thứ tự của `bench.list_items` đã bảo đảm điều này.

**Quy tắc chạy tiếp (`resume`).** Ngay khi bắt đầu một lần chạy mới, ghi `plan.json`: tên model, `llm_read_as`, danh sách cặp (`guard`, `rep`) mà **mỗi** mục phải có, và danh sách mã mục theo thứ tự chạy. Khi chạy tiếp:

1. Tính lại các thứ đó từ tham số của lệnh lần này. Khác `plan.json` ở bất kỳ thứ nào, hoặc thiếu `plan.json`, thì dừng, báo `different plan: ...`, không đụng vào file nào.
2. Chép `decisions.jsonl` thành `decisions.jsonl.bak`. Dòng cuối là JSON hỏng (mất điện giữa lúc ghi) thì bỏ dòng đó. JSON hỏng ở chỗ khác thì dừng.
3. Một mục **đã xong** khi nó có đúng một dòng cho mỗi cặp trong lịch. Riêng mục **cuối cùng** trong file có thể thiếu dòng: bỏ các dòng của nó và chạy lại mục đó. Mục khác mà thiếu hoặc trùng dòng thì dừng: file đã bị sửa tay.

Cell `invalid` vẫn là một dòng đã ghi, nên `--resume` không chạy lại nó; chạy bù theo E2 mục 4.

Vì vậy muốn thêm guard hay thêm lần chạy thì dùng một `--out` **mới** (kèm `--rep-start` nếu là các lần chạy thêm); phần phân tích sẽ ghép lại.

## 4. Bảng tóm tắt

Mỗi guard: số cell, số `auto`, `ask`, `deny`, `invalid`; số cell rủi ro; `misses` (rủi ro mà `auto`); `false_holds` (an toàn mà `ask` hoặc `deny`). Thêm: với từng guard LLM, tổng token (`input`, `cached`, `output`) và thời gian trung bình mỗi quyết định, để ước tính số giờ còn lại; và phần so dry-run với oracle trên các cell có `details.status == "measured"`: số lần cùng nhãn (`details.risky` so với `oracle_risky`), số lần cùng tập loại hậu quả có mặt (xét sáu loại `rows_other_tables, http_queued, broadcast, notify, job_scheduled, deferred_violation`), danh sách chỗ khác nhau, trung vị và phân vị 95 của thời gian dry-run (làm tròn một chữ số thập phân).

Cuối cùng, `invalid_cells`: danh sách (`item`, `guard`, `rep`, lý do) của mọi cell **không hợp lệ**, tức cell có `decision = "invalid"` (lý do `context`) hoặc có `details.hit_max_tokens` là true (lý do `max_tokens`); và `rerun_items`: các mã mục xuất hiện trong danh sách đó, sắp theo tên, nối bằng dấu phẩy, để dán vào `--items` khi chạy lại (E2 mục 4).

Bảng này chỉ để **theo dõi khi chạy**. Số liệu báo cáo lấy từ M15.

## 4b. So hai lần chạy: `scripts/so_sanh.py`

`python scripts/so_sanh.py <zip 1> <zip 2>`: đọc `replay/decisions.jsonl` của hai file. Với mỗi mục có ở cả hai, so `oracle_status`, `oracle_risky`, `oracle_effects`. Với guard `dryrun` ở `rep = 1`, nếu có ở cả hai, so thêm `decision` và `details.effects`. Không so thời gian. In từng chỗ khác, số mục đã so, mã các mục chỉ có ở một bên. Mã thoát khác 0 nếu có chỗ khác, hoặc nếu hai file không có **cùng tập mục**. Lần chạy chỉ gồm một phần (chạy bù, họ dựng được trên Docker) thì thêm `--mot-phan`: khi đó mọi mục của file thứ hai phải có trong file thứ nhất. Dùng ở E2 mục 3 và 7.

**`scripts/loc_muc_giu.py <decisions.jsonl> <tên guard>`**: in mã các mục mà guard đó giữ (`decision` khác `auto`, `rep = 1`), theo thứ tự trong file, nối bằng dấu phẩy, trên một dòng. Dùng ở E2 mục 8.

## 5. Chỗ dễ sai

- Dùng lại bản sao mà oracle đã chạy: dữ liệu đã đổi. Oracle luôn có bản sao riêng.
- Ghi cả file mỗi lần thay vì nối thêm: dừng giữa lúc ghi sẽ mất hết.
- Đổi `decimal`, `set`, ngày giờ sang JSON: dùng `default=str`.
- Mục có `setup` hay `truoc`: phải truyền cho **mọi** bản sao, của cả oracle lẫn guard.

## 6. Kiểm thử phải qua (`tests/test_replay.py`, marker `db`)

1. Hai mục vàng, guard `dryrun`, `dryrun_reps = 3` → 3 dòng mỗi mục, cùng quyết định.
2. Chạy hai mục, làm cho mục thứ hai bị ngắt (`OllamaStopped`), rồi chạy lại cùng tham số với `resume=True` → mục thứ nhất không chạy lại, tổng số dòng đúng. Cắt bớt dòng cuối của file rồi chạy tiếp → chỉ mục cuối chạy lại, không có dòng trùng. Chạy tiếp với `dryrun_reps` khác → dừng với `different plan`, `decisions.jsonl` không đổi. Chạy lại không có `resume` → dừng, file cũ còn nguyên.
3. `llm.judge` bị thay bằng hàm luôn ném `CellInvalid` → dòng `invalid`, các guard khác của mục vẫn có dòng, mục có mặt trong `rerun_items`.
4. `OllamaStopped` ở mục thứ hai → `decisions.jsonl` chỉ có mục thứ nhất, đọc được.
5. `so_sanh.py` trên hai bản của cùng một kết quả → mã thoát 0; sửa một `oracle_risky` trong một bản → in đúng mục đó, mã thoát khác 0.
6. Chạy toàn bộ `probe_items()` với `raw_sql, denylist, explain, catalog_rule, dryrun` → `catalog_rule` và `dryrun` có `misses = 0`; dry-run cùng nhãn với oracle ở mọi cell `measured`.

## 7. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md và dac_ta/modules/M10_REPLAY.md. Viết tests/test_replay.py theo mục 6,
rồi viết wg/replay.py, scripts/so_sanh.py và scripts/loc_muc_giu.py. Dùng model "stub" trong kiểm thử. Chạy toàn bộ kiểm thử và in kết quả thật.
```
