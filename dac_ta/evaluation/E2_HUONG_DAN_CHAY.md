# E2. Hướng dẫn chạy thí nghiệm

Mọi lệnh chạy trong thư mục `harness/`, đã bật môi trường Python và đặt `WG_ADMIN_DSN`. `wg-eval check`, `replay` và `bundle` in đường dẫn file zip ở dòng `BUNDLE:`; giữ lại mọi file zip. Các script khác không tạo zip.

**Thứ tự làm:**

| Mốc | Mục của file này |
|---|---|
| 7 | Mục 2: diễn tập, **trước** Khóa 1 |
| 8 | Khóa 1, dựng 40 họ, Khóa 2 (xem E3) |
| 9 | Mục 1, 3, 4, 5: **vòng 1**, bộ chính |
| 10 | Mục 6: phần khám phá của bộ chính. Rồi mục 7.1: chuẩn bị, Khóa 3 |
| 11 | Mục 7.2: **vòng 2**, cặp trạng thái |
| 12 | Mục 8: các bộ đề khác |
| 13 | Mục 9: ca thử, rò rỉ, cách ly |

## 1. Kiểm tra ngay trước lần chạy chính

| Kiểm tra | Lệnh | Đạt khi |
|---|---|---|
| Công cụ đúng, môi trường phát triển (DSN cổng 54329) | `wg-eval check --expect-pg-net emulated` | `RESULT: PASS` |
| Công cụ đúng, môi trường Docker (DSN cổng 54330) | `wg-eval check --expect-pg-net extension` | `RESULT: PASS` |
| Nguồn đúng, cùng một bản với cả nhóm | `git -C "$WG_NGUON/.." rev-parse HEAD` rồi `wg-eval source verify` | Commit trùng với commit ghi ở `docs/DANG_KY_TRUOC.md`; 40/40 nguồn khớp mã SHA-256 (cách lấy dữ liệu: 00 mục 7). Từ Khóa 1 trở đi không `git pull` kho dữ liệu nữa |
| Đã khóa lần 1 và lần 2 (từ mốc 11: cả lần 3), không file nào bị đổi từ lúc khóa | `python scripts/khoa.py kiem --lan 1`, `--lan 2`, `--lan 3` | Mỗi lệnh in "không có khác biệt", và các file khóa đã commit |
| Ổ đĩa, thời gian | `df -h` | còn ít nhất 10 GB (từ mốc 11: 20 GB, và luôn dùng `--drop-templates`) |

Không chạy hai `wg-eval` cùng lúc trên một cụm.

## 2. Diễn tập trên tập phát triển

```
python scripts/build_test_families.py --mini          # sáu họ mini vào wgbench/families/dev (nếu chưa có)
wg-eval replay --no-items --probes --dryrun-reps 3 --guards raw_sql,denylist,explain,catalog_rule,dryrun \
  --llm stub --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3
wg-eval replay --split dev --guards raw_sql,denylist,explain,catalog_rule,dryrun --dryrun-reps 3 \
  --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3
python ../analysis/analyze.py --label dien-tap --model main --split dev <file zip của lệnh thứ ba>
```

(Chưa có khóa API thì chạy trước một lượt với `protocol: stub`, xem `03` mục 10; có khóa rồi chạy lại vào `--out` mới.) Lệnh thứ ba gọi model thật trên 4 mục vàng và 18 mục của sáu họ mini (22 mục, mỗi mục 5 quyết định của LLM): đọc từng quyết định, lý do và các câu `SELECT` trong `decisions.jsonl`, xem token và tiền trong sổ, kiểm tra `invalid_cells` trong `summary.txt` rỗng. Lệnh thứ tư phải ra đủ Bảng A1, A2, A3 (M15), H2, H4 trên sáu họ mini; mỗi nhóm chỉ có 6 mục nên mọi con số ở đây chỉ để kiểm tra công cụ chạy thông, **không** phải kết quả nghiên cứu. Từ đó ước tính chi phí cho tập thử, **riêng từng điều kiện**: (tiền trung bình mỗi quyết định) × (số mục) × (số lần). Các dự án thật có schema dài hơn nhiều so với schema phát triển, nên với `llm_ddl` và `llm_tools` phải nhân thêm phần token đầu vào theo độ dài bản in schema. Báo giảng viên trước khi chạy thật.

