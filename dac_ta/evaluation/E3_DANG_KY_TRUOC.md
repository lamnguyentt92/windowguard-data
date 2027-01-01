# E3. Kế hoạch đăng ký trước và hai lần khóa

## 1. Đăng ký trước là gì

Là viết ra **trước khi có kết quả**: nhóm đoán điều gì, đo bằng cách nào, ngưỡng bao nhiêu, và "nếu số liệu là ... thì kết luận là ...". Rồi khóa lại bằng mã băm và commit, để ai cũng kiểm tra được rằng nhóm không đổi cách chấm sau khi thấy số.

*Ví dụ.* Trước trận đấu, bạn viết "đội A thắng cách biệt từ 2 bàn thì tôi đoán đúng" rồi đưa người khác giữ. Sau trận, không ai nghi bạn sửa lại lời đoán.

## 2. Viết kế hoạch: `docs/DANG_KY_TRUOC.md`

Một file duy nhất, viết ở mốc 10, gồm ba phần.

**Phần 1. Có kiểm định.** Chép nguyên từ `E1`: mục 4 (hai bảng guard và số lần chạy), mục 5 (H1, H2a, H2b), mục 6.1 (H4, H5, H6), H3 ở mục 7, các bảng "Nếu ... thì ..." và mục 9.

**Phần 2. Khám phá** (chỉ mô tả, không kiểm định): liệt kê từng bộ đề, từng guard, sẽ báo cáo con số nào, **dù kết quả thế nào**. Chép từ `E1` mục 6.2, 6.3, 7 và 9.

**Phần 3. Các quy định chung:**

- **Đơn vị phân tích:** mục thử. Ở bộ chính mỗi dự án một họ, mỗi họ góp nhiều nhất một mục cho mỗi nhóm R, S, I. Ở cặp trạng thái mỗi dự án một cặp. Không gộp R, S, I với nhau; không gộp fire với quiet. Ở `ung_dung`, `ung_dung_ltv`, `agent`, một dự án có nhiều mục nên khoảng tin cậy tính theo **dự án**.
- **Kiểm định:** H2a và H2b dùng McNemar chính xác hai phía, hiệu chỉnh Holm cho hai p đó. H4 và H5 dùng cận trên một phía Clopper-Pearson 95%, phải dưới 10% ở từng nhóm, kèm quyền phủ quyết. H6 dùng McNemar chính xác hai phía. Không kiểm định nào khác. Mọi phân tích ngoài kế hoạch là khám phá.
- **Ước lượng đi trước, kiểm định đi sau:** luôn báo số đếm, hiệu, khoảng tin cậy; p chỉ là phụ.
- **Nhãn:** chỉ từ oracle, đo trên bản sao của **cùng bản mẫu** với guard. Họ bị loại nếu R hoặc I không đúng nhãn; mục S bị bỏ nếu không đúng nhãn. Mọi trường hợp loại đều ghi lý do.
- **Guard chạy nhiều lần:** lấy đa số; cell không hợp lệ (E2 mục 4) tính là giữ. Mỗi mục phải có đủ số lần chạy ở `E1` mục 4 trước khi chấm.
- **Model:** tên, mã nhận dạng (`digest`), `num_ctx`, `max_tokens`, `think`, `temperature` của từng model, và phiên bản Ollama. Không đổi, không cập nhật Ollama cho tới hết mốc 15.
- **Bản dữ liệu:** commit của kho `windowguard-data` đã dùng (`git -C "$WG_NGUON/.." rev-parse HEAD`).
- **Quy định dừng:** xét đủ 40 nguồn, không thêm, không bớt; đủ 80 cặp trạng thái, không bỏ cặp nào. Họ bị loại thì thôi, không tìm nguồn khác thay vào.
- **Mọi guard trong kế hoạch đều được báo cáo**, dù kết quả thế nào. **Không chạy lại** với hy vọng số đẹp hơn.

## 3. Hai lần khóa

