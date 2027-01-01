# 05. Ollama: chạy AI miễn phí trên máy mình

## 1. Ollama là gì, vì sao dùng nó

**Ollama** là một chương trình miễn phí. Nó tải một "bộ não AI" (gọi là **model**) về máy bạn, rồi cho chương trình khác hỏi model đó qua địa chỉ `http://127.0.0.1:11434`. Tải xong thì chạy được cả khi không có mạng.

Đề tài dùng Ollama vì ba lý do:

- **Miễn phí**, không cần thẻ, không cần khóa API.
- **Không đổi giữa chừng.** Model nằm trên máy mình, có mã nhận dạng (`digest`). Ai tải đúng `digest` đó cũng chạy đúng model đó.
- **Dữ liệu không rời khỏi máy.**

Đổi lại, model chạy trên máy mình nhỏ hơn và chậm hơn các dịch vụ trả tiền. Chuyện đó chấp nhận được: đề tài hỏi *thêm thông tin thì cùng một model làm tốt hơn bao nhiêu*, không hỏi model nào giỏi nhất.

> Trong thư viện của Ollama có những model mang chữ **`cloud`**. Chúng chạy trên máy chủ của Ollama và **tính tiền**. Không dùng chúng.

| Từ | Nghĩa |
|---|---|
| **token** | Mẩu chữ mà model đọc và viết. Với SQL, một token chừng 3 đến 4 ký tự |
| **ngữ cảnh** (`num_ctx`) | Model nhìn được tối đa bao nhiêu token cùng lúc. Càng lớn càng tốn bộ nhớ |
| **GPU, VRAM** | Card đồ họa, và bộ nhớ riêng của nó. Model nằm trọn trong VRAM thì chạy nhanh gấp nhiều lần so với chạy bằng CPU |
| **9b, 4b, 2b** | Cỡ của model: 9 tỷ, 4 tỷ, 2 tỷ con số. Lớn hơn thì thường giỏi hơn, nhưng chậm hơn và tốn bộ nhớ hơn |

## 2. Chọn máy và chọn model

Viết code và kiểm thử thì máy nào cũng được: dùng `stub` hoặc `qwen3.5:2b`.

Giai đoạn CHẠY cần **một** máy chạy Ollama cho cả nhóm. Bản in schema của dự án thật rất dài, có dự án tới hơn 70.000 token, nên `num_ctx` phải là **98304** và máy cần nhiều bộ nhớ:

| Model | Tải về | Bộ nhớ cần khi chạy với `num_ctx` 98304 |
|---|---|---|
| `qwen3.5:9b` | 6,6 GB | khoảng 10 GB |
| `gemma4:e4b` | 6,6 GB | khoảng 9 GB |
| `qwen3.5:4b` | 3,3 GB | khoảng 7,5 GB |
| `gemma4:e2b` | 4,6 GB | khoảng 6 GB |
| `qwen3.5:2b` | 2,7 GB | khoảng 5 GB |

(Số liệu với Ollama 0.40.26, chạy trên CPU. Máy của bạn có thể lệch một chút.) Cả năm model đều miễn phí, giấy phép Apache 2.0, và biết gọi công cụ.

Chọn theo máy tốt nhất mà nhóm có:

| Máy | `main` | `second` | `nho_1` | `nho_2` |
|---|---|---|---|---|
| GPU NVIDIA từ 12 GB VRAM | `qwen3.5:9b` | `gemma4:e4b` | `qwen3.5:4b` | `qwen3.5:2b` |
| GPU NVIDIA 8 GB VRAM, hoặc không GPU nhưng RAM từ 16 GB | `gemma4:e4b` | `qwen3.5:4b` | `gemma4:e2b` | `qwen3.5:2b` |

- `second` là model của **hãng khác** với `main`: để biết kết quả có riêng cho một hãng không. `nho_1`, `nho_2` **nhỏ hơn** `main`: để biết cỡ model ảnh hưởng thế nào.
- Không có GPU thì vẫn chạy được, nhưng tính bằng **ngày**. Đo trước rồi hãy quyết định (mục 6).
- Cả nhóm dùng **một** bộ model. Chọn ở mốc 7, ghi vào `docs/DECISIONS.md`. Từ Khóa 1 thì không đổi nữa, kể cả khi model trả lời kém.

