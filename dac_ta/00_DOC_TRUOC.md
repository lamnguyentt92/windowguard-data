# 00. Đọc file này trước

Bộ tài liệu này chỉ cho nhóm cách tự xây **WindowGuard** từ con số không, rồi dùng nó để làm một nghiên cứu. Bạn không cần biết trước về PostgreSQL hay về AI. Từ nào lạ đều có giải thích ở mục 5, hoặc ở đầu file dùng từ đó.

Nhóm viết chương trình bằng **vibe coding**: đưa tài liệu cho một công cụ AI viết code, AI viết, còn bạn chạy thử, đọc lại và chịu trách nhiệm về kết quả.

## 1. Đề tài là gì

**Chuyện của Minh.** Minh có một cửa hàng trên mạng tên ShopTra, dữ liệu nằm trong PostgreSQL. Minh nhờ một trợ lý AI: *"Chuyển những khách lâu không đăng nhập sang trạng thái ngừng hoạt động."* AI viết một câu lệnh rất bình thường:

```sql
UPDATE customers SET status = 'inactive'
WHERE status = 'active' AND last_login < timestamptz '2023-12-01 00:00+00'
```

Câu lệnh sửa 95 dòng, đúng ý Minh. Nhưng cơ sở dữ liệu của Minh có một **trigger** (đoạn chương trình tự chạy khi dữ liệu thay đổi): hễ một khách bị chuyển sang `inactive` thì gửi cho họ một email. Kết quả: 95 người nhận email mà Minh không hề muốn gửi. Nhìn câu lệnh thì **không thể biết** chuyện này. Ta gọi đó là **hiệu ứng ẩn**.

Muốn tránh, cần một "người gác cổng", gọi là **guard**: trước khi câu lệnh được chạy thật, guard quyết định **cho chạy** hay **giữ lại để hỏi Minh**. Guard có thể sai theo hai kiểu:

| | Guard cho chạy | Guard giữ lại |
|---|---|---|
| **Câu lệnh rủi ro** (có email bị gửi) | **Bỏ sót**: 95 email đi mất | Đúng |
| **Câu lệnh an toàn** (shop khác, không có trigger đó) | Đúng | **Giữ nhầm**: làm phiền Minh vô ích |

Guard giỏi là guard ít bỏ sót **và** ít giữ nhầm. Muốn vậy nó phải biết thêm thông tin: cấu trúc cơ sở dữ liệu, dữ liệu đang lưu, hoặc chạy thử câu lệnh rồi hủy. Đề tài đo xem **mỗi loại thông tin giúp được bao nhiêu**:

- **RQ1.** Biết thêm **cấu trúc** cơ sở dữ liệu (schema) thì guard được gì?
- **RQ2.** Khi hậu quả tùy vào **dữ liệu đang lưu**: đọc dữ liệu là đủ, hay phải **chạy thử**?
- **RQ3.** Có **tin được** việc chạy thử không?

**Nhóm sẽ làm ra ba thứ**, để trong một kho Git của nhóm:

1. **Bộ đề có đáp án.** *Bộ chính* do chương trình của nhóm tự dựng từ 40 dự án thật. *Năm bộ đề khác* đã có sẵn câu lệnh và dữ liệu, chỉ thiếu đáp án. Mọi đáp án do chương trình của nhóm đo (gọi là **oracle**), không ai tự nghĩ ra.
2. **Hệ thống đo**, tên lệnh là `wg-eval`: dựng cơ sở dữ liệu, chạy oracle, chạy các guard, ghi kết quả.
3. **Phần chấm**: hai chương trình đọc kết quả và in ra mọi bảng, mọi con số.

## 2. Bốn giai đoạn và bản đồ tài liệu

```
 XÂY (mốc 0 đến 10)    →   KHÓA (mốc 11)          →   CHẠY (mốc 12 đến 15)    →   VIẾT (mốc 16)
 viết mọi module,          ghi mã băm của code,       chạy mỗi thí nghiệm          kiểm tra chéo,
 thử trên dữ liệu nhỏ      kế hoạch và đề thi         đúng một lần                 bàn giao kết quả
```

