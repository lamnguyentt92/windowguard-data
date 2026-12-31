-- COMMENTS
create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  article_id uuid not null references public.articles (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  comment text not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_comments_article_id on public.comments (article_id);

alter table public.comments enable row level security;