Không bạn nào có máy đạt hàng thứ hai của bảng: báo giảng viên ngay ở mốc 0, đừng đợi tới giai đoạn CHẠY.

## 3. Cài đặt

Cài **trong** Ubuntu hoặc WSL2, cùng chỗ với code. (Trên Windows, chỉ cần trình điều khiển NVIDIA của Windows là WSL2 dùng được GPU. Đừng cài bản Ollama cho Windows: nó tự cập nhật, mà ta cần giữ nguyên một phiên bản.)

```
curl -fsSL https://ollama.com/install.sh | sh
ollama --version                       # cần 0.40 trở lên
ollama pull qwen3.5:2b                 # model nhỏ, khoảng 2,7 GB, để thử
```

`ollama --version` báo không kết nối được thì mở một cửa sổ khác, gõ `ollama serve` và để nó chạy.

Rồi đặt hai thiết lập, để Ollama chỉ làm một việc một lúc và chỉ giữ một model trong bộ nhớ. Gõ `sudo systemctl edit ollama`, dán vào chỗ trống ở đầu file, lưu lại:

```
[Service]
Environment="OLLAMA_NUM_PARALLEL=1"
Environment="OLLAMA_MAX_LOADED_MODELS=1"
```

rồi `sudo systemctl restart ollama`. Máy không dùng `systemctl` thì gõ:

```
OLLAMA_NUM_PARALLEL=1 OLLAMA_MAX_LOADED_MODELS=1 ollama serve
```

**WSL2** mặc định chỉ được dùng một nửa RAM của máy. Muốn nhiều hơn: tạo file `C:\Users\<tên bạn>\.wslconfig` có hai dòng `[wsl2]` và `memory=14GB` (chừa lại cho Windows khoảng 2 đến 4 GB), rồi gõ `wsl --shutdown` trong PowerShell và mở lại.

## 4. File cấu hình

```
mkdir -p ~/.wg
cp ~/windowguard-data/dac_ta/du_lieu/llm_config.yaml ~/.wg/llm_config.yaml
nano ~/.wg/llm_config.yaml          # sửa xong bấm Ctrl+O, Enter để lưu, Ctrl+X để thoát
```

Sửa bốn dòng `model_id` theo bảng ở mục 2, rồi tải đúng bốn model đó, mỗi model một lệnh, ví dụ `ollama pull qwen3.5:9b`. Gõ `ollama list` phải thấy đủ bốn tên. Ý nghĩa từng dòng: `03_QUY_UOC_DU_LIEU.md` mục 10.

**Máy chạy Ollama là máy khác?** Không mở Ollama ra mạng (nó không có mật khẩu). Từ máy chạy code, mở một đường hầm SSH và để nó chạy:

```
ssh -N -L 11434:127.0.0.1:11434 <tên đăng nhập>@<máy có GPU>
```

Từ đó, `http://127.0.0.1:11434` trên máy bạn chính là Ollama ở máy kia. File cấu hình giữ nguyên.

## 5. Thử xem đã dùng được chưa

Thử một model:

```
python3 ~/windowguard-data/dac_ta/du_lieu/thu_ollama.py --model qwen3.5:2b
```

Thử cả bốn model trong file cấu hình (làm ở mốc 7, và trước mỗi mốc 12 đến 15; gõ trong môi trường Python của `harness/`):

```
python3 ~/windowguard-data/dac_ta/du_lieu/thu_ollama.py --config ~/.wg/llm_config.yaml
```

Kết quả mong đợi, ví dụ:

```
Ollama 0.40.26 tai http://127.0.0.1:11434
main: qwen3.5:9b  (num_ctx 98304)
  [DAT] model da tai ve: digest 56671c2ab938
  [DAT] nap model vao bo nho
  [DAT] tra loi dung JSON
  [DAT] biet goi cong cu: SELECT COUNT(*) FROM orders
  [DAT] de qua dai thi bao loi: HTTP 400
second: gemma4:e4b  (num_ctx 98304)
  ...
TAT CA DAT (91 giay)
```

