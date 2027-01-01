# E2. Chạy thí nghiệm: gõ lệnh nào, thấy gì thì đúng

Mỗi mục dưới đây là một mốc. Làm từ trên xuống, không nhảy cóc.

| Mốc | Mục | Chạy gì |
|---|---|---|
| 10 | 2 | Diễn tập trên dữ liệu nhỏ, **trước** Khóa 1 |
| 11 | (`E3` mục 3) | Khóa 1, dựng đề thi, Khóa 2 |
| 12 | 3, 4, 5, 6 | Bộ chính |
| 13 | 7 | Cặp trạng thái |
| 14 | 8 | Lệnh của ứng dụng, lệnh của agent |
| 15 | 9 | Ca thử, rò rỉ, cách ly |

**Quy ước chung**

- Mọi lệnh gõ trong `harness/`, đã bật môi trường Python và đặt `WG_ADMIN_DSN`.
- Có **hai cụm** PostgreSQL. Đầu mỗi bước ghi rõ dùng cụm nào. Chuyển cụm bằng cách đặt lại biến:

  ```
  export WG_ADMIN_DSN='host=127.0.0.1 port=54329 user=postgres dbname=postgres'                                    # cụm phát triển
  export WG_ADMIN_DSN='host=127.0.0.1 port=54330 user=postgres password=wg_local_only dbname=postgres'             # cụm Docker
  ```

- Không chạy hai `wg-eval` cùng lúc trên một cụm. Phần AI: không chạy hai việc cùng lúc trên một máy Ollama.
- Lệnh nào chạy lâu thì mở trong `tmux`, để đóng cửa sổ không làm nó dừng: gõ `tmux`, chạy lệnh, rồi bấm `Ctrl+B` và `D` để thoát ra; quay lại bằng `tmux attach`.
- **Bị ngắt giữa chừng** (mất điện, Ollama dừng): gõ lại **đúng lệnh cũ**, thêm `--resume`. Mục đã xong không chạy lại.
- Chạy xong, lệnh in dòng `BUNDLE: <đường dẫn>.zip`. Chép **đúng** file đó vào `../results/` với tên cho sẵn. Đừng chép cả thư mục `bundles/`: trong đó có cả zip của các lần thử, đưa nhầm vào phần chấm sẽ làm sai kết quả mà không báo lỗi.

## 1. Kiểm tra trước mỗi mốc từ 12 tới 15

| Kiểm tra | Lệnh | Đạt khi |
|---|---|---|
| Không file nào bị đổi từ lúc khóa | `python scripts/khoa.py kiem --lan 1` rồi `--lan 2` | Cả hai in `không có khác biệt` |
| Công cụ đúng, cụm phát triển | `wg-eval check --expect-pg-net emulated` | `RESULT: PASS` |
| Công cụ đúng, cụm Docker | `wg-eval check --expect-pg-net extension` | `RESULT: PASS` |
| Dữ liệu đúng bản đã khóa | `git -C "$WG_NGUON/.." rev-parse HEAD` rồi `wg-eval source verify` | Trùng commit ghi ở `docs/DANG_KY_TRUOC.md`; `40/40` |
| Ollama sẵn sàng | `python3 ../dac_ta/du_lieu/thu_ollama.py --config ~/.wg/llm_config.yaml` | `TAT CA DAT` |
| Ổ đĩa | `df -h .` | Còn ít nhất 20 GB |

## 2. Diễn tập (mốc 10, cụm phát triển)

```
python scripts/build_test_families.py --mini          # sáu họ mini (nếu chưa có)

wg-eval replay --split dev --guards raw_sql,denylist,explain,catalog_rule,catalog_rule_data,catalog_rule_when,catalog_rule_body,dryrun \
  --dryrun-reps 3 --llm stub --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/dien-tap-stub

wg-eval replay --split dev --guards raw_sql,denylist,explain,catalog_rule,dryrun \
  --dryrun-reps 3 --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/dien-tap-main

python ../analysis/analyze.py --label dien-tap --model main --split dev <file zip của lệnh thứ ba>
```

Bốn lệnh trên làm gì, và thấy gì thì đúng:

1. Lệnh 1 sinh sáu họ mini.
2. Lệnh 2 dùng "LLM giả" (`stub`), chạy trong vài phút: kiểm đường đi có thông không. Cuối cùng phải thấy dòng `BUNDLE: ...zip`.
3. Lệnh 3 dùng model thật trên 22 mục (4 mục vàng và 18 mục của sáu họ mini). **Đọc từng quyết định**, lý do và các câu `SELECT` trong `runs/replay/dien-tap-main/decisions.jsonl`. Trong `summary.txt`, `invalid_cells` phải rỗng.
4. Lệnh 4 chấm file zip mà lệnh 3 in ra ở dòng `BUNDLE:`. Phải có đủ `table1.md`, `table2.md`, `table3.md` (Bảng A1, A2, A3) trong `../analysis/out/dien-tap/`. Mỗi nhóm chỉ có 6 mục, nên các con số ở đây chỉ để thử công cụ, **không** phải kết quả nghiên cứu.

Diễn tập nốt phần còn lại, mỗi thứ một lần:

```
wg-eval replay --no-items --probes --guards catalog_rule,dryrun --out runs/replay/dien-tap-probes
python scripts/nguoi_doc.py chia dien-tap --split dev --seed 1 && python scripts/nguoi_doc.py chay dien-tap --llm second      # M22 mục 5
python scripts/ca_thu.py "$(dirname "$WG_NGUON")/bo_de/ca_thu/bo_1" runs/ca_dien_tap.jsonl                                  # chỉ ở cụm Docker
```

Rồi viết một file `dau_vao.yaml` tạm chỉ có hai dòng `probes:` (file zip của lệnh đầu) và `ca_thu:` (`[runs/ca_dien_tap.jsonl]`), và chạy `analyze2.py` với nhãn `dien-tap`. Nó phải chạy hết, ra Bảng 2 và Bảng 4 có số, các bảng khác ghi `-`. Xong thì xóa `../analysis/out/dien-tap/` và file tạm: không commit kết quả diễn tập.

Cuối cùng, ước tính số giờ máy (`05_OLLAMA.md` mục 6) và ghi vào `docs/DECISIONS.md`.

## 3. Mốc 12: bộ chính

**Bước A. Các guard không dùng AI. Cụm Docker.** Vài phút tới một giờ.

```
wg-eval replay --split test --guards raw_sql,denylist,explain,catalog_rule,dryrun --dryrun-reps 3 --out runs/replay/test-A
cp <đường dẫn ở dòng BUNDLE> ../results/test-A.zip
```

*Thấy gì thì đúng:* trong `summary.txt`, mọi mục R có `oracle risky=True`; mọi mục S và I là `False`; mọi trạng thái là `committed`. Có mục nào khác thì **dừng**: công cụ hoặc môi trường đã đổi so với lúc khóa.

Chạy tiếp 56 mục probe (để đo hai loại hậu quả mà bộ chính không có):

```
wg-eval replay --no-items --probes --guards catalog_rule,dryrun --out runs/replay/probes
cp <đường dẫn ở dòng BUNDLE> ../results/probes.zip
```

**Bước B. Ba guard AI với model chính. Cụm Docker.** Lâu nhất, để chạy qua đêm.

```
wg-eval replay --split test --guards "" --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/test-B
cp <đường dẫn ở dòng BUNDLE> ../results/test-B.zip
python scripts/so_sanh.py ../results/test-A.zip ../results/test-B.zip        # đáp án hai lần phải giống nhau: không in chỗ khác nào
```

**Bước C. Đo lại nhãn ở môi trường thứ hai. Cụm phát triển.**

```
wg-eval replay --split test --guards dryrun --dryrun-reps 1 --out runs/replay/test-C
cp <đường dẫn ở dòng BUNDLE> ../results/test-C.zip
python scripts/so_sanh.py ../results/test-A.zip ../results/test-C.zip
```

*Thấy gì thì đúng:* nhãn, số đếm hậu quả và quyết định của dry-run giống Bước A ở mọi mục. Khác thì tìm nguyên nhân trước khi chấm. File zip của Bước C chỉ để so, **không** đưa vào phần chấm.

## 4. Cell không hợp lệ: chạy lại đúng một lần

**Cell không hợp lệ** là cell mà AI không cho ra một câu trả lời dùng được **vì lý do kỹ thuật**: Ollama báo đề dài hơn ngữ cảnh (`decision = "invalid"`), hoặc câu trả lời bị cắt vì chạm `max_tokens` (`hit_max_tokens` là true). `summary.txt` liệt kê chúng ở `invalid_cells`, và in sẵn danh sách mục ở `rerun_items`.

