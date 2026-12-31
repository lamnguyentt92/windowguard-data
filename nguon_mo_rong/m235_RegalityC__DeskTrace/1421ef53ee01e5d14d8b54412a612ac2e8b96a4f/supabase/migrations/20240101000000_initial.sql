-- DeskTrace MVP schema

create extension if not exists "uuid-ossp";

create type context_item_type as enum ('past_note', 'open_task', 'decision', 'discussion');

-- Meetings table
create table meetings (
  id           uuid primary key default uuid_generate_v4(),
  title        text not null,
  scheduled_at timestamptz not null,
  attendees    text not null default '',
  brief_sent   boolean not null default false,
  created_at   timestamptz not null default now()
);

-- Context items — one flexible table replaces 4 specialized ones
create table context_items (
  id         uuid primary key default uuid_generate_v4(),
  meeting_id uuid not null references meetings(id) on delete cascade,
  type       context_item_type not null,
  content    text not null,
  author     text not null default '',
  created_at timestamptz not null default now()
);

-- Generated briefs
create table briefs (
  id         uuid primary key default uuid_generate_v4(),
  meeting_id uuid not null references meetings(id) on delete cascade,
  content    text not null,
  created_at timestamptz not null default now()
);

-- Indexes
create index on context_items(meeting_id);
create index on briefs(meeting_id);
create index on meetings(scheduled_at);

-- Row Level Security
alter table meetings      enable row level security;
alter table context_items enable row level security;
alter table briefs        enable row level security;

-- Allow all operations via service role (API routes use supabaseAdmin)
create policy "service role all" on meetings      for all using (auth.role() = 'service_role');
create policy "service role all" on context_items for all using (auth.role() = 'service_role');
create policy "service role all" on briefs        for all using (auth.role() = 'service_role');

-- Public read for briefs (shareable URLs)
create policy "public read briefs" on briefs for select using (true);