| Phép thử | Vì sao cần | Nếu `HONG` |
|---|---|---|
| model da tai ve | | Gõ đúng lệnh `ollama pull` mà nó in ra |
| nap model vao bo nho | Đủ bộ nhớ không | Đóng bớt chương trình khác; vẫn hỏng thì chọn model nhỏ hơn. **Đừng** giảm `num_ctx` ở giai đoạn CHẠY: đề của nhiều mục sẽ không vừa |
| tra loi dung JSON | Guard phải đọc được câu trả lời | Chạy lại một lần; vẫn hỏng thì đổi model |
| biet goi cong cu | `llm_tools` và người đọc thứ hai cần | Đổi model: không phải model nào cũng làm được |
| de qua dai thi bao loi | Ollama không được lặng lẽ cắt bớt đề | Cập nhật Ollama (chỉ **trước** Khóa 1) |

**Vì sao `think: false`?** Các model này có thể viết ra một đoạn "suy nghĩ" rất dài trước khi trả lời. Trên máy yếu, một câu trả lời khi đó mất nhiều phút thay vì dưới một phút, và hay bị cắt vì chạm `max_tokens`. Mọi model trong đề tài đều tắt phần này, để so cho công bằng.

## 6. Đo tốc độ, ước tính số giờ

```
python3 ~/windowguard-data/dac_ta/du_lieu/thu_ollama.py --config ~/.wg/llm_config.yaml --toc-do
```

Nó in tốc độ đọc, tốc độ viết, và số giờ ước tính cho những phần nặng nhất. Đây là ước tính thô: sau khi chạy được 10 mục đầu của một mốc, hãy tính lại bằng thời gian thật in trong `summary.txt`.

Chép các con số này vào `docs/DECISIONS.md`. Nếu tổng số giờ quá lớn:

1. Tìm máy khác có GPU (máy của bạn khác, phòng máy của khoa) trước khi nghĩ tới cách khác.
2. Chạy qua đêm, nhiều đêm. `--resume` cho phép dừng và chạy tiếp bất cứ lúc nào.
3. Bỏ bớt phần khám phá, theo thứ tự: `nho_2`, `nho_1`, `second` trên bộ chính. Ghi vào kế hoạch **trước** Khóa 1.
4. **Không** giảm số mục, số lần chạy, hay `num_ctx` của phần có kiểm định.

## 7. Lỗi hay gặp

| Thấy | Nguyên nhân | Cách sửa |
|---|---|---|
| `Khong goi duoc Ollama` | Ollama chưa chạy, hoặc đường hầm SSH đã đứt | `sudo systemctl start ollama`, hoặc `ollama serve`; mở lại đường hầm |
| Rất chậm, `ollama ps` ghi `100% CPU` dù máy có GPU | Chưa nhận GPU, hoặc model lớn hơn VRAM | Gõ `nvidia-smi` xem máy có thấy GPU không; đóng trò chơi, trình duyệt; chọn model nhỏ hơn |
| `ollama ps` ghi phần trăm cả CPU lẫn GPU | Model không vừa VRAM nên bị chia đôi | Chạy được, nhưng chậm. Model nhỏ hơn một cỡ thường nhanh hơn nhiều |
| HTTP 500, `process has terminated` | Hết bộ nhớ | Như "nap model vao bo nho" ở mục 5 |
| Chương trình dừng với `OllamaStopped` | Ollama bị tắt giữa chừng | Bật lại, gõ lại lệnh cũ kèm `--resume` |
| Máy tự ngủ giữa đêm | Thiết lập tiết kiệm điện | Tắt chế độ ngủ trước khi chạy lâu; cắm sạc |
| Mỗi lần hỏi đều phải chờ nạp model | Hai chương trình dùng hai `num_ctx` khác nhau, hoặc hai model thay nhau | Chỉ chạy một việc một lúc |

Xem model nào đang nằm trong bộ nhớ: `ollama ps`. Đuổi nó ra: `ollama stop <tên model>`.