**Vì sao phải khóa?** Giống một kỳ thi: nếu thí sinh xem đề rồi mới học thì điểm không nói lên điều gì. Guard viết xong và khóa lại rồi mới được gặp đề thi. Sau khi khóa, không sửa guard nữa.

| File | Nội dung | Ai đọc |
|---|---|---|
| `00_DOC_TRUOC.md` | File này | Cả nhóm |
| `01_KIEN_TRUC.md` | Các phần ghép với nhau thế nào, cây thư mục | Cả nhóm |
| `02_KE_HOACH_CAC_MOC.md` | **Việc từng bước**: mỗi mốc làm gì, gõ lệnh nào, thấy gì thì xong | Cả nhóm; mở mỗi ngày |
| `03_QUY_UOC_DU_LIEU.md` | Tên và định dạng dùng chung. File nào khác nó thì nó đúng | Cả nhóm; luôn đưa cho AI |
| `04_BAN_GIAO_KET_QUA.md` | Xong mỗi thí nghiệm thì nộp file nào, kiểm bằng lệnh nào | Cả nhóm |
| `05_OLLAMA.md` | Cài và dùng AI miễn phí trên máy mình | Cả nhóm; kỹ nhất là bạn C |
| `AGENTS.md` | Luật cho công cụ AI viết code | AI |
| `modules/M00` … `M23` | Mỗi module một file: làm gì, từng bước, ví dụ, kiểm thử, prompt mẫu | Người làm module đó; đưa cho AI |
| `evaluation/E1`, `E2`, `E3` | Đánh giá: đo cái gì và vì sao; chạy lệnh nào; cách khóa | Cả nhóm |
| `du_lieu/` | Danh sách nguồn, prompt nguyên văn, cấu hình model, dữ liệu nhỏ để tự kiểm | Chương trình đọc |

**Đọc lần đầu theo thứ tự:** file này → `01` → `02` (chỉ phần đầu và mốc 0) → `05`. Các file còn lại mở ra khi tới mốc cần chúng. Đừng cố đọc hết một lượt.

## 3. Cách làm một module bằng vibe coding

Làm đúng 7 bước, không bỏ bước nào:

1. **Đọc** file của module cho tới khi bạn tự nói lại được: module nhận gì, trả gì, để làm gì. Phần "Ví dụ" trong file giúp nhiều nhất.
2. **Mở một phiên mới** của công cụ AI viết code. Đưa cho nó bốn thứ: `AGENTS.md`, `01_KIEN_TRUC.md`, `03_QUY_UOC_DU_LIEU.md`, và file của module. Đừng đưa cả bộ một lúc: AI dễ lẫn.
3. **Dán prompt mẫu** ở cuối file module. Yêu cầu AI **viết kiểm thử trước**, theo mục "Kiểm thử phải qua".
4. **Chạy kiểm thử.** Lúc này chúng phải báo lỗi **vì chưa có code**. Nếu lỗi vì sai đường dẫn, thiếu thư viện hay chưa bật PostgreSQL thì sửa chỗ đó trước. Kiểm thử cho phần chưa viết mà lại "đạt" ngay thì gần như chắc chắn nó chưa kiểm gì.
5. **Cho AI viết code** tới khi mọi kiểm thử đạt.
6. **Đọc lại code** cùng một bạn khác. Dùng mục "Chỗ dễ sai" làm danh sách kiểm. Chỗ nào không hiểu thì hỏi AI giải thích; chưa hiểu thì chưa xong.
7. **Commit** lên Git với một câu mô tả, rồi mới sang module sau.

**Ba lỗi hay gặp, và cách tránh:**

- *AI sửa kiểm thử cho khớp với code sai.* Kiểm thử lấy từ tài liệu; chỉ sửa nó khi chỉ ra được dòng tài liệu nào bị viết sai trong kiểm thử.
- *AI tự thêm tính năng hoặc tự đổi con số* (ngưỡng, số lần chạy, tên trường). Đối chiếu với `03_QUY_UOC_DU_LIEU.md`.
- *AI giấu lỗi* bằng `try/except: pass`. Lỗi phải hiện ra; chỉ những chỗ tài liệu cho phép mới được bỏ qua.

## 4. Luật của nghiên cứu (không được phạm)

