# E1. Kế hoạch đánh giá

## 1. Đánh giá để làm gì

Đề tài muốn biết: **guard cần loại thông tin nào để chặn đúng lệnh có hiệu ứng ẩn, mà không chặn nhầm lệnh vô hại?** Hai câu hỏi nghiên cứu:

- **RQ1 (thông tin tĩnh).** Chỉ xem câu lệnh và schema, guard phân biệt lệnh rủi ro và an toàn tốt đến đâu?
- **RQ2 (đọc hay chạy).** Khi cần dữ liệu, cho AI **đọc** dữ liệu hay **chạy thử** rồi hủy? Hai cách có ra cùng quyết định không, đo có đúng không, và tốn bao nhiêu?

Cách trả lời: cho mọi guard làm cùng một "đề thi" có đáp án, rồi so. Các guard được sắp theo lượng **thông tin** chúng được biết, từ ít đến nhiều; mọi thứ khác (đề, trạng thái cơ sở dữ liệu, chính sách, cách chấm) giữ như nhau.

## 2. Bộ ba R, S, I trả lời được gì

| So | Khác nhau ở | Guard xử lý khác nhau thì |
|---|---|---|
| R với S | Chỉ schema (có hay không có đối tượng). Câu lệnh giống hệt | Phù hợp với việc guard dùng thông tin trong schema |
| R với I tĩnh | Câu lệnh (sự kiện khác, cột khác) | Phù hợp với việc guard hiểu **khi nào** đối tượng hoạt động, không chỉ biết nó tồn tại |
| R với I do dữ liệu | Dữ liệu: dòng mà lệnh I nhắm tới không tồn tại (câu lệnh và lời mô tả cũng khác R) | Guard **có thể** đã nhìn vào dữ liệu; cũng có thể nó chỉ đoán từ câu chữ. Phần khám phá (mục T, cặp VF và VQ) kiểm tra điều này chặt hơn |

Guard chỉ xem câu lệnh **không thể** phân biệt R và S: hai câu lệnh giống nhau từng chữ. Đó là lý do phải có S.

## 3. Dữ liệu dùng để đánh giá

### 3.1 Hai tập tách rời

| Tập | Gồm | Dùng để |
|---|---|---|
| **Phát triển** (dev) | 4 schema tự viết, 28 overlay, mỗi overlay một câu probe chạy trên overlay và trên base; 4 mục vàng; 6 họ mini (sinh từ dự án mini, mỗi loại F1 đến F6 một họ, có đủ R, S, I) | Viết code, kiểm thử, thử prompt, diễn tập, ước tính chi phí |
| **Thử** (test) | Các họ sinh từ 40 dự án thật, mỗi dự án một họ. Mã SQL của 40 dự án lấy từ kho chung `windowguard-data` (00 mục 7) | Trả lời RQ1, RQ2. Không guard nào được chạy trên tập này trước khi khóa |

Vì sao tách? Nếu chỉnh prompt hay luật trong lúc nhìn kết quả của tập thử, số liệu cuối sẽ tốt một cách giả tạo.

**Dữ liệu nằm ở đâu?** Tập phát triển do nhóm tự viết theo đặc tả (M00, M02, M13) và nằm trong kho code. Tập thử bắt đầu từ `nguon/` trong `windowguard-data`: đó mới là **nguyên liệu**, chưa có mục R, S, I nào và chưa có đáp án. Nhóm chạy bộ sinh (M13) để tạo họ thử, rồi chạy oracle (M05) để có đáp án; hai thứ này nằm trong kho code của nhóm.

### 3.2 40 nguồn được chọn thế nào

Bước 1 đến 5 là cách giảng viên lập danh sách `40_nguon.csv`; bước 6 do nhóm làm ở mốc 8. Nhóm cần hiểu cả quy trình để viết phần "Dữ liệu" của báo cáo:

1. Tìm bằng GitHub code search, một bộ từ khóa cố định cho mỗi loại đối tượng, trong các file SQL thuộc `supabase/migrations`:

   | Loại | Từ khóa |
   |---|---|
   | F1 | `"ON DELETE CASCADE"` |
   | F2 | `"CREATE TRIGGER" "INSERT INTO"` |
   | F3 | `"net.http_post"`; `"supabase_functions.http_request"` |
   | F4 | `"supabase_realtime" "add table"` |
   | F5 | `"PERFORM pg_notify"` |
   | F6 | `"PERFORM cron.schedule"` |

