-- =============================================================================
-- 0001_init.sql — Quản lý lưu ký & căng tin trại giam
-- Chạy trong Supabase SQL Editor (hoặc `supabase db push`).
-- Idempotent: chạy lại nhiều lần không lỗi.
-- =============================================================================

create extension if not exists pg_trgm;

-- -----------------------------------------------------------------------------
-- Enum
-- -----------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_type where typname = 'tx_type') then
    create type tx_type as enum ('deposit', 'purchase', 'withdrawal', 'adjustment');
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- Phạm nhân — mỗi người một tài khoản lưu ký
-- -----------------------------------------------------------------------------
create table if not exists prisoners (
  id            uuid primary key default gen_random_uuid(),
  code          text not null unique,                 -- mã phạm nhân, vd PN-0001
  full_name     text not null,
  date_of_birth date,
  gender        text check (gender in ('nam', 'nu') or gender is null),
  arrival_date  date,                                 -- ngày vào trại
  cell_block    text,                                 -- buồng giam / phân trại
  status        text not null default 'active'
                check (status in ('active', 'released', 'transferred')),
  balance       bigint not null default 0 check (balance >= 0),  -- số dư hiện tại (cache)
  monthly_limit bigint check (monthly_limit is null or monthly_limit >= 0), -- null = dùng mặc định
  photo_url     text,
  note          text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index if not exists idx_prisoners_status    on prisoners (status);
create index if not exists idx_prisoners_name_trgm on prisoners using gin (full_name gin_trgm_ops);
create index if not exists idx_prisoners_code_trgm on prisoners using gin (code gin_trgm_ops);

-- -----------------------------------------------------------------------------
-- Hàng hóa căng tin
-- -----------------------------------------------------------------------------
create table if not exists products (
  id             uuid primary key default gen_random_uuid(),
  code           text unique,
  name           text not null,
  unit           text not null default 'cái',
  price          bigint not null check (price >= 0),
  stock_quantity int not null default 0 check (stock_quantity >= 0),
  active         boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index if not exists idx_products_active on products (active);
create index if not exists idx_products_name_trgm on products using gin (name gin_trgm_ops);

-- -----------------------------------------------------------------------------
-- Hóa đơn bán căng tin
-- -----------------------------------------------------------------------------
create table if not exists orders (
  id             uuid primary key default gen_random_uuid(),
  receipt_no     text not null unique,                -- PT-YYYYMMDD-001
  prisoner_id    uuid not null references prisoners(id) on delete restrict,
  staff_name     text,
  total          bigint not null check (total >= 0),
  limit_exceeded boolean not null default false,      -- đơn này có vượt hạn mức tháng không
  note           text,
  created_at     timestamptz not null default now()
);

create index if not exists idx_orders_prisoner on orders (prisoner_id, created_at desc);
create index if not exists idx_orders_created  on orders (created_at desc);

-- Chi tiết hóa đơn. Tên + đơn giá là SNAPSHOT: hóa đơn cũ luôn hiện đúng
-- giá lúc bán kể cả khi bảng giá thay đổi về sau.
create table if not exists order_items (
  id           uuid primary key default gen_random_uuid(),
  order_id     uuid not null references orders(id) on delete cascade,
  product_id   uuid references products(id) on delete set null,
  product_name text not null,
  unit         text not null,
  unit_price   bigint not null,
  quantity     int not null check (quantity > 0),
  line_total   bigint not null
);

create index if not exists idx_order_items_order   on order_items (order_id);
create index if not exists idx_order_items_product on order_items (product_id);

-- -----------------------------------------------------------------------------
-- Sổ cái lưu ký — MỘT bảng duy nhất cho mọi loại giao dịch.
-- amount có dấu: > 0 là tiền vào (nộp), < 0 là tiền ra (rút / mua).
-- -----------------------------------------------------------------------------
create table if not exists transactions (
  id            uuid primary key default gen_random_uuid(),
  prisoner_id   uuid not null references prisoners(id) on delete restrict,
  type          tx_type not null,
  amount        bigint not null,
  balance_after bigint not null check (balance_after >= 0),  -- số dư ngay sau giao dịch (audit)
  order_id      uuid references orders(id) on delete set null,
  description   text,
  created_by    text,
  created_at    timestamptz not null default now()
);

create index if not exists idx_tx_prisoner_created on transactions (prisoner_id, created_at desc);
create index if not exists idx_tx_type_created     on transactions (type, created_at desc);
-- Phục vụ truy vấn "đã chi tháng này" của màn hình bán hàng.
create index if not exists idx_tx_monthly_spend
  on transactions (prisoner_id, created_at desc) include (amount)
  where type = 'purchase';

-- -----------------------------------------------------------------------------
-- Cấu hình + bộ đếm số phiếu
-- -----------------------------------------------------------------------------
create table if not exists app_settings (
  key   text primary key,
  value jsonb not null
);

insert into app_settings (key, value) values
  ('default_monthly_limit', to_jsonb(2000000::bigint)),
  ('enforce_monthly_limit', to_jsonb(false)),
  ('facility_name',    to_jsonb('TRẠI GIAM'::text)),
  ('facility_address', to_jsonb(''::text))
on conflict (key) do nothing;

create table if not exists receipt_counters (
  business_date date primary key,
  last_seq      int not null
);

-- -----------------------------------------------------------------------------
-- Trigger cập nhật updated_at
-- -----------------------------------------------------------------------------
create or replace function touch_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists trg_prisoners_touch on prisoners;
create trigger trg_prisoners_touch before update on prisoners
  for each row execute function touch_updated_at();

drop trigger if exists trg_products_touch on products;
create trigger trg_products_touch before update on products
  for each row execute function touch_updated_at();

-- -----------------------------------------------------------------------------
-- RLS: BẬT trên mọi bảng nhưng KHÔNG tạo policy nào.
-- service_role bypass RLS nên server hoạt động bình thường; nếu anon key
-- có lộ thì cũng không đọc/ghi được dòng nào.
-- -----------------------------------------------------------------------------
alter table prisoners        enable row level security;
alter table products         enable row level security;
alter table orders           enable row level security;
alter table order_items      enable row level security;
alter table transactions     enable row level security;
alter table app_settings     enable row level security;
alter table receipt_counters enable row level security;