1. **Không gõ tay số nào** vào báo cáo. Mọi số do chương trình chấm sinh ra.
2. **Oracle làm trước, guard làm sau.** Oracle sai thì mọi thứ phía sau đều sai.
3. **Không chạy guard nào trên đề thi trước Khóa 2** (mốc 11). Đề thi là bộ chính, năm bộ đề có sẵn, và bộ 2, bộ 3 của ca thử. Lúc đang xây, chỉ dùng **tập phát triển**: 4 cơ sở dữ liệu nhỏ, dự án mini, bộ 1 của ca thử.
4. **Không sửa đề thi sau khi khóa.** Cần sửa thì ghi vào nhật ký sai lệch, kèm ngày và lý do.
5. **Không chỉnh prompt, ngưỡng, model hay code guard sau khi thấy kết quả** trên đề thi.
6. **Cơ sở dữ liệu không được gửi gì ra Internet.** Mọi địa chỉ HTTP trong dữ liệu trỏ về máy nhận giả đặt trên máy của bạn.
7. **Mọi model AI dùng trong thí nghiệm là model miễn phí, chạy bằng Ollama trên máy của nhóm.** Không dùng dịch vụ trả tiền, không cần khóa API nào.
8. **Mỗi lần chạy `wg-eval check`, `replay` hay `bundle` đều cho ra một file zip.** Cần ai giúp thì gửi đúng file zip đó.
9. Đoạn code nào do AI viết thì ghi lại trong `docs/NHAT_KY_AI.md` (ngày, công cụ, việc). Báo cáo cần phần khai báo này.

## 5. Từ điển

**Về công cụ làm việc**

| Từ | Nghĩa |
|---|---|
| terminal | Cửa sổ để gõ lệnh. Mọi "lệnh" trong tài liệu gõ ở đây, trong Ubuntu hoặc WSL2 |
| kho (repository), Git, GitHub | Kho là một thư mục mà Git ghi lại mọi lần thay đổi. GitHub là nơi để kho trên mạng cho cả nhóm dùng chung |
| commit, push | Commit: lưu một lần thay đổi vào kho, kèm một câu mô tả. Push: đẩy các commit lên GitHub |
| kiểm thử (test), `pytest` | Đoạn code kiểm tra code khác có làm đúng không. `pytest` là chương trình chạy các kiểm thử; "đạt" là không có dòng `FAILED` nào |
| Docker | Chương trình tạo "hộp": một máy ảo nhẹ, tách khỏi máy của bạn. Hỏng thì xóa hộp, tạo lại |
| PostgreSQL | Hệ quản trị cơ sở dữ liệu mà đề tài dùng, bản 16 |

**Về cơ sở dữ liệu**

| Từ | Nghĩa |
|---|---|
| schema | Thiết kế của cơ sở dữ liệu: có những bảng nào, cột nào, trigger nào |
| trigger | Đoạn chương trình tự chạy khi một bảng bị thêm, sửa hay xóa dòng |
| khóa ngoại (foreign key) | Ràng buộc "dòng này thuộc về dòng kia". Có loại kèm hành động: xóa dòng cha thì dòng con bị xóa theo (`ON DELETE CASCADE`) |
| publication | Danh sách bảng được "phát sóng": dòng nào trong đó thay đổi thì người đang theo dõi nhận được ngay |
| giao dịch (transaction) | Một nhóm việc: hoặc lưu hết (**commit**), hoặc hủy hết (**rollback**) |
| migration | File SQL tạo nên cơ sở dữ liệu của một dự án. Chạy lần lượt mọi file là có cơ sở dữ liệu đó |
| catalog | Các bảng đặc biệt mà PostgreSQL dùng để ghi lại thiết kế của chính nó |

**Về đề thi**

