-- =============================================================================
-- 0011 — Bật RLS cho bảng đếm số phiếu điều chỉnh
--
-- `adjustment_counters` được tạo ở migration 0005 nhưng QUÊN bật RLS, trong khi
-- mọi bảng khác của hệ thống đều bật.
--
-- Đây không phải chuyện hình thức. Cả mô hình bảo mật của dự án dựa trên một câu:
-- RLS bật trên mọi bảng và KHÔNG có policy nào, nên khoá `anon` có lộ cũng không
-- đọc được dòng nào. Một bảng quên bật là một lỗ hổng trong chính lời hứa đó —
-- và README đang khẳng định điều không còn đúng.
--
-- Dữ liệu trong bảng này chỉ là ngày và số thứ tự, không nhạy cảm. Nhưng nếu ai
-- đó lỡ tay `insert`/`update` được vào đây thì số phiếu điều chỉnh có thể trùng
-- hoặc nhảy cóc, tức là hỏng sổ sách.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

alter table adjustment_counters enable row level security;

grant select, insert, update, delete on adjustment_counters to service_role;
