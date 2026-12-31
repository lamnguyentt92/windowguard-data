create table if not exists icons (
  id          uuid primary key default uuid_generate_v4(),
  project     text not null unique,
  icon_path   text not null,
  initials    text,
  color       text,
  generated   boolean not null default false,
  accepted_at timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index if not exists icons_project_idx on icons(project);

alter table icons enable row level security;

drop policy if exists "service role all" on icons;
create policy "service role all" on icons
  for all
  using (auth.role() = 'service_role')
  with check (auth.role() = 'service_role');

insert into storage.buckets (id, name, public)
values ('icons', 'icons', true)
on conflict (id) do nothing;
