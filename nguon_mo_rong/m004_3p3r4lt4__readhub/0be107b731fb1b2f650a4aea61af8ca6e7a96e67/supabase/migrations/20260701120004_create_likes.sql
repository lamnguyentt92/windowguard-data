-- LIKES
-- Un usuario solamente puede registrar un like por artículo.
create table if not exists public.likes (
  id uuid primary key default gen_random_uuid(),
  article_id uuid not null references public.articles (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (article_id, user_id)
);

create index if not exists idx_likes_article_id on public.likes (article_id);

alter table public.likes enable row level security;