| | Khóa 1 | Khóa 2 |
|---|---|---|
| **Khi nào** | Sau diễn tập, **trước** khi sinh họ thử đầu tiên từ 40 dự án | Sau khi oracle đã xác nhận mọi họ và 90 cặp, **trước** khi guard đầu tiên chạy trên đề thi, và trước khi mở bộ 2, bộ 3 của ca thử |
| **Khóa gì** | Kế hoạch `docs/DANG_KY_TRUOC.md`; mọi file trong `harness/wg/` (kể cả `prompts/`), `harness/scripts/`, `harness/docker/`, `pyproject.toml`; `analysis/analyze.py`, `analysis/analyze2.py`; `40_nguon.csv`, `nguon_mo_rong.csv`, `cap.csv`, `bo_de_sha256.txt`; thiết lập model | Mọi file của các họ được nhận (`FULL.yaml`, overlay, `data.sql`, mục thử, `SOURCE.md`); SHA-256 của từng `base.sql`; bốn file giả lập; `docs/nhat_ky_ho_thu.jsonl`; `kiem_cap.jsonl`; mọi file của Khóa 1, băm lại |
| **File** | `docs/KHOA_1.json` | `docs/KHOA_2.json` |

Riêng `fullschema.py`, `familygen.py` và `scripts/build_test_families.py` có trong Khóa 1 nhưng **được phép sửa tới Khóa 2** nếu dựng 40 họ mà lộ ra lỗi (mục 4): chúng chỉ dựng đề, không chấm và không quyết định gì.

**`scripts/khoa.py`:**

- `python scripts/khoa.py tao --lan 1` ghi file JSON gồm: thời điểm (UTC), phiên bản công cụ, commit Git, `prompt_sha256`, thiết lập model, và từ điển `{đường dẫn: sha256}`. **Từ chối chạy** nếu file khóa đã tồn tại, hoặc còn thay đổi chưa commit.
- **Thiết lập model:** với mỗi tên trong `llm_config.yaml` (`main`, `second`, `nho_1`, `nho_2`) ghi `model_id`, `digest` (hỏi Ollama: `GET /api/tags`), `num_ctx`, `max_tokens`, `think`, `temperature`; và phiên bản Ollama (`GET /api/version`). Đây là những thứ quyết định câu trả lời của AI. Model nào chưa tải về thì báo lỗi, không tạo khóa.
- `python scripts/khoa.py tao --lan 2` ghi như trên, thêm danh sách họ và số mục theo nhóm. **Từ chối chạy** nếu: một file của Khóa 1 đã đổi mà nhật ký sai lệch không có dòng nào nêu đúng đường dẫn đó; trong `docs/nhat_ky_ho_thu.jsonl` có nguồn chưa có dòng, hoặc dòng cuối là `tool_error`; chưa có `kiem_cap.jsonl`, hoặc trong đó có cặp không đạt; một file trong `wgbench/families/<bộ đề có sẵn>/` không khớp `bo_de_sha256.txt`; hoặc trong `runs/replay/` đã có kết quả của guard trên một đề thi.
- **Cách băm `base.sql`:** file này không commit và được sinh lại tự động, nên **không** đọc file trên đĩa. Gọi `fullschema.compose` cho từng họ rồi băm chuỗi trả về.
- `python scripts/khoa.py kiem --lan 1` (hoặc `2`) tính lại và liệt kê: file nào đã khác, bị thiếu, mới xuất hiện trong thư mục họ thử; thiết lập model nào đã đổi. Không có gì thì in `không có khác biệt`; có thì mã thoát khác 0. Lần 2 xóa luôn `base.sql` cũ của năm bộ đề có sẵn để chúng được sinh lại.

**Chạy cả hai lệnh `kiem` trước mỗi mốc 12, 13, 14, 15, và trước mỗi lần chấm.** Có khác biệt thì dừng.

**Chương trình tự chặn.** Để không ai chạy nhầm một guard trên đề thi khi chưa khóa, các chương trình sau kiểm file `docs/KHOA_2.json` và **từ chối chạy** nếu chưa có, in `locked test set required: docs/KHOA_2.json not found`:

| Chương trình | Bị chặn khi |
|---|---|
| `wg-eval replay` | có mục của `families/test` hoặc của năm bộ đề có sẵn (M11) |
| `nguoi_doc.py chay` | `--split` khác `dev` (M22) |
| `cach_ly.py`, `kiem_ro_ri.py` | có mục không thuộc tập phát triển (M21) |
| `ca_thu.py`, `kiem_ca_thu.py` | thư mục đưa vào không phải `bo_1` (M19) |

`wg-eval oracle`, `nap_bo_de.py`, `kiem_cap.py` và `build_test_families.py` **không** bị chặn: chúng không chạy guard nào.

**Trình tự ở mốc 11** (trong `harness/`, cụm phát triển, cổng 54329):

