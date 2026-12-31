create table public.likes (
  id uuid primary key default gen_random_uuid(),
  liker_id uuid not null references auth.users(id) on delete cascade,
  liked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (liker_id, liked_id)
);

alter table public.likes enable row level security;

create policy "likes_insert_own" on public.likes
  for insert to authenticated with check (auth.uid() = liker_id and liker_id <> liked_id);

create policy "likes_select_related" on public.likes
  for select to authenticated using (auth.uid() = liker_id or auth.uid() = liked_id);

create table public.matches (
  id uuid primary key default gen_random_uuid(),
  user_a_id uuid not null references auth.users(id) on delete cascade,
  user_b_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_a_id, user_b_id)
);

alter table public.matches enable row level security;

create policy "matches_select_own" on public.matches
  for select to authenticated using (auth.uid() = user_a_id or auth.uid() = user_b_id);

create policy "matches_insert_participant" on public.matches
  for insert to authenticated with check (
    (auth.uid() = user_a_id or auth.uid() = user_b_id)
    and exists (select 1 from public.likes where liker_id = user_a_id and liked_id = user_b_id)
    and exists (select 1 from public.likes where liker_id = user_b_id and liked_id = user_a_id)
  );
