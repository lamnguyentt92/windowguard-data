-- 0007_announcements.sql
-- Site-wide announcement bar. Admins author rows; the public may read only the
-- single active one.

create table announcements (
  id uuid primary key default gen_random_uuid(),
  message text not null,
  link_url text,
  link_label text,
  is_active boolean not null default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table announcements enable row level security;

-- Anyone (including anon) may read the active announcement.
create policy "announcements_public_read"
  on announcements
  for select
  using (is_active = true);

-- Admins may read every row, including drafts.
create policy "announcements_admin_read"
  on announcements
  for select
  using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.role = 'admin'
    )
  );

-- Admins may create, edit, and delete announcements.
create policy "announcements_admin_insert"
  on announcements
  for insert
  with check (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.role = 'admin'
    )
  );

create policy "announcements_admin_update"
  on announcements
  for update
  using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.role = 'admin'
    )
  )
  with check (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.role = 'admin'
    )
  );

create policy "announcements_admin_delete"
  on announcements
  for delete
  using (
    exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.role = 'admin'
    )
  );

-- Only one row may be active at a time.
create unique index announcements_single_active
  on announcements (is_active)
  where is_active;

create trigger update_announcements_updated_at
before update on announcements
for each row
execute function update_updated_at_column();

insert into announcements (message, link_url, link_label, is_active)
values ('2OOls.dev is open for submissions', '/suggest', 'Submit a tool', true);