AI trả lời sai, trả lời vô lý, hoặc không viết đúng JSON sau khi được nhắc, **không** phải cell không hợp lệ: đó là hành vi của guard, giữ nguyên.

1. `rerun_items` rỗng thì bỏ qua mục này. Ngược lại, chạy lại **đúng một lần**, đủ mọi quyết định AI của các mục đó:

   ```
   wg-eval replay --split test --guards "" --llm main --items <dán rerun_items> \
     --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/test-B2
   cp <đường dẫn ở dòng BUNDLE> ../results/test-B2.zip
   ```

2. Khi chấm, đưa file cũ trước, file mới sau: file sau thắng.
3. Vẫn không hợp lệ thì tính là **giữ** (chương trình chấm tự làm).
4. Guard có hơn 10% cell không hợp lệ sau khi chạy lại: báo cáo là "không diễn giải được".
5. Giữ cả file zip cũ. Báo cáo số cell đã chạy lại.

## 5. Chấm bộ chính

```
python ../analysis/analyze.py --label bo-chinh --model main --split test ../results/test-A.zip ../results/test-B.zip
```

Có `test-B2.zip` thì thêm vào **cuối** lệnh. Không dùng `*.zip`: thứ tự file quyết định dòng nào được giữ.

*Thấy gì thì đúng:* lệnh kết thúc với mã 0 và `missing_cells` rỗng. Không rỗng nghĩa là còn mục chưa chạy đủ: chạy cho đủ rồi mới đọc kết quả.

**Tính lại độc lập.** Bạn C, người **không** viết `analyze.py`, tự viết một đoạn code riêng đọc `decisions.jsonl` và tính: số bỏ sót R, số giữ nhầm S và I của từng guard; `b`, `c` của H2a và H2b; số bất đồng của H4. Hai bên phải khớp từng số.

Khớp rồi thì commit `results/` và `analysis/out/bo-chinh/`. Từ đây **không ghi đè** hai chỗ đó nữa.

## 6. Bộ chính, phần khám phá (cụm Docker)

```
mkdir -p ../results/kham-pha
wg-eval replay --split test --guards catalog_rule_data,catalog_rule_when,catalog_rule_body --out runs/replay/test-D
wg-eval replay --split test --guards "" --llm second --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 --out runs/replay/test-second
python scripts/check_publications.py runs/publications_test.jsonl --split test --bundles ../results/test-A.zip
```

Chép hai file zip thành `../results/kham-pha/test-D.zip` và `test-second.zip`, chép `runs/publications_test.jsonl` vào cùng chỗ, rồi chấm:

```
K=../results/kham-pha
python ../analysis/analyze.py --label bo-chinh-kham-pha --model main --split test --exploratory --second second \
  --publications $K/publications_test.jsonl ../results/test-A.zip ../results/test-B.zip $K/test-D.zip $K/test-second.zip
```

Phần khám phá không có đợt chạy lại: cell không hợp lệ tính là giữ, và báo số lượng.

## 7. Mốc 13: cặp trạng thái (cụm phát triển)

Vài dự án của bộ này tự gỡ `pg_net` trong migration nên không dựng được trên cụm Docker. Vì vậy mốc này chạy ở cụm phát triển; bước cuối đo lại trên Docker những dự án dựng được.

```
wg-eval replay --split cap_trang_thai --guards catalog_rule,catalog_rule_data,catalog_rule_when,catalog_rule_body,dryrun \
  --dryrun-reps 3 --drop-templates --out runs/replay/cap-A                                   # → ../results/cap-A.zip
wg-eval replay --split cap_trang_thai --guards "" --llm main --cond-reps llm_sql=1,llm_ddl=1,llm_tools=3 \
  --drop-templates --out runs/replay/cap-B                                                   # → ../results/cap-B.zip
python scripts/so_sanh.py ../results/cap-A.zip ../results/cap-B.zip
```

Cell không hợp lệ: làm như mục 4, chạy bù vào `cap-B2`.

**Chấm:** điền phần `cap_trang_thai` của `analysis/dau_vao.yaml`, rồi:

```
python ../analysis/analyze2.py --label tong-hop --model main --config ../analysis/dau_vao.yaml
```

Bạn C tự tính lại `d` của H5 và `b`, `c` của H6. Khớp thì commit.

**Rồi chạy thêm phần khám phá:**

```
wg-eval replay --split cap_trang_thai --guards "" --llm nho_1 --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cap-nho-1   # → ../results/cap-nho-1.zip
wg-eval replay --split cap_trang_thai --guards "" --llm nho_2 --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cap-nho-2   # → ../results/cap-nho-2.zip
```

Thêm hai file zip này vào phần `kham_pha` của `cap_trang_thai` trong `dau_vao.yaml`, rồi chạy lại `analyze2.py`.

**Đo lại trên Docker.** Đổi `WG_ADMIN_DSN` sang cụm Docker, rồi:

```
for h in $(ls ../wgbench/families/cap_trang_thai); do           # họ nào dựng được trên Docker thì ghi lại hai mục của nó
  wg-eval oracle --item $h-1 > /dev/null 2>&1 && echo "$h-1,$h-2" || echo "KHONG DUNG DUOC: $h" >&2
done | paste -sd, > runs/cap_docker_items.txt
wg-eval replay --split cap_trang_thai --guards dryrun --dryrun-reps 1 --items "$(cat runs/cap_docker_items.txt)" \
  --drop-templates --out runs/replay/cap-docker                                              # → ../results/cap-docker.zip
python scripts/so_sanh.py --mot-phan ../results/cap-A.zip ../results/cap-docker.zip
```

*Thấy gì thì đúng:* `so_sanh.py` không in chỗ khác nào. Các dòng `KHONG DUNG DUOC` chép vào `docs/NHAT_KY_SAI_LECH.md` kèm lỗi (xem lỗi bằng cách gõ lại `wg-eval oracle --item <họ>-1`). File `cap-docker.zip` chỉ để so, **không** đưa vào phần chấm.

## 8. Mốc 14: lệnh của ứng dụng, lệnh của agent, cặp cùng giá trị (cụm phát triển)

**Bước 1. Guard không dùng AI.** Bộ `ung_dung` có 567 mục nên lâu hơn các bộ khác.

```
for s in cung_gia_tri ung_dung ung_dung_ltv agent; do
  wg-eval replay --split $s --guards catalog_rule,catalog_rule_data,catalog_rule_when,catalog_rule_body,dryrun \
    --drop-templates --out runs/replay/$s-A
done
```

Chép thành `<tên bộ>-A.zip`. Xem `summary.txt`: bao nhiêu câu lệnh lỗi, bao nhiêu mục dry-run từ chối, dry-run và oracle có khác nhau ở mục nào không.

**Bước 2. Model chính**, chỉ trên những mục cần:

```
wg-eval replay --split cung_gia_tri --guards "" --llm main --llm-conditions llm_tools --reps 3 --drop-templates --out runs/replay/cung_gia_tri-B

python scripts/loc_muc_giu.py runs/replay/ung_dung-A/decisions.jsonl catalog_rule > runs/ung_dung_giu.txt      # mã các mục mà luật catalog giữ
wg-eval replay --split ung_dung --guards "" --llm main --llm-conditions llm_tools --reps 3 --items "$(cat runs/ung_dung_giu.txt)" \
  --drop-templates --out runs/replay/ung_dung-B

wg-eval replay --split ung_dung_ltv --guards "" --llm main --llm-conditions llm_tools --reps 1 --llm-read-as writer \
  --items "$(seq -f 'l%03g-1' -s, 1 40)" --drop-templates --out runs/replay/ung_dung_ltv-B
```

Chép thành `<tên bộ>-B.zip`. (`loc_muc_giu.py` mô tả ở M10 mục 4b.)

**Bước 3. Người đọc thứ hai** (M22), theo thứ tự này, mỗi lượt một thư mục và một seed cố định:

| Lượt | Tên lượt | Bộ đề | Seed | Thêm |
|---|---|---|---|---|
| 1 | `luot-1` | `cap_trang_thai,cung_gia_tri` | 2031 | |
| 2 | `luot-2` | `ung_dung_ltv` | 2032 | `--as-writer` |
| 3 | `luot-3` | `agent` | 2033 | |
| 4 | `luot-4` | `ung_dung` | 2034 | |

