-- =============================================================================
-- 0010 — Bỏ chức năng khôi phục
--
-- Người dùng chốt: nhật ký thì giữ, nhưng KHÔNG cần khôi phục dữ liệu về trạng
-- thái cũ.
--
-- Bỏ cả hàm lẫn cài đặt đi kèm, không chỉ ẩn khỏi giao diện: một hàm ghi đè dữ
-- liệu mà không còn chỗ nào gọi tới là thứ nằm im chờ gây bất ngờ, và cài đặt
-- `restore_window_days` thì không còn nghĩa lý gì.
--
-- Bảng `activity_log` và hai cột `row_before`/`row_after` GIỮ NGUYÊN. Nhật ký
-- vẫn lưu đầy đủ ảnh chụp dòng trước và sau — đó là bản ghi thô của dữ liệu, có
-- ích cho việc tra cứu về sau, không phải chỉ để phục vụ khôi phục.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

drop function if exists restore_activity(bigint);

delete from app_settings where key = 'restore_window_days';
