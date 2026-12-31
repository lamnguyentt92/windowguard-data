-- =============================================================================
-- 0006 — Danh mục buồng giam
--
-- Trước đây `prisoners.cell_block` là ô chữ tự do, ai gõ gì cũng được: "Buồng 3 —
-- Khu B", "B01", "buồng 3"... Không đếm được sĩ số theo buồng, không lọc được,
-- và nhập từ Excel thì mỗi người ghi một kiểu.
--
-- Giờ buồng giam là danh mục cố định: 48 buồng A01–A24 và B01–B24. Cột
-- `cell_block` đổi nghĩa thành MÃ buồng và có khoá ngoại trỏ sang bảng `cells`,
-- nên không thể ghi vào một buồng không tồn tại.
--
-- Giữ nguyên tên cột `cell_block` thay vì đổi thành `cell_code` để khỏi phải sửa
-- các truy vấn báo cáo, file Excel xuất ra và các mẫu in — chúng đều đang dùng
-- tên đó. Đổi tên chỉ để đẹp chữ mà đụng vào rất nhiều chỗ đang chạy tốt.
--
-- Chạy lại nhiều lần cũng không lỗi.
-- =============================================================================

create table if not exists cells (
  code       text primary key,                 -- A01 … A24, B01 … B24
  area       text not null,                    -- Khu A / Khu B
  capacity   int check (capacity is null or capacity > 0),
  note       text,
  active     boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_cells_area on cells (area);

drop trigger if exists trg_cells_touch on cells;
create trigger trg_cells_touch before update on cells
  for each row execute function touch_updated_at();

-- 48 buồng: A01–A24 thuộc Khu A, B01–B24 thuộc Khu B.
insert into cells (code, area)
select
  khu || lpad(so::text, 2, '0'),
  'Khu ' || khu
from unnest(array['A', 'B']) as khu
cross join generate_series(1, 24) as so
on conflict (code) do nothing;

-- -----------------------------------------------------------------------------
-- Chuyển dữ liệu cũ sang mã buồng
-- -----------------------------------------------------------------------------
--
-- Buồng cũ ghi kiểu chữ tự do nên KHÔNG suy ra được buồng mới một cách đúng đắn.
-- Người dùng đã chốt: gán lại theo thứ tự mã phạm nhân, PN-0001 → A01 …
-- PN-0009 → A09. Đây là gán tạm để có dữ liệu dùng được ngay, sửa lại bằng tay
-- hoặc bằng file Excel sau.
--
-- Lưu ý: thao tác này GHI ĐÈ buồng cũ, kể cả những giá trị tình cờ đã đúng mã
-- buồng (PN-0009 đang là 'B01' sẽ thành 'A09').
update prisoners p
   set cell_block = case
                      when o.rn <= 24 then 'A' || lpad(o.rn::text, 2, '0')
                      else null
                    end
  from (select id, row_number() over (order by code) as rn from prisoners) o
 where p.id = o.id;

-- Khoá ngoại đặt SAU khi dữ liệu đã sạch, nếu không sẽ lỗi vì các giá trị
-- "Buồng 3 — Khu B" không trỏ tới buồng nào.
alter table prisoners drop constraint if exists prisoners_cell_block_fkey;
alter table prisoners
  add constraint prisoners_cell_block_fkey
  foreign key (cell_block) references cells (code)
  on update cascade on delete set null;

create index if not exists idx_prisoners_cell on prisoners (cell_block);

alter table cells enable row level security;

grant select, insert, update, delete on cells to service_role;
