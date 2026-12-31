-- =============================================================================
-- 0007 — Bỏ khái niệm "khu" khỏi buồng giam
--
-- Trước đây `cells.area` tách buồng thành Khu A / Khu B và trang quản lý nhóm
-- theo cột đó. Nhưng A/B chỉ là PHẦN ĐẦU CỦA TÊN buồng, không phải một tầng cấu
-- trúc riêng. Trại có thể đặt tên buồng kiểu khác, thêm dãy mới, hoặc dùng lại
-- cách đặt tên này cho chỗ khác — gắn cứng hai khu vào schema là tự trói tay.
--
-- Từ đây buồng giam chỉ có: mã (tên), sức chứa, ghi chú, còn dùng hay không.
-- Muốn ghi "Khu A" thì ghi vào ghi chú, hoặc đặt luôn vào tên buồng.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

alter table cells drop column if exists area;
drop index if exists idx_cells_area;
