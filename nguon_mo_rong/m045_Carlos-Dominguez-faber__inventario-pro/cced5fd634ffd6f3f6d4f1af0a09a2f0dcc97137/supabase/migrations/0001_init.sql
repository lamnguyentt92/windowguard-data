-- Inventario Pro — esquema inicial (copy-paste ready para Supabase SQL Editor)
-- Modo Golden Path: ejecuta este script en un proyecto Supabase vacío, luego
-- pega las llaves en .env.local y la app usará el repositorio Supabase.

create extension if not exists "pgcrypto";

create table if not exists products (
  id uuid primary key default gen_random_uuid(),
  sku text not null unique,
  name text not null,
  category text not null,
  unit text not null default 'pza',
  price numeric not null default 0 check (price >= 0),
  stock integer not null default 0 check (stock >= 0),
  min_stock integer not null default 0 check (min_stock >= 0),
  created_at timestamptz not null default now()
);

create table if not exists movements (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references products(id) on delete cascade,
  type text not null check (type in ('in','out')),
  quantity integer not null check (quantity > 0),
  note text,
  created_at timestamptz not null default now()
);

create index if not exists movements_product_id_idx on movements(product_id);
create index if not exists movements_created_at_idx on movements(created_at desc);

-- Demo abierta (RLS permisiva para la sesión en vivo). Endurecer en producción.
alter table products enable row level security;
alter table movements enable row level security;

drop policy if exists "demo_all_products" on products;
drop policy if exists "demo_all_movements" on movements;
create policy "demo_all_products" on products for all using (true) with check (true);
create policy "demo_all_movements" on movements for all using (true) with check (true);

-- ⚠️ PRODUCCIÓN: reemplazar `using (true)` por políticas basadas en auth.uid()
-- y rol. El ajuste de stock debería envolverse en una función RPC para
-- garantizar atomicidad (read-modify-write transaccional).