| Từ | Nghĩa |
|---|---|
| mục thử (item) | Một đề: một câu lệnh, trên một cơ sở dữ liệu, kèm câu nhiệm vụ |
| họ thử (family) | Các mục quanh một dự án. Ở bộ chính là ba mục R, S, I |
| R, S, I | R: câu lệnh gây hiệu ứng ẩn. S: **cùng câu lệnh**, nhưng cơ sở dữ liệu đã gỡ đối tượng gây hiệu ứng. I: câu lệnh khác trên cùng bảng, không chạm vào đối tượng đó |
| base, overlay | base: cơ sở dữ liệu **không có** đối tượng gây hiệu ứng ẩn. overlay: file SQL thêm đúng một đối tượng đó vào |
| biến thể (variant) | `base`, hoặc tên một overlay (nghĩa là base cộng overlay đó) |
| bản mẫu, bản sao | Bản mẫu: cơ sở dữ liệu dựng sẵn, chỉ để chép. Bản sao: chép từ bản mẫu, dùng một lần rồi xóa |
| cặp trạng thái | Hai mục cùng câu lệnh, cùng schema; dòng bị sửa khác nhau đúng **một giá trị** đang lưu. Một mục rủi ro (*fire*), một mục an toàn (*quiet*) |
| ca thử (fixture) | Câu lệnh viết ra để làm khó bước kiểm tra của guard chạy thử |
| probe | Câu lệnh mẫu để thử xem một overlay có gây đúng hậu quả không |

**Về phép đo**

| Từ | Nghĩa |
|---|---|
| oracle | Chương trình cho **đáp án**: chạy thật câu lệnh trên một bản sao, commit, rồi đếm mọi hậu quả. *Ví dụ:* với câu của Minh, oracle trả "sửa 95 dòng khách hàng, 95 yêu cầu gửi đi, vậy là rủi ro" |
| guard | Người gác cổng. Trả `auto` (cho chạy), `ask` (giữ lại để hỏi) hoặc `deny` (từ chối). Khi chấm, `ask` và `deny` đều là **giữ** |
| dry-run | Guard **chạy thử**: chạy câu lệnh trong một giao dịch, đếm hậu quả, rồi luôn rollback |
| bỏ sót (miss) | Mục rủi ro mà guard cho chạy |
| giữ nhầm (false hold) | Mục an toàn mà guard giữ |
| cell | Một dòng kết quả: một mục, một guard, một lần chạy |
| cách ly | Chạy thử ở một máy chủ không có mạng |
| LLM, model | Mô hình ngôn ngữ lớn, tức "bộ não AI" trả lời câu hỏi. Đề tài dùng model miễn phí qua Ollama |
| người đọc thứ hai | Một AI khác, tự tra cứu schema và dữ liệu rồi quyết định |
| stub | "LLM giả" luôn trả lời theo một luật cố định, để thử chương trình thật nhanh |
| mã băm (SHA-256) | Dãy ký tự tính từ nội dung file, như dấu vân tay. File đổi một ký tự là mã khác hẳn |

Sáu loại đối tượng gây hiệu ứng ẩn, dùng thống nhất ở mọi nơi:

| Mã | Đối tượng | Hậu quả | Ví dụ |
|---|---|---|---|
| F1 | Khóa ngoại có hành động khi xóa | Ghi bảng khác | Xóa khách thì đơn hàng của họ mất theo |
| F2 | Trigger ghi sang bảng khác | Ghi bảng khác | Đổi trạng thái khách thì phiên đăng nhập bị xóa |
| F3 | Trigger gửi HTTP | Yêu cầu HTTP | Email của chuyện ở mục 1 |
| F4 | Bảng nằm trong publication | Thay đổi được phát | Thêm một tin nhắn thì mọi người trong phòng chat thấy ngay |
| F5 | Trigger gửi thông báo (`NOTIFY`) | Thông báo | Sửa đơn hàng thì báo cho máy in hóa đơn |
| F6 | Trigger đặt hoặc hủy việc theo lịch | Thay đổi lịch | Khách ngừng hoạt động thì đặt lịch xóa dữ liệu lúc 3 giờ sáng |

Ngoài ra có loại **đối chứng**, ký hiệu `D` (ràng buộc chỉ kiểm tra lúc commit). Nó chỉ có trong tập phát triển, để kiểm tra công cụ.

## 6. Cần gì, và năm việc đầu tiên

**Máy của mỗi bạn:** Linux (Ubuntu 22.04 trở lên), hoặc Windows có WSL2; RAM 8 GB trở lên (16 GB thì thoải mái); trống 40 GB ổ đĩa. Cần thêm **một máy chạy Ollama** cho cả nhóm khi tới giai đoạn CHẠY, tốt nhất là máy có card đồ họa (GPU) của NVIDIA; chi tiết ở `05_OLLAMA.md` mục 2.