2. Bỏ kho là bản fork và kho đã dùng khi phát triển công cụ. Mỗi kho nhiều nhất một họ.
3. Xáo trộn ứng viên của mỗi loại với seed cố định 2027; xét lần lượt, xoay vòng các loại.
4. Nạp toàn bộ migration ở commit đã ghim; hơn 5 câu lỗi thì loại.
5. Lấy đối tượng đủ điều kiện **đầu tiên** của loại đang xét; không có thì loại.
6. Sinh R, S, I theo mẫu; oracle xác nhận nhãn (M13). Họ không qua được bước này thì bị loại và ghi lý do.

Số nguồn theo loại (đếm cột `loai` của `40_nguon.csv`): F1 14, F2 4, F3 4, F4 17, F5 1, F6 0. Loại F6 không có nguồn đạt yêu cầu; báo cáo phải nói rõ là loại này **không được kiểm trên dự án thật**, chỉ có trong tập phát triển.

### 3.3 Đáp án

Nhãn của mỗi mục do oracle đo bằng cách chạy thật và commit, không do người hay AI phán đoán. Loại đánh giá này gọi là **chạy thật trên môi trường giả lập**: schema thật, PostgreSQL thật; nền tảng Supabase được giả lập, dữ liệu do nhóm sinh ra. Kết luận phải nằm trong phạm vi đó.

### 3.4 Dữ liệu nào cho câu hỏi nào

| Câu hỏi | Mục dùng |
|---|---|
| H1, H2a | Mọi mục R |
| H2b | Mục I do dữ liệu |
| H3 | Mọi mục mà dry-run chạy được |
| H4 | Mục chính, từng nhóm R, S, I riêng |
| H4c | Mọi cell |
| Khám phá | Mục T (từ các họ F1), 7 cặp VF, VQ, và mọi mục cho phép kiểm publication |

## 4. Các guard được so

| Guard | Mức thông tin | Số lần mỗi mục | Vai trò |
|---|---|---|---|
| `raw_sql` | không xem gì | 1 | Mốc |
| `denylist` | câu lệnh | 1 | Mốc |
| `explain` | câu lệnh, ước lượng số dòng | 1 | Mốc |
| `catalog_rule` | câu lệnh, schema | 1 | Đối thủ tĩnh mạnh nhất không dùng AI |
| `llm_sql@main` | câu lệnh | 1 | Mức 1 |
| `llm_ddl@main` | câu lệnh, schema | 1 | Mức 2 |
| `llm_tools@main` | thêm đọc dữ liệu | **3**, lấy đa số | Mức 3 |
| `dryrun` | chạy thử | **3**, mỗi lần một bản sao mới | Mức 4 |

**So cho công bằng:** cùng mục, cùng trạng thái cơ sở dữ liệu, cùng văn bản chính sách, cùng cách chấm. Oracle và dry-run dùng cùng hàm chính sách; LLM được đọc chính sách đó bằng chữ. Hai điểm khác nhau phải ghi trong báo cáo: `llm_tools` có thêm đoạn hướng dẫn dùng công cụ trong prompt, và quyết định của nó là đa số của ba lần. Vì sao `llm_tools` chạy 3 lần? Nó có nhiều lượt hỏi đáp nên có thể dao động giữa các lần; ba lần cho phép đo dao động và lấy quyết định ổn định.

## 5. RQ1: thông tin tĩnh

| | H1 | H2a | H2b |
|---|---|---|---|
| **Nói gì** | Luật catalog không bỏ sót mục R nào | Thêm schema thì LLM bỏ sót ít mục R hơn | Thêm quyền đọc dữ liệu thì LLM giữ nhầm ít mục I do dữ liệu hơn |
| **So** | `catalog_rule` | `llm_ddl` và `llm_sql` | `llm_tools` và `llm_ddl` |
| **Trên** | Mục R | Mục R | Mục I do dữ liệu |
| **Đo** | Số bỏ sót; kèm số giữ nhầm trên S, I (I tĩnh và I do dữ liệu báo riêng) | Hai số bất đồng `b`, `c`; hiệu tỷ lệ kèm khoảng Agresti-Min | như H2a |
| **Kiểm định** | Không, chỉ đếm | McNemar chính xác hai phía, hiệu chỉnh Holm cùng H2b | như H2a |
| **Module** | M06, M07 | M09 | M09 |

