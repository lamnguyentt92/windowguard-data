-- 0002_user_activity.sql

create table reviews (
  id uuid primary key default gen_random_uuid(),
  tool_id uuid references tools(id) on delete cascade,
  user_id uuid references profiles(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  title text,
  body text,
  status text not null default 'visible' check (status in ('visible','flagged','removed')),
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  unique(tool_id, user_id)
);

-- Reuse the update_updated_at_column function from 0001
create trigger update_reviews_updated_at
before update on reviews
for each row
execute function update_updated_at_column();

create table bookmarks (
  user_id uuid references profiles(id) on delete cascade,
  tool_id uuid references tools(id) on delete cascade,
  created_at timestamptz default now(),
  primary key (user_id, tool_id)
);

create table inventory_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  tool_id uuid references tools(id) on delete cascade,
  custom_category text,
  notes text,
  added_at timestamptz default now(),
  unique(user_id, tool_id)
);

create table playlists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  title text not null,
  slug text not null,
  description text,
  is_public boolean default true,
  cover_image_url text,
  created_at timestamptz default now(),
  unique(user_id, slug)
);

create table playlist_items (
  id uuid primary key default gen_random_uuid(),
  playlist_id uuid references playlists(id) on delete cascade,
  tool_id uuid references tools(id) on delete cascade,
  position int not null,
  note text
);

-- Enable RLS
alter table reviews enable row level security;
alter table bookmarks enable row level security;
alter table inventory_items enable row level security;
alter table playlists enable row level security;
alter table playlist_items enable row level security;

-- reviews policies
create policy "reviews: public select where status='visible'"
on reviews for select
to public
using (status = 'visible');

create policy "reviews: insert/update/delete only where user_id = auth.uid()"
on reviews for all
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- bookmarks policies
create policy "bookmarks: select/insert/update/delete only where user_id = auth.uid()"
on bookmarks for all
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- inventory_items policies
create policy "inventory_items: select/insert/update/delete only where user_id = auth.uid()"
on inventory_items for all
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- playlists policies
create policy "playlists: allow public select where is_public = true"
on playlists for select
to public
using (is_public = true);

create policy "playlists: select/insert/update/delete only where user_id = auth.uid()"
on playlists for all
to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- playlist_items policies
create policy "playlist_items: allow public select where playlist is public"
on playlist_items for select
to public
using (
  exists (
    select 1 from playlists
    where playlists.id = playlist_items.playlist_id
      and playlists.is_public = true
  )
);

create policy "playlist_items: select/insert/update/delete only where user_id = auth.uid()"
on playlist_items for all
to authenticated
using (
  exists (
    select 1 from playlists
    where playlists.id = playlist_items.playlist_id
      and playlists.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from playlists
    where playlists.id = playlist_items.playlist_id
      and playlists.user_id = auth.uid()
  )
);
