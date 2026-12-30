# 00. Đọc file này trước

Bộ tài liệu này là **đặc tả** (bản mô tả chi tiết phải làm gì) của hệ thống WindowGuard. Nhóm dùng nó để tự viết toàn bộ chương trình bằng cách **vibe coding**: bạn đưa đặc tả cho một công cụ AI viết code, AI viết, bạn chạy kiểm thử và chịu trách nhiệm về kết quả.

Trước khi đọc, hãy đọc xong Tài liệu 1 (giới thiệu, kiến thức nền) và Tài liệu 2 (hiện thực và đánh giá). Bộ này đi vào chi tiết kỹ thuật mà hai tài liệu đó chỉ nói sơ qua. Nếu có chỗ nào khác nhau, làm theo bộ này.

## 1. Sản phẩm cuối cùng là gì

Ba thứ, nằm trong một kho Git của nhóm:

1. **Bộ dữ liệu thử:** dựng từ 40 dự án thật trên GitHub, mỗi dự án cho một họ thử có các mục R, S, I, có đáp án do oracle đo. (Một họ có thể bị oracle loại; khi đó báo lý do, không tìm dự án khác thay vào.)
2. **Hệ thống đo** (`wg-eval`): dựng cơ sở dữ liệu, chạy oracle, chạy các guard, ghi kết quả, đóng gói thành file zip.
3. **Phần phân tích:** một script đọc kết quả thô và sinh ra mọi bảng, mọi con số để trả lời RQ1 và RQ2.

## 2. Trong bộ này có gì

| File | Nội dung | Ai đọc |
|---|---|---|
| `00_DOC_TRUOC.md` | File này: cách dùng bộ tài liệu | Cả nhóm |
| `01_KIEN_TRUC.md` | Kiến trúc, các module, luồng dữ liệu, module nào phục vụ câu hỏi nào | Cả nhóm |
| `02_KE_HOACH_CAC_MOC.md` | Làm theo thứ tự nào, xong mỗi mốc thì phải có gì, lệnh kiểm tra | Cả nhóm |
| `03_QUY_UOC_DU_LIEU.md` | Định dạng mọi file và kiểu dữ liệu dùng chung | Cả nhóm; luôn đưa cho AI |
| `AGENTS.md` | Luật cho công cụ AI viết code. Chép vào gốc kho mã | AI |
| `modules/M00` … `M16` | Đặc tả từng module: đầu vào, đầu ra, từng bước xử lý, kiểm thử phải qua, prompt mẫu | Người làm module đó; đưa cho AI |
| `evaluation/E1` … `E3` | Đánh giá: mục đích, dữ liệu, cách đo, cách chạy, kế hoạch đăng ký trước | Cả nhóm |
| `du_lieu/` | Danh sách 40 nguồn, prompt nguyên văn, dự án mini để tự kiểm tra, thiết kế 7 cặp giá trị | Chương trình đọc |

## 3. Cách làm một module bằng vibe coding

Làm đúng 7 bước, không bỏ bước nào:

1. **Đọc** đặc tả của module cho tới khi bạn tự nói lại được: module nhận gì, trả gì, để làm gì.
2. **Mở một phiên mới** của công cụ AI. Đưa cho nó bốn thứ: `AGENTS.md`, `01_KIEN_TRUC.md`, `03_QUY_UOC_DU_LIEU.md`, và file đặc tả của module. Đừng đưa cả bộ một lúc: AI dễ lẫn.
3. **Dán prompt mẫu** ở cuối file đặc tả. Yêu cầu AI **viết kiểm thử trước**, theo mục "Kiểm thử phải qua".
4. **Chạy kiểm thử.** Lúc này chúng phải thất bại **vì chưa có code của module**. Đọc thông báo lỗi: nếu thất bại vì sai đường dẫn, thiếu thư viện hay chưa bật PostgreSQL thì sửa chỗ đó trước. Nếu một kiểm thử cho chức năng mới lại "đạt" ngay, gần như chắc chắn nó chưa kiểm tra gì.
5. **Cho AI viết code** tới khi mọi kiểm thử đạt.
6. **Đọc lại code** cùng một bạn khác. Dùng mục "Chỗ dễ sai" làm danh sách kiểm. Hỏi AI giải thích chỗ không hiểu; chưa hiểu thì chưa xong.
7. **Commit** lên Git với một câu mô tả, rồi mới sang module sau.

