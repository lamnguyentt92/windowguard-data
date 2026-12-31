-- FAVORITES
-- Artículos guardados por un usuario. Estructura preparada desde el inicio
-- aunque la funcionalidad pueda implementarse en fases posteriores.
create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  article_id uuid not null references public.articles (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists idx_favorites_article_id on public.favorites (article_id);

alter table public.favorites enable row level security;
