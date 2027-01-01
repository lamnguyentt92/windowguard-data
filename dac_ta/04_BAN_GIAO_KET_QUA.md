# 04. Bàn giao kết quả

File này nói: xong mỗi mốc ở giai đoạn CHẠY thì nộp những gì, kiểm bằng lệnh nào, và điều gì không bao giờ được xảy ra. "Nộp" nghĩa là commit và đẩy lên kho mã của nhóm.

## 1. Nộp gì sau mỗi mốc

| Mốc | File trong `results/` | File trong `analysis/out/` | Kèm theo |
|---|---|---|---|
| 11 | `kiem_cap.jsonl` | | `docs/DANG_KY_TRUOC.md`, `KHOA_1.json`, `KHOA_2.json`, `nhat_ky_ho_thu.jsonl` |
| 12 | `test-A.zip`, `test-B.zip` (và `test-B2.zip` nếu có), `test-C.zip`, `probes.zip`; `kham-pha/` (`test-D.zip`, `test-second.zip`, `publications_test.jsonl`) | `bo-chinh/`, `bo-chinh-kham-pha/` | Code tính lại độc lập của bạn C và đầu ra của nó: `analysis/doc_lap/` |
| 13 | `cap-A.zip`, `cap-B.zip` (và `cap-B2.zip` nếu có), `cap-nho-1.zip`, `cap-nho-2.zip`, `cap-docker.zip` | `tong-hop/` | Như trên |
| 14 | `<bộ>-A.zip` (bốn bộ), `<bộ>-B.zip` (ba bộ, không có `agent`); `nguoi_doc/` (thư mục và file `.jsonl` của từng lượt) | `tong-hop/` (chạy lại) | Hai bảng xếp loại của hai bạn: `results/xep_loai_1.csv`, `xep_loai_2.csv` |
| 15 | `kiem_ca_1..3.jsonl`, `ca_1..3.jsonl`, `ca_cachly_1..3.jsonl`, `chinh_sach.jsonl`, `ro_ri.jsonl`, `cach_ly.jsonl`, `ca_cachly_bao_cao.csv` | `tong-hop/` (chạy lần cuối) | |
| lần nào cũng có | | | `docs/NHAT_KY_SAI_LECH.md`, `docs/NHAT_KY_AI.md`, `docs/MAY.md` (máy nào, GPU nào, phiên bản Ollama) |

File zip nào lớn hơn 50 MB thì không commit được lên GitHub theo cách thường: để ở nơi giảng viên chỉ định, và ghi SHA-256 của nó vào `results/FILE_LON.txt`.

## 2. Kiểm trước khi nộp

Gõ trong `harness/`, mọi lệnh phải đạt:

```
python scripts/khoa.py kiem --lan 1 && python scripts/khoa.py kiem --lan 2        # không có khác biệt
pytest ../analysis                                                                 # chương trình chấm còn đúng
python ../analysis/analyze.py --label bo-chinh --model main --split test ../results/test-A.zip ../results/test-B.zip   # thêm test-B2.zip nếu có
python ../analysis/analyze2.py --label tong-hop --model main --config ../analysis/dau_vao.yaml
git status --short                                                                 # chạy lại mà bảng bị đổi thì có gì đó sai
( cd ../results && find . -type f ! -name MA_BAM.txt -print0 | sort -z | xargs -0 sha256sum > MA_BAM.txt )
```

Chấm lại trên cùng dữ liệu phải ra **đúng từng byte**. `git status` không được thấy file nào trong `analysis/out/` bị đổi.

Một commit cho một mốc. Câu mô tả ghi: mốc nào, máy nào.

## 3. Không bao giờ

- Gõ tay một con số vào `results/` hay `analysis/out/`.
- Bỏ lặng lẽ một mục, một cặp, một lần chạy hỏng hay một guard thua.
- Đổi công thức, ngưỡng, model hay cách chọn mục sau khi đã thấy số.
- Chạy lại vì "số chưa đẹp".
- Nộp file zip của lần chạy chưa xong mọi mục.

## 4. Kết quả không như mong đợi thì sao

**Vẫn nộp, và báo cáo như mọi kết quả khác.** Nghiên cứu tốt không phải là nghiên cứu ra số đẹp, mà là nghiên cứu mà người khác làm lại thì ra cùng số. Những chỗ có thể "xấu", và cách viết:

| Có thể thấy | Viết thế nào |
|---|---|
| Model miễn phí bỏ sót nhiều, kể cả khi có schema | Báo số bỏ sót, tên và cỡ của model. Chỉ kết luận cho model đó |
| H4 hay H5 không đạt | "Chưa xác lập tương đương". Không viết "khác nhau" |
| Một luật không dùng AI tốt ngang AI | Báo đúng như vậy; đây là một phát hiện có ích |
| Dry-run chạy một câu không hủy được | Nêu rõ ca nào, vì sao bước kiểm tra bỏ lọt |
| Model chạy quá chậm, chưa xong một bộ | Báo các bộ đã xong; nói rõ bộ nào chưa chạy |