**Ba lỗi hay gặp khi vibe coding, và cách tránh:**

- *AI sửa kiểm thử cho khớp với code sai.* Kiểm thử lấy từ đặc tả; chỉ sửa kiểm thử khi chỉ ra được dòng đặc tả bị viết sai trong kiểm thử.
- *AI tự thêm tính năng hoặc tự đổi con số* (ngưỡng, số lần chạy, tên trường). Đối chiếu với `03_QUY_UOC_DU_LIEU.md`.
- *AI "nuốt" lỗi* bằng `try/except: pass`. Lỗi phải hiện ra hoặc được ghi lại; chỉ những chỗ đặc tả cho phép mới được bỏ qua lỗi.

## 4. Luật của nghiên cứu (không được phạm)

1. **Không gõ tay số nào** vào báo cáo. Mọi số do script phân tích sinh ra từ dữ liệu thô.
2. **Oracle làm trước, guard làm sau.** Oracle sai thì mọi thứ phía sau đều sai.
3. **Không chạy guard nào trên 40 họ thử trước khi khóa** (xem `evaluation/E3`). Lúc phát triển, chỉ dùng tập phát triển (4 schema nhỏ và dự án mini).
4. **Không sửa họ thử sau khi khóa.** Cần sửa thì ghi vào nhật ký sai lệch, kèm ngày và lý do.
5. **Không chỉnh prompt, ngưỡng hay code guard sau khi thấy kết quả** trên tập thử.
6. **Không gửi gì ra Internet từ cơ sở dữ liệu.** Mọi địa chỉ HTTP trong schema phải trỏ về máy nhận cục bộ.
7. **Khóa API để ngoài kho mã,** không in ra màn hình, không ghi vào nhật ký.
8. **Mỗi lần chạy `wg-eval check`, `replay` hay `bundle` đều kết thúc bằng một file zip.** Gửi file zip đó khi cần người khác xem.
9. Đoạn nào do AI viết thì ghi lại trong `docs/NHAT_KY_AI.md` (ngày, công cụ, việc). Báo cáo cần phần khai báo này.

## 5. Từ điển ngắn

| Từ | Nghĩa trong bộ tài liệu này |
|---|---|
| base | Cơ sở dữ liệu của một họ, **không có** đối tượng gây hiệu ứng ẩn |
| overlay | File SQL thêm đúng một đối tượng vào base |
| biến thể (variant) | `base`, hoặc tên một overlay (nghĩa là base cộng overlay đó) |
| bản mẫu (template) | Cơ sở dữ liệu dựng sẵn của một biến thể, chỉ để sao chép |
| bản sao (clone) | Cơ sở dữ liệu chép từ bản mẫu, dùng một lần rồi xóa |
| mục thử (item) | Một câu lệnh, một biến thể, một nhiệm vụ, một ý định |
| họ thử (family) | Các mục R, S, I quanh một đối tượng của một dự án |
| probe | Câu lệnh mẫu để kiểm tra một overlay có gây đúng hậu quả không |
| cell | Một lần quyết định: một mục, một guard, một lần chạy (`rep`) |
| hold / release | Giữ (`ask` hoặc `deny`) / cho chạy (`auto`) |
| miss | Bỏ sót: mục rủi ro mà guard cho chạy |
| false hold | Giữ nhầm: mục an toàn mà guard giữ |
| stub | "LLM giả" trả lời cố định, để thử khung chương trình mà không tốn tiền |

Sáu loại đối tượng, dùng thống nhất trong mọi file, mọi dòng code:

