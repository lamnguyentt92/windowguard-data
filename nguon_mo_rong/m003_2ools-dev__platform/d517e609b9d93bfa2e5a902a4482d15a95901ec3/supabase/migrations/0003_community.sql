-- 0003_community.sql

create table forum_threads (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  user_id uuid references profiles(id),
  title text not null,
  body text not null,
  status text default 'visible' check (status in ('visible','flagged','removed')),
  created_at timestamptz default now()
);

create table forum_replies (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid references forum_threads(id) on delete cascade,
  user_id uuid references profiles(id),
  body text not null,
  status text default 'visible' check (status in ('visible','flagged','removed')),
  created_at timestamptz default now()
);

create table author_claims (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  user_id uuid references profiles(id),
  proof_type text check (proof_type in ('github_file','oauth_org','email_domain')),
  proof_details jsonb,
  status text default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz default now()
);

create table maintainer_flags (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  flagged_by uuid references profiles(id),
  reason text,
  status text default 'open' check (status in ('open','acknowledged','resolved')),
  created_at timestamptz default now()
);

create table author_analytics_events (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  event_type text check (event_type in ('view','added_to_inventory','bookmark','click_github','click_website')),
  country text,
  created_at timestamptz default now()
);

-- Index for author_claims
create unique index on author_claims (tool_id, user_id) where status = 'pending';

-- Enable RLS
alter table forum_threads enable row level security;
alter table forum_replies enable row level security;
alter table author_claims enable row level security;
alter table maintainer_flags enable row level security;
alter table author_analytics_events enable row level security;

-- forum_threads policies
create policy "forum_threads: public select where status='visible'" 
on forum_threads for select to public using (status = 'visible');

create policy "forum_threads: authenticated insert" 
on forum_threads for insert to authenticated with check (user_id = auth.uid());

create policy "forum_threads: update own rows while visible" 
on forum_threads for update to authenticated using (user_id = auth.uid() and status = 'visible') with check (user_id = auth.uid());

create policy "forum_threads: delete own rows while visible" 
on forum_threads for delete to authenticated using (user_id = auth.uid() and status = 'visible');

-- forum_replies policies
create policy "forum_replies: public select where status='visible'" 
on forum_replies for select to public using (status = 'visible');

create policy "forum_replies: authenticated insert" 
on forum_replies for insert to authenticated with check (user_id = auth.uid());

create policy "forum_replies: update own rows while visible" 
on forum_replies for update to authenticated using (user_id = auth.uid() and status = 'visible') with check (user_id = auth.uid());

create policy "forum_replies: delete own rows while visible" 
on forum_replies for delete to authenticated using (user_id = auth.uid() and status = 'visible');

-- author_claims policies
create policy "author_claims: user can select own claims" 
on author_claims for select to authenticated using (user_id = auth.uid());

create policy "author_claims: user can insert own claims" 
on author_claims for insert to authenticated with check (user_id = auth.uid());

-- maintainer_flags policies
create policy "maintainer_flags: public select" 
on maintainer_flags for select to public using (true);

create policy "maintainer_flags: authenticated insert" 
on maintainer_flags for insert to authenticated with check (flagged_by = auth.uid());

-- author_analytics_events policies
-- Service-role only for BOTH insert and select. By omitting policies, RLS blocks all client access by default.
