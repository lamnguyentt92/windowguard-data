-- 0004_content_and_admin.sql

create table suggestions (
  id uuid primary key default gen_random_uuid(),
  tool_name text not null,
  tool_url text,
  submitter_type text check (submitter_type in ('owner','non_owner')),
  submitter_email text not null,
  proof_details jsonb,
  notes text,
  status text default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz default now()
);

create table feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id),
  email text,
  message text not null,
  category text,
  created_at timestamptz default now()
);

create table blog_posts (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  title text not null,
  excerpt text,
  body text not null,
  cover_image_url text,
  author_id uuid references profiles(id),
  status text default 'draft' check (status in ('draft','published')),
  published_at timestamptz,
  created_at timestamptz default now()
);

create table trending_posts (
  blog_post_id uuid primary key references blog_posts(id) on delete cascade,
  rank int not null,
  score numeric not null,
  computed_at timestamptz default now()
);

create table reblogs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  blog_post_id uuid references blog_posts(id) on delete cascade,
  comment text,
  created_at timestamptz default now(),
  unique(user_id, blog_post_id)
);

create table admin_audit_log (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid references profiles(id),
  action text not null,
  target_table text,
  target_id uuid,
  details jsonb,
  created_at timestamptz default now()
);

-- Enable RLS
alter table suggestions enable row level security;
alter table feedback enable row level security;
alter table blog_posts enable row level security;
alter table trending_posts enable row level security;
alter table reblogs enable row level security;
alter table admin_audit_log enable row level security;

-- suggestions policies
create policy "suggestions: anyone can insert" on suggestions for insert to public with check (true);
-- Select/Update are service-role only, so no policies provided for public or authenticated.

-- feedback policies
create policy "feedback: anyone can insert" on feedback for insert to public with check (true);
-- Select is service-role only.

-- blog_posts policies
create policy "blog_posts: public select where published" on blog_posts for select to public using (status = 'published');
-- Writes are service-role only.

-- trending_posts policies
create policy "trending_posts: public select" on trending_posts for select to public using (true);
-- Writes are service-role only.

-- reblogs policies
create policy "reblogs: public select" on reblogs for select to public using (true);
create policy "reblogs: insert own rows" on reblogs for insert to authenticated with check (user_id = auth.uid());
create policy "reblogs: delete own rows" on reblogs for delete to authenticated using (user_id = auth.uid());

-- admin_audit_log policies
-- Service-role only, no client access at all. No policies provided.
