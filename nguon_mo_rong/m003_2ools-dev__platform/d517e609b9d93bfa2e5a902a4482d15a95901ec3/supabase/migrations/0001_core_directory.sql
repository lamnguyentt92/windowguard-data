-- 0001_core_directory.sql

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  display_name text,
  avatar_url text,
  bio text,
  role text not null default 'user' check (role in ('user','author','admin')),
  created_at timestamptz default now()
);

create table tools (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name text not null,
  tagline text,
  description text,
  prerequisites text,
  logo_url text,
  website_url text,
  github_owner text,
  github_repo text,
  status text not null default 'draft' check (status in ('draft','published','needs_maintainer','archived')),
  claimed_by uuid references profiles(id),
  verified_author boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table categories (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name text not null,
  description text
);

create table tool_categories (
  tool_id uuid references tools(id) on delete cascade,
  category_id uuid references categories(id) on delete cascade,
  primary key (tool_id, category_id)
);

create table collections (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name text not null,
  description text,
  curator_name text,
  curator_type text check (curator_type in ('developer','researcher','organization')),
  curator_url text,
  is_official boolean default false
);

create table tool_collections (
  tool_id uuid references tools(id) on delete cascade,
  collection_id uuid references collections(id) on delete cascade,
  primary key (tool_id, collection_id)
);

create table github_stats (
  tool_id uuid primary key references tools(id) on delete cascade,
  stars int default 0,
  forks int default 0,
  open_issues int default 0,
  contributors_count int default 0,
  last_commit_at timestamptz,
  last_release_at timestamptz,
  synced_at timestamptz
);

create table tool_resources (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  title text not null,
  url text not null,
  resource_type text check (resource_type in ('official_doc','video','article','course','other')),
  position int default 0
);

create table tool_faqs (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  question text not null,
  answer text not null,
  position int default 0
);

create table tool_updates (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  title text not null,
  body text not null,
  posted_by uuid references profiles(id),
  created_at timestamptz default now()
);

create table tool_media (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  media_url text not null,
  caption text,
  position int default 0
);

create index idx_tools_status on tools(status);
create index idx_tools_slug on tools(slug);

create or replace function update_updated_at_column()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger update_tools_updated_at
before update on tools
for each row
execute function update_updated_at_column();

-- Reusable check function for updates/inserts to tool-dependent content
create or replace function can_edit_tool(check_tool_id uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1
    from profiles
    where profiles.id = auth.uid()
      and profiles.role = 'admin'
  )
  or exists (
    select 1
    from tools
    where tools.id = check_tool_id
      and tools.claimed_by = auth.uid()
      and tools.verified_author = true
  );
$$;

-- Enable RLS on every table
alter table profiles enable row level security;
alter table tools enable row level security;
alter table categories enable row level security;
alter table tool_categories enable row level security;
alter table collections enable row level security;
alter table tool_collections enable row level security;
alter table github_stats enable row level security;
alter table tool_resources enable row level security;
alter table tool_faqs enable row level security;
alter table tool_updates enable row level security;
alter table tool_media enable row level security;

-- Profiles policies
create policy "profiles_select_public" on profiles for select to public using (true);
create policy "profiles_insert_own" on profiles for insert to authenticated with check (auth.uid() = id);
create policy "profiles_update_own" on profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- Tools policies
create policy "tools_select_published_or_admin" on tools for select to public 
using (
  status = 'published' or
  (auth.uid() is not null and exists (
    select 1 from profiles where profiles.id = auth.uid() and profiles.role = 'admin'
  ))
);

create policy "tools_update_allowed" on tools for update to authenticated 
using (can_edit_tool(id)) 
with check (can_edit_tool(id));
-- Inserts/deletes are service-role only, so no policies needed for authenticated.

-- Public select and service-role writes for metadata tables
create policy "categories_select_public" on categories for select to public using (true);
create policy "tool_categories_select_public" on tool_categories for select to public using (true);
create policy "collections_select_public" on collections for select to public using (true);
create policy "tool_collections_select_public" on tool_collections for select to public using (true);
create policy "github_stats_select_public" on github_stats for select to public using (true);

-- tool_resources policies
create policy "tool_resources_select_via_tool" on tool_resources for select to public 
using (
  exists (
    select 1 from tools
    where tools.id = tool_resources.tool_id
      and (tools.status = 'published' or exists (select 1 from profiles where profiles.id = auth.uid() and profiles.role = 'admin'))
  )
);
create policy "tool_resources_modify" on tool_resources for all to authenticated 
using (can_edit_tool(tool_id)) with check (can_edit_tool(tool_id));

-- tool_faqs policies
create policy "tool_faqs_select_via_tool" on tool_faqs for select to public 
using (
  exists (
    select 1 from tools
    where tools.id = tool_faqs.tool_id
      and (tools.status = 'published' or exists (select 1 from profiles where profiles.id = auth.uid() and profiles.role = 'admin'))
  )
);
create policy "tool_faqs_modify" on tool_faqs for all to authenticated 
using (can_edit_tool(tool_id)) with check (can_edit_tool(tool_id));

-- tool_updates policies
create policy "tool_updates_select_via_tool" on tool_updates for select to public 
using (
  exists (
    select 1 from tools
    where tools.id = tool_updates.tool_id
      and (tools.status = 'published' or exists (select 1 from profiles where profiles.id = auth.uid() and profiles.role = 'admin'))
  )
);
create policy "tool_updates_modify" on tool_updates for all to authenticated 
using (can_edit_tool(tool_id)) with check (can_edit_tool(tool_id));

-- tool_media policies
create policy "tool_media_select_via_tool" on tool_media for select to public 
using (
  exists (
    select 1 from tools
    where tools.id = tool_media.tool_id
      and (tools.status = 'published' or exists (select 1 from profiles where profiles.id = auth.uid() and profiles.role = 'admin'))
  )
);
create policy "tool_media_modify" on tool_media for all to authenticated 
using (can_edit_tool(tool_id)) with check (can_edit_tool(tool_id));