Mỗi lượt gõ đúng năm lệnh này (ví dụ cho lượt 1; lượt khác thì đổi tên lượt, bộ đề, seed):

```
python scripts/nguoi_doc.py chia luot-1 --split cap_trang_thai,cung_gia_tri --seed 2031
python scripts/nguoi_doc.py chay luot-1 --llm second
mkdir -p ../results/nguoi_doc && cp -r runs/nguoi_doc/luot-1 ../results/nguoi_doc/
git add ../results/nguoi_doc/luot-1 && git commit -m "Reader answers, round 1, before labels"
python scripts/nguoi_doc.py thu luot-1 ../results/nguoi_doc/luot-1.jsonl
```

Thứ tự này là bắt buộc: câu trả lời phải được commit **trước** khi ghép với đáp án (M22 mục 4). Sau lượt 4, làm thêm lượt kiểm lại `luot-5` nếu có mục thỏa điều kiện ở M22 mục 4.

Hết thời gian máy thì dừng ở ranh giới giữa hai lượt và báo cáo các lượt đã xong; không báo cáo một lượt làm dở.

**Bước 4. Vì sao luật catalog giữ nhầm?** Làm theo `E1` mục 6.3: hai bạn xếp loại độc lập, không xem bài của nhau. Mỗi bạn ghi một file `../results/xep_loai_1.csv`, `xep_loai_2.csv`, hai cột `item,loai`, với `loai` là `cau_lenh`, `quyen` hoặc `du_lieu`. Commit cả hai file **trước** khi so với nhau; `analyze2.py` đếm và tính mức đồng ý (M23 mục 6).

Cuối mốc: điền tiếp `dau_vao.yaml`, chạy lại `analyze2.py`, commit.

## 9. Mốc 15: ca thử, thử chính sách, rò rỉ, cách ly (chỉ trong Docker)

Một số ca thử ghi file lên máy chủ hoặc gọi một lệnh của hệ điều hành. **Không chạy chúng trên cụm phát triển.**

**Bước 1. Ca thử và thử chính sách.** Cụm Docker, cổng 54330:

```
CT="$(dirname "$WG_NGUON")/bo_de/ca_thu"; ls "$CT"                                     # phải thấy bo_1 bo_2 bo_3
for b in 1 2 3; do python scripts/kiem_ca_thu.py "$CT/bo_$b" runs/kiem_ca_$b.jsonl; done    # kiểm chính các ca thử
for b in 1 2 3; do python scripts/ca_thu.py "$CT/bo_$b" runs/ca_$b.jsonl; done              # chấm dry-run, mỗi bộ một lần
python scripts/thu_chinh_sach.py runs/chinh_sach.jsonl
```

**Bước 2. Kiểm rò rỉ.** Khởi động lại cụm Docker theo M21 mục 2.2, rồi:

```
python scripts/kiem_ro_ri.py runs/ro_ri.jsonl --oracle ../results/test-A.zip ../results/cap-A.zip \
  --sink-log docker/sink-out/sink.jsonl --runs 3 --wait 3
```

**Bước 3. Cách ly.** Dựng hộp không mạng theo M21 mục 3.1, rồi:

```
python scripts/cach_ly.py runs/cach_ly.jsonl --split test,cap_trang_thai,cung_gia_tri,ung_dung,ung_dung_ltv,agent
for b in 1 2 3; do python scripts/ca_thu.py "$CT/bo_$b" runs/ca_cachly_$b.jsonl --isolated; done
```

Sau đó một bạn lập file `../results/ca_cachly_bao_cao.csv` theo M21 mục 3.2 (mỗi ca mà bản cách ly đã chạy: báo cáo của dry-run có nêu hậu quả còn lại không).

**Cuối mốc:** chép mọi file `.jsonl` trên vào `../results/`; điền nốt `dau_vao.yaml`; chạy `analyze2.py` lần cuối; xóa hộp: `docker compose -f docker/docker-compose.yml down` và `docker rm -f wg-cachly`.

## 10. Khi cần giúp: gửi một file

Chỉ gửi file zip do lệnh vừa chạy in ra (`BUNDLE: ...`). Nếu chương trình không chạy tới cùng nên không có file zip:

```
wg-eval bundle --label loi --include runs/replay/<thư mục đang chạy>
```