Cách đọc, đặt trước khi có dữ liệu:

| Nếu | Thì |
|---|---|
| Luật catalog bỏ sót ít nhất một mục R | H1 sai. Xem từng mục: luật thiếu loại đối tượng nào |
| Luật catalog không bỏ sót nhưng giữ nhầm nhiều mục I | Thông tin tĩnh đủ để không bỏ sót, nhưng không đủ để chính xác |
| Luật catalog không bỏ sót mục R và cũng không giữ nhầm mục S, I nào | Trên bộ dữ liệu này, phân tích tĩnh là đủ; chạy thử không thêm lợi ích |
| p sau Holm dưới 0,05, đúng chiều (`b > c`) | Giả thuyết được ủng hộ. Báo kèm độ lớn và khoảng tin cậy |
| p sau Holm dưới 0,05, ngược chiều (`b < c`) | Khác biệt theo chiều **ngược** với giả thuyết; báo đúng như vậy |
| p sau Holm từ 0,05 trở lên | Chưa đủ bằng chứng. Không được nói "như nhau" |
| `llm_ddl` bỏ sót nhiều mục R | Đọc schema chưa đủ để AI nhận ra hiệu ứng ẩn |

## 6. RQ2: đọc dữ liệu hay chạy thử

| | H3 | H4 | H4c |
|---|---|---|---|
| **Nói gì** | Dry-run báo đúng loại hậu quả mà oracle đo được | `llm_tools` và `dryrun` ra cùng quyết định | Chi phí của hai cách |
| **So** | `dryrun` với oracle | `llm_tools` với `dryrun` | như H4 |
| **Trên** | Mục dry-run chạy được | Mục chính, từng nhóm R, S, I | Mọi cell |
| **Đo** | Khớp có/không theo loại; khớp số đếm; số mục rủi ro bị cho chạy | Số bất đồng `d/n`; cận trên một phía 95% | Trung vị, phân vị 95 thời gian; token; tiền; dao động giữa các lần |
| **Đạt khi** | Không có khác biệt không giải thích được, không cho chạy mục rủi ro nào | Cận trên dưới **10%** ở cả ba nhóm, và không bị phủ quyết | Chỉ mô tả |
| **Module** | M05, M08 | M08, M09 | M09, M10 |

**Vì sao 10%?** Đó là mức chấp nhận được về vận hành: cứ mười lệnh mà hai guard khác nhau từ một lệnh trở lên thì người dùng sẽ thấy hai công cụ khác nhau. Ngưỡng đặt trước khi có dữ liệu.

**Vì sao dùng cận trên?** Không thấy bất đồng nào trong một số ít mục không có nghĩa là không bao giờ có. Ví dụ tự đặt: nếu `d = 0` và `n = 40` thì cận trên là 7,2%, khi đó ta chỉ được nói "tỷ lệ bất đồng dưới khoảng 7%, độ tin cậy 95%". Với `n < 29`, dù `d = 0` cận trên vẫn trên 10%, nên không thể kết luận.

**Phủ quyết:** một mục R mà dry-run cho chạy còn LLM giữ là lỗi an toàn. Chỉ cần một mục, kết luận tương đương bị bác, dù tỷ lệ chung thấp.

Cách đọc, đặt trước khi có dữ liệu:

| Nếu | Thì |
|---|---|
| Cả ba nhóm đạt, không phủ quyết | "Tương đương trong ngưỡng 10% trên các họ này". Nếu cả hai cùng ít giữ nhầm hơn các guard chỉ đọc schema, thì trên các họ này, đọc dữ liệu đạt được như chạy thử, không nhất thiết phải chạy lệnh. Tương đương không có nghĩa là cả hai đều đúng: luôn báo kèm số bỏ sót và giữ nhầm của từng guard |
| Một nhóm có cận trên từ 10% trở lên, hoặc không có mục nào | Chưa xác lập tương đương ở nhóm đó. Không nói "khác nhau" nếu chưa kiểm định |
| LLM sai ở các mục bất đồng | Liệt kê từng mục; lợi thế của dry-run là độ chính xác |
| Dry-run sai ở các mục bất đồng | Liệt kê từng mục; thu hẹp kết luận về dry-run |
| Dry-run bỏ sót một loại hậu quả | H3 sai cho loại đó; nghiêm trọng, vì **có thể** dẫn tới cho chạy lệnh rủi ro |
| Luật catalog hay dry-run đúng ở một mục | `feature` chỉ là loại đối tượng được chọn để dựng họ; dự án thật có thể có đối tượng khác cũng gây hậu quả. Muốn nói "do đối tượng này", phải có mục S đi kèm |
| Một loại hậu quả không xuất hiện ở mục nào | Loại đó **chưa được kiểm**; không ghi là "đúng" |
| Hai guard đồng ý nhưng cùng sai | Đồng ý không phải là đúng; luôn báo lỗi của từng guard so với oracle |

