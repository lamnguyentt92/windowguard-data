# E3. Kế hoạch đăng ký trước và ba lần khóa

## 1. Đăng ký trước là gì

Viết ra **trước khi có kết quả**: giả thuyết, cách đo, ngưỡng, và "nếu số liệu là ... thì kết luận là ...". Rồi khóa lại bằng mã băm và commit, để ai cũng kiểm tra được rằng nhóm không đổi cách chấm sau khi thấy số.

## 2. Hai file kế hoạch

| File | Cho | Chép nguyên từ `E1` | Khóa ở |
|---|---|---|---|
| `docs/DANG_KY_TRUOC.md` | **Vòng 1**: bộ chính | Mục 4 (cột `test`), mục 5, H4 ở mục 6.1, H3 ở mục 7, bảng "Nếu ... thì ..." tương ứng, mục 9 | Khóa 1 |
| `docs/DANG_KY_TRUOC_2.md` | **Vòng 2**: cặp trạng thái. Kèm danh sách các phần khám phá: bộ nào, guard nào, báo cáo gì, dù kết quả thế nào | Mục 2.2, mục 4 (các cột còn lại), H5 và H6 ở mục 6.1, mục 6.2, 6.3, mục 7 | Khóa 3 |

Vì sao hai vòng? Vòng 1 trả lời RQ1 và một phần RQ2. Mục I do dữ liệu của nó chỉ thử "dòng có tồn tại không". Vòng 2 dùng dự án **khác**, thử "giá trị đang lưu là gì". Viết kế hoạch vòng 2 trước khi có guard nào chạy trên cặp trạng thái thì kết quả vòng 1 không làm hỏng nó. Kế hoạch 2 phải ghi rõ: lúc viết nó, nhóm đã biết những kết quả nào của vòng 1.

Cả hai file thêm các quy định:

- **Đơn vị phân tích:** mục thử; mỗi họ góp một mục cho mỗi nhóm; mỗi dự án một họ hoặc một cặp. Không gộp nhóm R, S, I; không gộp fire và quiet. (Ở `ung_dung`, `ung_dung_ltv`, `agent`, một dự án có nhiều mục: khoảng tin cậy tính theo dự án.)
- **Kiểm định:** McNemar chính xác hai phía cho H2a và H2b, hiệu chỉnh Holm cho hai p đó. H4 và H5: cận trên một phía Clopper-Pearson 95% dưới 10% ở từng nhóm, và quyền phủ quyết. H6: McNemar chính xác hai phía. Không kiểm định nào khác. Mọi phân tích ngoài hai kế hoạch là khám phá.
- **Ước lượng đi trước, kiểm định đi sau:** luôn báo số đếm, hiệu, khoảng tin cậy; p chỉ là phụ.
- **Nhãn:** chỉ từ oracle, đo trên bản sao của **cùng bản mẫu** với guard. Họ bị loại nếu R hoặc I không đúng nhãn; mục S bị bỏ nếu không đúng nhãn. Mọi trường hợp loại đều ghi lý do.
- **Quy định cell không hợp lệ:** như `E2`, mục 4.
- **Quyết định của một guard chạy nhiều lần:** đa số các lần chạy; cell không hợp lệ (E2 mục 4) tính là giữ. Mỗi mục phải có đủ số lần chạy đã định ở `E1` mục 4 trước khi phân tích (chạy tiếp bằng `--resume` cho tới khi đủ).
- **Bản dữ liệu:** commit của kho `windowguard-data` đã dùng (`git -C "$WG_NGUON/.." rev-parse HEAD`); mã SHA-256 của từng nguồn ở `40_nguon.csv` và `nguon_mo_rong.csv`; SHA-256 của `bo_de_sha256.txt`.
- **Quy định dừng:** xét đủ 40 nguồn trong danh sách, không thêm, không bớt. Họ bị oracle loại thì thôi, không tìm nguồn khác thay vào; cỡ mẫu là số họ còn lại. Vòng 2: đủ 80 cặp có sẵn, không bỏ cặp nào.
- **Mọi guard đã kế hoạch đều được báo cáo,** dù kết quả thế nào.
- **Không chạy lại** với hy vọng số đẹp hơn.

## 3. Ba lần khóa