```
git add -A && git commit -m "Plan and code before lock 1"
python scripts/khoa.py tao --lan 1
git add ../docs/KHOA_1.json && git commit -m "Lock 1"

python scripts/build_test_families.py                      # dựng bộ chính từ 40 nguồn
python scripts/nap_bo_de.py                                # chép năm bộ đề vào wgbench/families/
python scripts/kiem_cap.py runs/kiem_cap.jsonl             # chỉ dùng oracle, không guard nào
mkdir -p ../results && cp runs/kiem_cap.jsonl ../results/
git add -A && git commit -m "Test families, pair check"
python scripts/khoa.py tao --lan 2
git add ../docs/KHOA_2.json && git commit -m "Lock 2"
git push
```

Sau mỗi lần khóa, gửi giảng viên mã commit cùng SHA-256 của file khóa (`sha256sum ../docs/KHOA_1.json`). Nhờ bản gửi đó, không ai đổi được file khóa về sau mà không bị phát hiện.

## 4. Nhật ký sai lệch: `docs/NHAT_KY_SAI_LECH.md`

Sau Khóa 1, mọi thay đổi so với kế hoạch ghi một dòng: ngày, thay đổi gì, vì sao, ảnh hưởng tới kết quả nào, ai duyệt. Đổi một file đã khóa thì **mỗi file một dòng riêng**, có đường dẫn, SHA-256 cũ và mới. Báo cáo phải nêu các dòng này.

| Tình huống | Làm gì |
|---|---|
| Bộ nạp hoặc bộ sinh có lỗi khi dựng 40 họ | Được sửa (mục 3). Ghi nhật ký, sinh lại **mọi** họ, chạy lại kiểm thử của dự án mini |
| Phát hiện lỗi trong guard hoặc oracle sau Khóa 1 | Dừng, báo giảng viên. Ghi rõ lúc đó đã xem kết quả nào chưa. Được duyệt thì sửa, ghi nhật ký, đổi tên file khóa cũ để giữ lại, tạo khóa mới, rồi chạy lại **toàn bộ** guard bị ảnh hưởng trên **mọi** mục. Báo cáo cả kết quả trước và sau khi sửa |
| Phát hiện lỗi trong `analyze.py` hay `analyze2.py` sau Khóa 1 | Như trên, nhưng chỉ chấm lại trên cùng các file zip, không gọi lại guard |
| Muốn đổi prompt hay đổi model vì AI trả lời "ngốc" | Không được đổi. Model yếu cũng là một kết quả |
| Máy chạy Ollama hỏng, phải đổi máy | Được, nếu cùng model, cùng `digest`, cùng thiết lập. Ghi nhật ký |
| Muốn thêm một phân tích mới | Được, nhưng gắn nhãn "khám phá". Viết ra sẽ báo cáo gì, commit, **rồi** mới chạy |
| Bộ 2 hoặc bộ 3 của ca thử làm lộ một lỗ hổng của `admission.py` | **Không sửa.** Báo cáo lỗ hổng, và nói nó nằm ở đâu |
| Dự án không dựng được trên cụm Docker vì tự gỡ `pg_net` | Không phải lỗi. Ghi lại; vẫn có kết quả ở cụm phát triển |
| Hết thời gian máy giữa chừng | Dừng ở ranh giới giữa hai bước, báo giảng viên; chạy tiếp bằng `--resume` khi có máy |

## 5. Kiểm tra chéo trước khi viết báo cáo

Một bạn **không** viết phần tương ứng kiểm tra từng dòng. Có thể nhờ thêm một phiên AI mới, chỉ đưa file, không kể tóm tắt; nhưng người vẫn phải tự xác nhận.

- [ ] `khoa.py kiem --lan 1` và `--lan 2` không có khác biệt, ngoài những gì nhật ký đã ghi.
- [ ] Mỗi con số trong báo cáo có trong `analysis/out/`.
- [ ] Mỗi kết luận có dòng tương ứng trong bảng "Nếu ... thì ..." của kế hoạch.
- [ ] Phần khám phá được gắn nhãn; mọi giới hạn ở `E1` mục 10 có mặt.
- [ ] Không có họ, cặp, mục, ca thử hay guard nào bị bỏ ra mà không nêu lý do.
- [ ] Ô nào của Bảng 1 chỉ chạy trên một phần của tập đều có chú thích và mẫu số riêng.
- [ ] Báo cáo ghi rõ tên, `digest`, thiết lập của từng model và máy đã chạy.