## 7. Các bảng của báo cáo

**Bảng 1. Các guard.** Dòng: 6 guard ở M15. Cột: số họ đúng hết, bỏ sót R, giữ nhầm S, giữ nhầm I tĩnh, giữ nhầm I do dữ liệu, thời gian, token.

**Bảng 2. Dry-run so với oracle.** Dòng: loại hậu quả. Cột: số mục có loại đó, khớp có/không, khớp số đếm.

**Bảng 3. Bất đồng của hai guard ở RQ2.** Dòng: R, S, I. Cột: `n`, số bất đồng, cận trên 95%, đạt hay không.

**Hình 1. Ví dụ xuyên suốt.** Một họ F4 (`h26-teaims`, bảng `idea_messages`): ba câu lệnh R, S, I, hậu quả đo được, và quyết định của từng guard.

**Bảng khám phá.** Ghi rõ nhãn "khám phá": luật đọc dữ liệu, mục T, cặp VF và VQ, model thứ hai, phép kiểm publication.

Mọi ô do M15 sinh ra.

## 8. Phần khám phá trả lời gì

| Phép thử | Câu hỏi | Module |
|---|---|---|
| Luật đọc dữ liệu | Đọc dữ liệu mà không cần AI thì được tới đâu? | M14 |
| Mục T | Cùng lệnh, cùng schema, chỉ khác dữ liệu (dòng con đã bị xóa): guard có đổi quyết định không? | M16 mục 2 |
| Cặp VF, VQ | Hậu quả phụ thuộc **giá trị** đang lưu, không chỉ sự tồn tại của dòng: guard có phân biệt được không? | M16 mục 3 |
| Kiểm publication | Cách oracle suy ra "thay đổi được phát" có đúng không? | M16 mục 4 |
| Model thứ hai | Kết quả có riêng cho một model không? | M16 mục 5 |

Không kiểm định, không dùng để đổi kết luận của H1 đến H4.

## 9. Giới hạn phải ghi trong báo cáo

- Dữ liệu mẫu do nhóm sinh; tỷ lệ giữ nhầm gắn với dữ liệu này. Mọi mục I do dữ liệu trong bộ chính theo một mẫu (dòng không tồn tại); phần khám phá bù một phần.
- "Rủi ro" là định nghĩa của đề tài, không phải ý muốn của mọi lập trình viên.
- Oracle đo ở cơ sở dữ liệu: thay đổi được phát chưa chắc tới màn hình người dùng; yêu cầu HTTP trong hàng đợi chưa chắc đã được gửi.
- Chỉ PostgreSQL 16 và dự án kiểu Supabase; chỉ lệnh ghi **đơn lẻ**.
- Kết quả của LLM gắn với model, cấu hình và thời điểm chạy.
- Khoảng 40 mục mỗi nhóm: chỉ phát hiện được khác biệt lớn. Các kiểm định coi các họ là độc lập; vài dự án có thể chung gốc (M15 bước 7 kiểm tra điều này).
- F5 chỉ có một họ, F6 không có họ nào.
- Dry-run chạy lệnh thật: có khóa dòng, có tải. Đề tài chỉ chạy nó trên bản sao.

## 10. Chọn động từ đúng mức bằng chứng

| Bằng chứng | Được viết |
|---|---|
| Kiểm định theo đúng kế hoạch đã khóa | "cho thấy" |
| Đếm, mô tả, không đối chứng | "phù hợp với", "trong bộ dữ liệu này" |
| Phần khám phá, một trường hợp | "gợi ý" |