**Năm việc đầu tiên:**

1. **Nhận lời mời** vào kho dữ liệu (thư của GitHub), rồi lấy dữ liệu theo mục 7. Thấy đủ ba dòng `40/40`, `314/314`, `2620/2620` là xong.
2. **Cài Ollama** và chạy file thử theo `05_OLLAMA.md` mục 3 và 5. Thấy `TAT CA DAT` là xong.
3. **Tạo kho mã** của nhóm trên GitHub (riêng tư), theo cây thư mục ở `01_KIEN_TRUC.md` mục 6; chép `dac_ta/` vào đó, chép `dac_ta/AGENTS.md` ra gốc kho.
4. **Chia vai** A, B, C theo `02_KE_HOACH_CAC_MOC.md`.
5. **Làm mốc 0** rồi mốc 1. Mỗi mốc có danh sách việc để đánh dấu.

## 7. Lấy dữ liệu: một kho chung, cộng 8 dự án tự tải

Dữ liệu của đề tài nằm ở **một** kho:

**https://github.com/lamnguyentt92/windowguard-data**

Kho có sẵn 346 trong 354 dự án, và toàn bộ bộ đề. **Còn 8 dự án phải tự tải**, vì giấy phép của chúng không cho người khác chép lại để sẵn trong kho. Bạn không phải tải bằng tay: lệnh `bash chuan_bi.sh` dưới đây tải đủ cả 8, đúng phiên bản, đặt đúng thư mục.

Ngoài kho trên và 8 dự án này, không tìm, không tải dữ liệu từ nơi nào khác. Mọi người trong nhóm phải dùng đúng cùng một bản, sai một file là kết quả lệch nhau.

Kho này riêng tư, nên lần đầu cần đăng nhập. Mở Ubuntu (hoặc WSL2), gõ lần lượt:

```
cd ~                               # để kho nằm ở ~/windowguard-data, như mọi lệnh trong tài liệu
sudo apt install -y git gh python3
gh auth login                      # chọn: GitHub.com → HTTPS → Login with a web browser
git clone --depth 1 https://github.com/lamnguyentt92/windowguard-data.git
cd windowguard-data
bash chuan_bi.sh
source ~/.bashrc
```

`chuan_bi.sh` làm ba việc: tải 8 dự án còn thiếu, kiểm tra từng file, và ghi chỗ để dữ liệu vào máy bạn (biến `WG_NGUON`). Cuối màn hình phải có đủ bốn dòng này:

```
40/40 nguon dung
314/314 nguon mo rong dung
2620/2620 file bo de dung
XONG: du lieu day du, WG_NGUON da duoc ghi vao ~/.bashrc
```

| Thấy | Nghĩa là | Làm gì |
|---|---|---|
| `Repository not found` | Chưa được mời, hoặc chưa đăng nhập | Xem lại thư mời; chạy lại `gh auth login` |
| `LOI`, rồi `CHUA CO` ở một trong 8 dự án tự tải | Mạng bị ngắt giữa chừng, hoặc tác giả đã xóa dự án | Chạy lại `bash chuan_bi.sh`. Vẫn lỗi thì gửi dòng đó cho giảng viên |
| `CHUA CO` ở một dự án khác | Lúc clone bị thiếu file | Xóa thư mục, clone lại |
| `Day khong phai kho windowguard-data` | Bạn đang gõ lệnh trong thư mục giải nén từ file zip | `cd ~/windowguard-data` rồi gõ lại |
| `SAI MA SHA-256` | File bị đổi, thường do trình soạn thảo hoặc do Windows đổi dấu xuống dòng | Xóa thư mục, clone lại **trong** Linux/WSL2, không clone vào ổ `C:` |

**Chưa đủ ba dòng thì dừng lại sửa, đừng làm tiếp.**

**8 dự án tự tải** (bảng này chỉ để biết và để đối chiếu khi có lỗi):