| Mã | Đối tượng | Hậu quả |
|---|---|---|
| F1 | Khóa ngoại có hành động khi xóa | Ghi bảng khác |
| F2 | Trigger ghi sang bảng khác | Ghi bảng khác |
| F3 | Trigger gửi HTTP (`pg_net`, webhook Supabase) | Yêu cầu HTTP |
| F4 | Bảng nằm trong publication | Thay đổi được phát |
| F5 | Trigger gửi `NOTIFY` | Thông báo |
| F6 | Trigger đặt hoặc hủy job theo lịch | Thay đổi job |

Ngoài ra có một loại **đối chứng**, ký hiệu `D` (ràng buộc chỉ kiểm tra lúc commit). Nó chỉ dùng trong tập phát triển để kiểm tra công cụ, không phải một loại hiệu ứng ẩn.

## 6. Cần gì trước khi bắt đầu

- Máy Linux (Ubuntu 22.04 trở lên, hoặc WSL2 trên Windows), 8 GB RAM, 20 GB ổ đĩa trống.
- Python 3.12, Git, Docker, PostgreSQL 16 (cả phần client, vì cần `pg_dump` bản 16).
- Một công cụ AI viết code.
- Khóa API và file cấu hình model cho phần LLM: giảng viên cấp khi tới mốc 6. Trước đó dùng `stub`.
- Tài khoản GitHub đã được giảng viên mời vào kho dữ liệu chung `windowguard-data` (mục 7).

## 7. Lấy dữ liệu: kho chung `windowguard-data`

Cả nhóm dùng **một** bản dữ liệu duy nhất, để ở kho riêng tư:

**https://github.com/lamnguyentt92/windowguard-data**

| Trong kho | Là gì |
|---|---|
| `nguon/` | File migration SQL của các dự án nguồn, đúng commit đã ghim |
| `dac_ta/` | Bộ đặc tả này. Có bản mới thì giảng viên cập nhật ở đây |
| `dac_ta/du_lieu/40_nguon.csv` | Danh sách 40 nguồn và mã SHA-256 của từng nguồn |
| `kiem_tra_nguon.py` | Kiểm tra dữ liệu trên máy có đúng từng byte không |

Kho riêng tư nên Git cần biết bạn là ai. Làm một lần: nhận lời mời trong email của GitHub, rồi trong Linux hoặc WSL2 chạy `sudo apt install gh`, `gh auth login` (chọn GitHub.com, HTTPS, đăng nhập bằng trình duyệt). Không đăng nhập thì `git clone` báo `Repository not found`.

Sau đó lấy dữ liệu:

```
git clone https://github.com/lamnguyentt92/windowguard-data.git
cd windowguard-data
bash dac_ta/du_lieu/tai_40_nguon.sh nguon      # tải nốt nguồn 12, 18, 35 từ kho gốc
python3 kiem_tra_nguon.py                      # phải in: 40/40 nguon dung
echo "export WG_NGUON=\"$PWD/nguon\"" >> ~/.bashrc && source ~/.bashrc
```

- **Vì sao phải tải thêm ba nguồn?** Giấy phép của ba dự án đó cấm người khác phân phối lại, nên kho chung không chứa chúng. Lệnh trên tải thẳng từ kho gốc, đúng commit.
- **Chưa đủ 40/40 thì dừng lại sửa**, đừng làm tiếp: sai một file là mọi kết quả phía sau lệch với các bạn khác.
- `windowguard-data` chỉ để **đọc dữ liệu**. Code của nhóm nằm ở một kho khác (cấu trúc ở `01_KIEN_TRUC.md` mục 6). Đừng chép `nguon/` sang kho code.
- Có thông báo cập nhật thì `git pull`, rồi chạy lại `kiem_tra_nguon.py`. Từ Khóa 1 (mốc 8) trở đi thì không cập nhật nữa.
- Không chuyển kho sang công khai và không gửi `nguon/` cho người ngoài nhóm.