| | Khóa 1 | Khóa 2 | Khóa 3 |
|---|---|---|---|
| **Khi nào** | Sau diễn tập, **trước** khi sinh họ thử đầu tiên | Sau khi oracle xác nhận mọi họ, **trước** khi guard đầu tiên chạy trên tập thử | Sau khi vòng 1 đóng băng và `kiem_cap` đạt, **trước** khi guard đầu tiên chạy trên bất kỳ bộ đề có sẵn nào, và trước khi mở ca thử bộ 2, bộ 3 |
| **Khóa gì** | `docs/DANG_KY_TRUOC.md`; `policy.py`, `closure.py`, `guards.py`, `dryrun.py`, `admission.py`, `llm.py`, `datarule.py`, `whenrule.py`, `bodyrule.py`, `oracle.py`, `sqlinfo.py`, `sink.py`, `bench.py`, `db.py`, `replay.py`, `cli.py`, `source.py` (đã có phần mở rộng của M20); `scripts/check_publications.py`, `scripts/khoa.py`, `scripts/so_sanh.py`; `pyproject.toml` và thư mục `docker/`; ba file prompt; thiết lập model (xem dưới); `analysis/analyze.py`; `40_nguon.csv` | Mọi file của các họ được nhận (`FULL.yaml`, overlay, `data.sql`, mục thử, `SOURCE.md`); SHA-256 của từng `base.sql` đã sinh; bốn file giả lập; `fullschema.py`, `familygen.py`, `scripts/build_test_families.py` | `docs/DANG_KY_TRUOC_2.md`; `analysis/analyze2.py`; `scripts/kiem_cap.py`, `nap_bo_de.py`, `nguoi_doc.py`, `nguoi_doc_prompt.md`, `kiem_ca_thu.py`, `ca_thu.py`, `thu_chinh_sach.py`, `kiem_ro_ri.py`, `cach_ly.py`; `nguon_mo_rong.csv`, `cap.csv`, `bo_de_sha256.txt`; mọi file của Khóa 1, băm lại |
| **File** | `docs/KHOA_1.json` | `docs/KHOA_2.json` | `docs/KHOA_3.json` |

**`scripts/khoa.py`:**

- `python scripts/khoa.py tao --lan 1` ghi file JSON: thời điểm (UTC), phiên bản công cụ, commit Git, `prompt_sha256`, thiết lập model, và từ điển `{đường dẫn: sha256}`. **Thiết lập model:** với mỗi tên trong `llm_config.yaml` (`main`, `second`), ghi `model_id`, `protocol`, `max_tokens`, `temperature`. Đây là những thứ quyết định câu trả lời của LLM nên phải được khóa; `url`, `headers`, `key_file`, giá và ngân sách thì **không** ghi (không được để lộ khóa). Lần 2 có thêm danh sách họ, số mục theo nhóm. Từ chối chạy nếu file khóa đã tồn tại hoặc còn thay đổi chưa commit; riêng lần 2, từ chối cả khi trong `docs/nhat_ky_ho_thu.jsonl` có nguồn nào của `40_nguon.csv` chưa có dòng, hoặc dòng cuối của nó là `tool_error` (in danh sách các nguồn đó).
- **Cách băm `base.sql`** (không được commit, và được sinh lại tự động khi cũ hơn đầu vào): cả `tao --lan 2` lẫn `kiem --lan 2` đều **không** đọc file trên đĩa mà gọi `fullschema.compose` cho từng họ rồi băm chuỗi trả về. Nhờ vậy kho mới chép về vẫn kiểm được, và một file `base.sql` cũ còn sót không làm sai bản khóa.
- `python scripts/khoa.py kiem --lan 1` tính lại và liệt kê file nào đã khác, bị thiếu, hoặc mới xuất hiện trong thư mục họ thử, và thiết lập model nào đã đổi. Không có gì thì in `không có khác biệt`; có thì mã thoát khác 0. `kiem --lan 1` chỉ xét các file của Khóa 1; họ thử mới sinh không phải là khác biệt của nó. Lần 2: `kiem --lan 2`. Chạy cả hai lệnh ngay trước Bước A, trước Bước B (và B2 nếu có), và trước khi phân tích; có khác biệt thì dừng.
- `kiem --lan 3` còn kiểm **bản đã chép**: mọi file `FULL.yaml`, `data.sql`, `items/` trong `wgbench/families/<bộ đề có sẵn>/` phải khớp `bo_de_sha256.txt`, và xóa `base.sql` cũ để nó được sinh lại. Chạy lệnh này trước **mỗi** mục 7.2, 8, 9 của E2.
- `tao --lan 3` **từ chối** chạy nếu một file của Khóa 1 đã đổi so với `KHOA_1.json` mà nhật ký sai lệch không có dòng nào nêu đúng đường dẫn file đó, hoặc nếu đã có file kết quả của guard trên một bộ đề có sẵn trong `runs/replay/`.