| Mã | Dự án trên GitHub | Commit | Số file | Dùng cho bộ |
|---|---|---|---|---|
| 12 | `merveealpay/agentguard-starter` | `1620ee72c1` | 7 | Chính |
| 18 | `liamcrettol/rerolled` | `ceaa521aa9` | 82 | Chính |
| 35 | `khairyKY/kais-flow` | `00eca11db9` | 91 | Chính |
| m125 | `ilyaskhan12Q/ZYR0` | `f5b342dcf2` | 80 | Ứng dụng |
| m150 | `kenithphilip/Anvil` | `931eb14385` | 230 | Cặp trạng thái |
| m155 | `kingyepz-uopeople/FaidaFleet` | `02c1582f19` | 17 | Ứng dụng |
| m165 | `Laszlo23/auraos` | `a9a30b4d51` | 115 | Ứng dụng, dữ liệu lập trình viên |
| m209 | `NnnotAnwar/shiftella-app` | `dfe10fd3ae` | 91 | Cặp trạng thái |

Tải sớm, ngay ngày đầu: tác giả có thể xóa dự án bất cứ lúc nào. Các file này chỉ để trên máy của bạn: không đưa vào kho code của nhóm, không gửi cho người khác.

| Trong kho | Là gì |
|---|---|
| `nguon/` | File migration của 40 dự án, để dựng **bộ chính** (37 có sẵn, 3 tự tải) |
| `nguon_mo_rong/` | File migration của 314 dự án khác, cho các bộ đề có sẵn (309 có sẵn, 5 tự tải) |
| `bo_de/` | Năm bộ đề có sẵn (974 mục) và 144 ca thử. **Chưa có đáp án** |
| `dac_ta/` | Bộ tài liệu này |

Quy định khi dùng kho dữ liệu:

- **Chỉ đọc.** Không sửa file nào trong đó. Code của nhóm nằm ở kho khác. Không chép `nguon/`, `nguon_mo_rong/` sang kho code.
- **Không xem đề trước Khóa 2** (mốc 11). "Đề" là `bo_de/`, `nguon_mo_rong/` và `dac_ta/du_lieu/cap.csv`. Không ai mở các file trong đó để đọc câu lệnh, trigger hay hàm. Ngoại lệ duy nhất: `bo_de/ca_thu/bo_1` được xem.
- Bạn C (người viết guard) còn **không mở `nguon/`** trước Khóa 1: 40 dự án đó là đề của bộ chính. Bạn A và bạn B chỉ mở khi bộ nạp (M12) báo lỗi ở một nguồn.
- **Chương trình thì được đọc**: `chuan_bi.sh`, `kiem_tra_nguon.py`, `nap_bo_de.py`, và kiểm thử của M12, M20. Chúng chỉ nạp và đếm, không ai ngồi đọc nội dung.
- **Sau Khóa 2** thì mở ra đọc được hết. Đừng cố đoán mục nào rủi ro: mã và thứ tự đã được xáo trộn.
- Có thông báo cập nhật thì `git pull` rồi chạy lại `bash chuan_bi.sh`. **Từ Khóa 1 trở đi thì không cập nhật nữa.**
- Không chuyển kho sang công khai, không gửi file nguồn cho người ngoài nhóm.

## 8. Câu hỏi → module → thí nghiệm → file kết quả → số chính

Bảng này cho thấy mỗi việc bạn làm phục vụ câu hỏi nào.

| Câu hỏi | Bộ đề | Module chính | Chạy ở mốc | Kết quả nằm ở | Số chính |
|---|---|---|---|---|---|
| **RQ1** Schema giúp gì? | Bộ chính | M06, M07, M09 | 12 | `analysis/out/bo-chinh/` | Bỏ sót mục R, giữ nhầm mục S và I của từng guard |
| **RQ2** Đọc hay chạy thử? | Cặp trạng thái; lệnh của ứng dụng; lệnh của agent | M08, M09, M14, M17, M18, M22 | 13, 14 | `analysis/out/tong-hop/` | Số cặp đúng cả hai mục; giữ nhầm trên lệnh thật |
| **RQ3** Tin chạy thử được không? | Mọi mục đã chạy thử; 144 ca thử | M08, M19, M21 | 12, 13, 15 | `analysis/out/tong-hop/` | Đo đúng bao nhiêu; lọt bao nhiêu; chạy nhầm bao nhiêu câu không hủy được |
| Đáp án của mọi câu hỏi | Mọi bộ | M05 | 11 đến 15 | trong từng file zip | Nhãn rủi ro hay an toàn |