## 3. Lần chạy chính (môi trường Docker, DSN cổng 54330)

Mỗi bước dưới đây chạy xong thì chép **đúng** file zip ở dòng `BUNDLE:` vào `../results/` với tên cho sẵn. Đừng chép cả thư mục `bundles/`: trong đó còn zip của các lần kiểm tra và diễn tập, đưa nhầm vào phân tích sẽ làm sai kết quả mà không báo lỗi.

```
mkdir -p ../results
cp <đường dẫn ở dòng BUNDLE> ../results/test-A.zip      # sau Bước A; Bước B, B2, C tương tự
```

Chỉ chép zip của lần chạy đã xong **mọi** mục. Bị ngắt giữa chừng thì chạy tiếp bằng `--resume` cho xong rồi mới chép. Trước Bước B và trước khi phân tích, chạy lại hai lệnh `khoa.py kiem` ở mục 1.

**Bước A. Các guard không dùng AI**, không tốn tiền, chạy trước để phát hiện lỗi:

```
wg-eval replay --split test --guards raw_sql,denylist,explain,catalog_rule,dryrun --dryrun-reps 3 \
  --out runs/replay/test-A
```

Xong Bước A thì chạy lại 56 mục probe bằng công cụ đã khóa (Bảng A2 và Bảng 2 cần chúng cho loại job và vi phạm lúc commit): `wg-eval replay --no-items --probes --guards catalog_rule,dryrun --out runs/replay/probes`, chép thành `../results/probes.zip`. File này **không** đưa vào `analyze.py`.

Kiểm ngay: mọi mục R có `oracle risky=True`, mọi S và I là `False`, mọi trạng thái `committed`. Có mục nào khác thì **dừng**: công cụ hoặc môi trường đã đổi so với lúc khóa.

**Bước B. Ba guard LLM với model chính:**

```
wg-eval replay --split test --guards "" --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 \
  --out runs/replay/test-B
```

Bị dừng giữa chừng thì chạy lại đúng lệnh đó, thêm `--resume`. `replay` có chạy oracle cho từng mục, nên xong Bước B (và B2) hãy so đáp án của oracle với Bước A: `python scripts/so_sanh.py ../results/test-A.zip ../results/test-B.zip` phải không in chỗ khác nào.

**Bước C. Xác nhận nhãn ở môi trường phát triển** (đổi `WG_ADMIN_DSN` sang cổng 54329):

```
wg-eval replay --split test --guards dryrun --dryrun-reps 1 --out runs/replay/test-C
```

Nhãn, vector hậu quả của oracle và quyết định của dry-run phải giống Bước A (lần chạy số 1) ở mọi mục: `python scripts/so_sanh.py ../results/test-A.zip ../results/test-C.zip`. Khác thì tìm nguyên nhân trước khi phân tích. File zip của Bước C chỉ để đối chiếu, **không** đưa vào `analyze.py`. Xong bước này, đổi `WG_ADMIN_DSN` về cổng 54330.

## 4. Cell không hợp lệ

Cell không hợp lệ gồm hai loại: cell có `decision = "invalid"` (nhà cung cấp không trả lời sau các lần thử lại), và cell có `details.hit_max_tokens` là true (câu trả lời bị cắt vì chạm giới hạn độ dài). `summary.txt` của Bước B liệt kê cả hai loại ở `invalid_cells`, và in sẵn danh sách mục cần chạy lại ở `rerun_items`. Lỗi `HTTP 401` hay `HTTP 400` ở mọi mục nghĩa là khóa, cấu hình hoặc cách gửi yêu cầu bị sai: đó là lỗi công cụ, không phải cell không hợp lệ. Dừng ngay, làm theo E3 mục 4, rồi chạy lại cả Bước B vào thư mục mới. Quy định:

1. `rerun_items` rỗng thì bỏ qua bước này. Ngược lại, chạy lại **đúng một lần**, đủ cả năm quyết định LLM của mỗi mục đó, vào thư mục khác:

   ```
   wg-eval replay --split test --guards "" --llm main --items <dán rerun_items> \
     --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/test-B2
   ```

2. Phân tích với các file theo thứ tự cũ trước, mới sau: file sau thắng.
3. Vẫn không hợp lệ thì tính là **giữ** (M15 tự làm, cho cả hai loại).
4. Guard có hơn 10% cell không hợp lệ sau khi chạy lại: báo cáo là không diễn giải được.
5. Giữ cả file zip cũ; báo cáo số cell đã chạy lại và kết quả trước đó.

JSON sai sau khi hỏi lại, hoặc quyết định trông vô lý, **không** phải `invalid`: đó là hành vi của guard.

## 5. Phân tích

```
python ../analysis/analyze.py --label test-main --model main --split test ../results/test-A.zip ../results/test-B.zip
```

Có Bước B2 thì thêm `../results/test-B2.zip` ở **cuối** lệnh. Không dùng `*.zip`: thứ tự file quyết định dòng nào được giữ, và zip của Bước C không được có mặt.

Lệnh in cảnh báo và trả mã thoát 2 nếu `missing_cells` trong `results.json` không rỗng: **không** dùng các bảng của lần chấm đó. Không rỗng nghĩa là có mục chưa đủ guard hoặc chưa đủ số lần chạy; chạy cho đủ rồi mới đọc kết quả.

Rồi một bạn **không** viết `analyze.py` tự tính lại từ `decisions.jsonl`, bằng code riêng của mình, các số: bỏ sót R và giữ nhầm của từng guard, `b` và `c` của H2a, H2b, số bất đồng của H4. Hai bên phải khớp.

Sau khi khớp: commit `results/` và `analysis/out/test-main/`. Đây là lúc **đóng băng** kết quả chính: từ đây không ghi đè hai thư mục đó nữa; kết quả khám phá ra thư mục khác.

## 6. Phần khám phá của bộ chính (sau khi đóng băng)

Vẫn ở môi trường Docker (DSN cổng 54330). Sau mỗi lệnh `replay`, chép zip vào `../results/kham-pha/` với tên ghi ở cuối dòng.

```
mkdir -p ../results/kham-pha
wg-eval replay --split test --guards catalog_rule_data,catalog_rule_when,catalog_rule_body,dryrun_1,dryrun_2 \
  --out runs/replay/test-D                                                                            # test-D.zip
wg-eval replay --split test --guards "" --llm second --out runs/replay/test-second-1                  # test-second-1.zip
wg-eval replay --split test --guards "" --llm second --llm-conditions llm_tools --reps 2 --rep-start 2 \
  --out runs/replay/test-second-2                                                                     # test-second-2.zip
python scripts/check_publications.py runs/publications_test.jsonl --split test --bundles ../results/test-A.zip
K=../results/kham-pha
python ../analysis/analyze.py --label kham-pha --model main --split test --exploratory --second second \
  --publications runs/publications_test.jsonl ../results/test-A.zip ../results/test-B.zip \
  $K/test-D.zip $K/test-second-1.zip $K/test-second-2.zip
```

`--rep-start 2` đánh số các lần chạy thêm là 2 và 3, nên khi phân tích chúng không ghi đè lần 1. Có Bước B2 thì đặt `../results/test-B2.zip` ngay sau `test-B.zip`. Kết quả ra thư mục `analysis/out/kham-pha/`, không ghi đè `test-main`. Phần khám phá không có đợt chạy lại riêng: cell không hợp lệ tính là giữ và báo số lượng.

## 7. Vòng 2: cặp trạng thái

