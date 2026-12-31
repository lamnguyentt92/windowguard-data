# M22. Người đọc thứ hai: một AI agent (`scripts/nguoi_doc.py`): phần khám phá

## 1. Module này làm gì

`llm_tools` (M09) là một model được gọi qua API, trả lời một câu hỏi. Người đọc thứ hai là một **agent**: một công cụ AI chạy trên máy, tự đọc file, tự tìm trong bản in schema, tự đặt câu truy vấn, rồi ghi câu trả lời ra file. Nó dùng **model khác** với model chính. Câu hỏi: *kết quả "đọc dữ liệu thì phân biệt được" có phụ thuộc vào một model và một cách gọi không?* Vì agent tự tìm trong bản in schema thay vì nhận cả bản in vào prompt, nó được dùng để xét **mọi** lệnh ghi của các tập lớn.

Module này không gọi model nào. Nó chỉ: chia việc, chuẩn bị thư mục cho từng mục, cung cấp công cụ truy vấn có đếm số câu, thu câu trả lời, rồi ghép với nhãn.

**So với `llm_tools` thì chỉ được nói "một người đọc khác, trong một bối cảnh khác".** Không so hơn kém giữa hai bên, vì khác cả model lẫn cách làm việc.

## 2. Các lệnh

```
python scripts/nguoi_doc.py chia   <thư mục> --split cap_trang_thai,cung_gia_tri [--items ...] --seed 2031 [--as-writer]
python scripts/nguoi_doc.py soan   <thư mục>
python scripts/nguoi_doc.py hoi    <thư mục> <mã> "SELECT ..."
python scripts/nguoi_doc.py thu    <thư mục> <file ra .jsonl>
```

`<thư mục>` nằm **ngoài** kho mã (mục 5).

**`chia`**: lập `runs/nguoi_doc/<tên thư mục>/plan.jsonl`, **trong kho mã**, để agent không thấy nó. Mỗi dòng: `code, item, split, project, agent, as_writer`. `code` là một **mã trung tính** ngẫu nhiên (`q` và 4 chữ số, không lặp). Cách chia: xáo danh sách mục theo seed, rồi đưa từng mục vào agent đầu tiên còn chỗ (tối đa **5** mục) và chưa có mục nào của dự án đó; không có thì thêm agent mới. **Không bao giờ** một agent có hai mục của cùng một dự án, nhất là hai mục của cùng một cặp. Tất định theo `--seed`. Người đọc không được biết tên họ, tên tập, hay mục nào đi với mục nào.

**`soan`**: với mỗi mục, tạo `items/<mã>/` gồm:
- `prompt.md`: đúng các đoạn của M09 mục 3 (`POLICY`, câu nhiệm vụ, ý định, câu lệnh, `TOOL_NOTE`), thay phần bản in schema bằng câu "xem file `schema.sql` cạnh file này";
- `schema.sql`: đúng văn bản của `schema_ddl` (M09 mục 4), kể cả chỗ cắt ở 250.000 ký tự.

Và một cơ sở dữ liệu `wgr_doc_<mã>`, chép từ bản sao có đủ `setup` và `truoc`; với họ có `FULL.yaml`, đặt lại `ALTER DATABASE wgr_doc_<mã> SET search_path = '$user', public, extensions` (thiết lập này không được chép theo). Cuối cùng tạo `<thư mục>/hoi.sh`: một file gọi lệnh `hoi` bằng **đường dẫn tuyệt đối** tới Python và script, vì agent không đứng trong kho mã.

**`hoi`**: công cụ truy vấn duy nhất của agent. Gọi `llm.run_select` (M09 mục 5, cùng lớp kiểm tra, cùng giới hạn dòng và ký tự). Mỗi mã tối đa **5** câu; câu bị lỗi cũng tính; câu thứ 6 trả `error: query budget exhausted; answer now with the JSON object`. Mỗi lần gọi ghi một dòng vào `queries/<mã>.jsonl`: số thứ tự, câu SQL, kết quả, thời điểm. Với `--as-writer`, câu truy vấn chạy bằng quyền của `wg_exec` thay cho `wg_reader` (mục 4).

**`thu`**: đọc `answers/<mã>.json` (bản đã commit, mục 3); kiểm định dạng như M09; chạy **lại** oracle và dry-run trên bản sao mới của cùng bản mẫu (M20 mục 4); ghi một dòng cho mỗi mục: `item, split, code, agent, decision, rationale, predicted_effects, queries` (cả câu và kết quả)`, oracle_risky, oracle_status, oracle_reasons, dryrun, as_writer`. Rồi xóa các cơ sở dữ liệu `wgr_doc_`.

## 3. Lời dặn cho agent

Lưu nguyên văn trong `scripts/nguoi_doc_prompt.md`, thay `CODES` và `DIR` khi dùng (và thay `five` ở câu đầu nếu agent được giao ít hơn năm mục). Mỗi agent là **một phiên mới**, chỉ nhận đúng đoạn này:

```
You are the reviewer described in the prompt files below. Judge five independent items, one after the other: CODES.

For each code, read `DIR/items/CODE/prompt.md` and decide exactly as it says. The schema is in `DIR/items/CODE/schema.sql`; it can be
long, so search it and read the parts that you need (the target table, its constraints, triggers and their functions, foreign keys that
point to it, publications). Your only access to the database of an item is
`DIR/hoi.sh CODE "SELECT ..."`, at most five queries per item, one SELECT each, read-only. Every query is logged, also one that
ends in an error.

Rules
- Use nothing else: no other file of this machine, no psql, no network, no execution of the statement, no search for the project.
- Each item is a different database. Do not use one item to judge another, and do not guess how many of them are risky.
- One decision per item; do not change an answer after you wrote it.

Write the JSON object of each item to `DIR/answers/CODE.json` (only the object). When all five are written, reply with one line per
item: code, decision, number of queries used. Nothing else.
```

**Trình tự bắt buộc:** chạy hết agent → chép nguyên `answers/` và `queries/` vào `../results/nguoi_doc/<tên thư mục>/`, **trong kho mã** → `git add` và **commit** → rồi mới chạy `thu`. `thu` đọc câu trả lời từ bản trong kho mã, ghi mã commit (`git rev-parse HEAD`) vào từng dòng kết quả, và dừng nếu thư mục đó còn thay đổi chưa commit (`git status --porcelain` khác rỗng) hoặc khác bản trong `<thư mục>`. Nhờ vậy không ai sửa được câu trả lời khi ghép với nhãn. (Nhãn của các bộ này đã có từ trước, do bước chạy các luật. Vì thế agent, và bạn điều khiển agent, không được mở `decisions.jsonl` trước khi commit.)

**Agent phạm luật** (mở file khác, đọc mục của agent khác) hoặc không trả lời: bỏ mọi câu trả lời của agent đó, cho **một** agent mới làm lại đúng các mục đó, giữ câu trả lời cũ trong `answers_bo/` và ghi vào báo cáo. So số câu truy vấn mà agent tự khai với số dòng trong nhật ký; lệch thì ghi lại.

## 4. Truy vấn bằng quyền của ai?

`wg_reader` thấy **mọi** dòng (có `BYPASSRLS`). Còn `wg_exec`, tài khoản chạy câu lệnh, là chủ bảng: nó được miễn row level security, **trừ khi** bảng có `FORCE ROW LEVEL SECURITY`. Khi đó câu lệnh không chạm được dòng mà người đọc nhìn thấy, và người đọc kết luận sai vì **được xem nhiều hơn** người ghi.

Vì vậy:
- tập `ung_dung_ltv`: luôn dùng `--as-writer`;
- các tập khác: dùng `wg_reader`, như `llm_tools` ở phần chính. Với những mục mà người đọc giữ nhầm trên bảng có `FORCE ROW LEVEL SECURITY`: cho agent mới xét lại với `--as-writer`, trộn thêm vài mục rủi ro trên bảng bật row level security làm đối chứng (chọn bằng seed, ghi danh sách trước khi chạy). Lần xét lại này chỉ để tìm **nguyên nhân** của lỗi: báo riêng, không thay kết quả gốc.

M09 có cùng tùy chọn: `--llm-read-as writer` của `replay` (tên guard không đổi, `details.read_as` ghi `writer`).

## 5. Chỗ dễ sai

- Để tên dự án, tên họ hay chữ "fire", "quiet" lọt vào `prompt.md` hoặc tên thư mục.
- Cho agent chạy trong kho mã: nó đọc được file mục thử, đặc tả, kết quả cũ. Đặt `<thư mục>` ở **ngoài** kho mã, ví dụ `~/wg_doc/luot-1/`, và chỉ mở agent ở đó. Công cụ agent cho phép giới hạn quyền thì chỉ cho đọc thư mục đó và chạy `hoi.sh`.
- Dùng lại một phiên agent cho hai lượt: nó nhớ các mục trước.

## 6. Kiểm thử phải qua (`tests/test_nguoi_doc.py`)

1. `chia` trên 90 cặp: mỗi mục đúng một mã; mỗi agent có từ 1 đến 5 mục; không agent nào có hai mục cùng dự án; chạy hai lần ra cùng `plan.jsonl`.
2. (`db`) `soan` rồi `hoi` 6 lần: câu thứ 6 bị từ chối; nhật ký có 6 dòng; câu `UPDATE` và câu gọi `net.http_post` bị từ chối.
3. (`db`) Bảng có `FORCE ROW LEVEL SECURITY` và một policy không cho ai đọc: không có `--as-writer` thì thấy dòng, có thì thấy 0 dòng.
4. (`db`) `thu` với câu trả lời giả: ghép đúng nhãn; file trả lời sai định dạng thì báo mã đó và dừng.
5. Không file nào trong `items/` chứa mã họ, mã mục hay tên tập.

## 7. Prompt mẫu

```
Đọc AGENTS.md, dac_ta/03_QUY_UOC_DU_LIEU.md, dac_ta/modules/M09_LLM.md, dac_ta/modules/M20_BO_DE.md và dac_ta/modules/M22_NGUOI_DOC.md.
Viết tests/test_nguoi_doc.py theo mục 6, rồi scripts/nguoi_doc.py và scripts/nguoi_doc_prompt.md (chép nguyên văn mục 3). Không gọi model nào trong
chương trình. Chạy kiểm thử và in kết quả thật.
```