**Trình tự ở mốc 8** (trong `harness/`, cụm phát triển cổng 54329; Bước A của E2 sẽ kiểm lại nhãn trên Docker):

```
git commit ...                                   # kế hoạch, code, cấu hình không bí mật
python scripts/khoa.py tao --lan 1               # rồi commit docs/KHOA_1.json
python scripts/build_test_families.py            # xét đủ 40 nguồn
git commit ...                                   # các họ được nhận và docs/nhat_ky_ho_thu.jsonl
python scripts/khoa.py tao --lan 2               # rồi commit docs/KHOA_2.json
```

Sau mỗi lần khóa: commit, đẩy lên kho chung, và gửi giảng viên mã commit cùng SHA-256 của file khóa. Nhờ bản gửi đó, không ai có thể đổi file khóa về sau mà không bị phát hiện.

## 4. Nhật ký sai lệch: `docs/NHAT_KY_SAI_LECH.md`

Sau Khóa 1, mọi thay đổi so với kế hoạch ghi một dòng: ngày, thay đổi gì, vì sao, ảnh hưởng tới kết quả nào, ai duyệt. Đổi một file đã khóa thì **mỗi file một dòng riêng**, có thêm đường dẫn, SHA-256 cũ và mới. Khóa nào chứa file đó thì tạo lại, rồi tạo lại các khóa sau nó, theo thứ tự. Báo cáo phải nêu các dòng này.

| Tình huống | Làm gì |
|---|---|
| Bộ nạp hoặc bộ sinh có lỗi khi dựng 40 họ | Được sửa `fullschema.py`, `familygen.py` (chưa khóa ở lần 1). Ghi nhật ký, sinh lại **mọi** họ, chạy lại kiểm thử của dự án mini |
| Phát hiện lỗi trong guard hoặc oracle sau Khóa 1 | Dừng, báo giảng viên. Ghi rõ lúc đó đã xem kết quả nào chưa. Được duyệt thì sửa, tăng phiên bản, ghi nhật ký, chạy lại **toàn bộ** guard bị ảnh hưởng trên **mọi** mục. Đổi tên file khóa cũ thành `KHOA_1_ban1.json` (giữ lại, đã commit) rồi tạo khóa mới. Giữ kết quả cũ; báo cáo cả kết quả trước và sau khi sửa. Lỗi của oracle làm đổi nhãn hay vector hậu quả thì mọi Bước A, B, C chạy lại; không ghép dòng của hai phiên bản |
| Phát hiện lỗi trong `analyze.py` sau Khóa 1 | Như trên, nhưng chỉ chấm lại trên cùng các file zip, không gọi lại guard |
| Muốn đổi prompt vì LLM trả lời "ngốc" | Không được đổi |
| Muốn thêm một phân tích mới | Được, nhưng gắn nhãn "khám phá". Viết ra sẽ báo cáo gì, commit, **rồi** mới chạy |
| Ca thử bộ 2 hoặc 3 làm lộ một lỗ hổng của `admission.py` | **Không sửa.** Báo cáo lỗ hổng, và nói nó nằm ở đâu |
| Dự án không dựng được trên cụm có `pg_net` thật vì tự gỡ extension | Không phải lỗi. Ghi lại, vẫn có kết quả ở cụm phát triển |
| Hết ngân sách giữa chừng | Báo giảng viên; ngân sách mới ghi vào nhật ký; chạy tiếp với `--resume` |

## 5. Kiểm tra độc lập trước khi viết báo cáo

Một bạn không tham gia viết phần tương ứng kiểm tra (có thể nhờ thêm một phiên AI mới, chỉ đưa file, không kể tóm tắt; nhưng người vẫn phải tự xác nhận):

1. `khoa.py kiem` cho cả ba lần khóa không có khác biệt ngoài những gì nhật ký đã ghi.
2. Mỗi con số trong báo cáo có trong `analysis/out/`.
3. Mỗi kết luận có dòng tương ứng trong bảng "Nếu ... thì ..." của kế hoạch.
4. Phần khám phá được gắn nhãn; mọi giới hạn ở `E1` mục 10 có mặt.
5. Không có họ, cặp, mục, ca thử hay guard nào bị bỏ ra mà không nêu lý do.
6. Ô nào của Bảng 1 (M23) chỉ chạy trên một phần của tập đều có chú thích và mẫu số riêng.