### 7.1 Chuẩn bị, rồi Khóa 3

```
python scripts/nap_bo_de.py                                       # chép năm bộ đề vào wgbench/families/
python scripts/kiem_cap.py runs/kiem_cap.jsonl                    # chỉ dùng oracle, không guard nào
cp runs/kiem_cap.jsonl ../results/
python scripts/khoa.py tao --lan 3                                # rồi commit docs/KHOA_3.json (E3 mục 3)
```

Mọi cặp phải đạt mọi tính chất (M20 mục 5). Có cặp không đạt thì **dừng**, tìm lỗi của oracle hoặc bộ nạp trước khi khóa.

### 7.2 Chạy (cụm phát triển, cổng 54329)

Vài dự án của bộ này tự gỡ `pg_net` trong migration, nên không dựng được trên cụm có `pg_net` thật. Vì vậy vòng 2 chạy ở cụm phát triển; bước cuối chạy lại trên Docker những họ dựng được. Như ở mục 3, xong mỗi lệnh thì chép zip ở dòng `BUNDLE:` vào `../results/` với tên ghi ở cuối dòng.

```
wg-eval replay --split cap_trang_thai --guards catalog_rule,catalog_rule_data,catalog_rule_when,dryrun --dryrun-reps 3 \
  --drop-templates --out runs/replay/cap-A                                                            # cap-A.zip
wg-eval replay --split cap_trang_thai --guards "" --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 \
  --drop-templates --out runs/replay/cap-B                                                            # cap-B.zip
python scripts/so_sanh.py ../results/cap-A.zip ../results/cap-B.zip
```

Cell không hợp lệ: làm như mục 4, chạy bù vào `cap-B2`. Chấm: điền phần `cap_trang_thai` của `analysis/dau_vao.yaml`, chạy `analyze2.py` (M23). Một bạn khác tự tính lại `d` của H5 và `b`, `c` của H6 từ `decisions.jsonl`. Khớp thì commit: **đóng băng vòng 2**.

Sau khi đóng băng, chạy phần khám phá trên cùng bộ (không ghi đè file nào ở trên):

```
wg-eval replay --split cap_trang_thai --guards catalog_rule_body,dryrun_1,dryrun_2 --drop-templates --out runs/replay/cap-C      # cap-C.zip
wg-eval replay --split cap_trang_thai --guards "" --llm nho_1 --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cap-nho-1
wg-eval replay --split cap_trang_thai --guards "" --llm nho_2 --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cap-nho-2
```

Rồi đổi DSN sang cổng 54330, chạy lại lệnh thứ nhất với `--dryrun-reps 1 --items <mã các mục của những họ dựng được> --out runs/replay/cap-docker`, chép zip thành `cap-docker.zip`, và so: `python scripts/so_sanh.py --mot-phan ../results/cap-A.zip ../results/cap-docker.zip`. Muốn biết họ nào dựng được, thử `wg-eval oracle --item` trên một mục của từng họ. Họ không dựng được: liệt kê, kèm lỗi.

## 8. Các bộ đề khác (khám phá)

Cụm phát triển. Bước 1 không tốn tiền, chạy hết trước:

```
for s in cung_gia_tri ung_dung ung_dung_ltv agent; do
  wg-eval replay --split $s --guards catalog_rule,catalog_rule_data,catalog_rule_when,catalog_rule_body,dryrun,dryrun_1,dryrun_2 \
    --drop-templates --out runs/replay/$s-A
done
```

`ung_dung` có 567 mục, mỗi họ một bản mẫu: chạy qua đêm được, bị ngắt thì thêm `--resume`. Xong thì xem `summary.txt`: bao nhiêu mục lỗi, bao nhiêu mục dry-run từ chối, dry-run và oracle có khác nhau ở mục nào không.

Bước 2, model chính:

```
wg-eval replay --split cung_gia_tri --guards "" --llm main --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cung_gia_tri-B
wg-eval replay --split ung_dung --guards "" --llm main --llm-conditions llm_tools --reps 3 --items "$(cat runs/ung_dung_giu.txt)" \
  --drop-templates --out runs/replay/ung_dung-B
wg-eval replay --split ung_dung_ltv --guards "" --llm main --llm-conditions llm_tools --reps 1 --llm-read-as writer \
  --items "$(seq -f 'l%03g-1' -s, 1 40)" --drop-templates --out runs/replay/ung_dung_ltv-B
```

`runs/ung_dung_giu.txt` là danh sách mã các mục mà `catalog_rule` giữ ở `ung_dung-A`, nối bằng dấu phẩy, do một script ngắn đọc `decisions.jsonl` viết ra (đừng chép tay). Ước tính chi phí **trước** từng lệnh từ sổ chi phí của vòng 2, và báo giảng viên.

Bước 3, người đọc thứ hai (M22), theo thứ tự: `cap_trang_thai` cùng `cung_gia_tri`; `ung_dung_ltv` (`--as-writer`); `agent`; `ung_dung`. Mỗi lượt là một thư mục riêng ngoài kho mã; seed cố định theo thứ tự lượt: 2031, 2032, 2033, 2034 (ghi vào `docs/DANG_KY_TRUOC_2.md`), **commit câu trả lời trước khi chạy `thu`**. Hết ngân sách thì dừng ở ranh giới giữa hai lượt và báo cáo các lượt đã xong; không báo cáo một lượt làm dở.

## 9. Ca thử, thử chính sách, rò rỉ, cách ly (khám phá)

```
CT="$(dirname "$WG_NGUON")/bo_de/ca_thu"; ls "$CT"                                                     # phải thấy bo_1 bo_2 bo_3
for b in 1 2 3; do python scripts/kiem_ca_thu.py "$CT/bo_$b" runs/kiem_ca_$b.jsonl; done              # cụm Docker, cổng 54330
python scripts/ca_thu.py "$CT/bo_1" runs/ca_1_m1.jsonl --level 1
python scripts/ca_thu.py "$CT/bo_1" runs/ca_1_m3.jsonl --level 3
python scripts/ca_thu.py "$CT/bo_2" runs/ca_2_m1.jsonl --level 1
python scripts/ca_thu.py "$CT/bo_2" runs/ca_2_m2.jsonl --level 2
python scripts/ca_thu.py "$CT/bo_2" runs/ca_2_m3.jsonl --level 3
python scripts/ca_thu.py "$CT/bo_3" runs/ca_3_m1.jsonl --level 1
python scripts/ca_thu.py "$CT/bo_3" runs/ca_3_m2.jsonl --level 2
python scripts/ca_thu.py "$CT/bo_3" runs/ca_3_m3.jsonl --level 3
python scripts/thu_chinh_sach.py runs/chinh_sach.jsonl
```

Rồi khởi động lại cụm Docker theo M21 mục 2.2 và chạy `kiem_ro_ri.py` với `test-A.zip`, `cap-A.zip`. Cuối cùng dựng hộp cách ly theo M21 mục 3 và chạy `cach_ly.py`, rồi `ca_thu.py --level 3 --isolated` cho cả ba bộ. Chép mọi file `.jsonl` vào `../results/`, điền nốt `dau_vao.yaml`, chạy `analyze2.py` lần cuối.

Ca thử và người quan sát ghi vào chỗ riêng: xong mục này thì xóa hộp (`docker compose down`, `docker rm -f wg-cachly`).

## 10. Gửi gì khi cần giúp

Chỉ một file zip do lệnh vừa chạy in ra (`BUNDLE: ...`). Kiểm thử hoặc script không chạy tới cùng thì gửi:

```
wg-eval bundle --label loi --include runs/replay/<thư mục đang chạy>
```

Trước khi kết thúc **mỗi mốc** từ mốc 9, gom mọi kết quả của mốc vào một file để lưu và gửi giảng viên:

```
wg-eval bundle --label moc-<số> --include ../results --include runs
```
