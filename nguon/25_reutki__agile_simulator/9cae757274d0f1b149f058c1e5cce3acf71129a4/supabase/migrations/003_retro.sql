-- 003_retro.sql
-- Retro Board Live schema: sticky notes, dot voting, action items
-- Phase 5.1, Plan 01: Retro board database foundation

-- gen_random_uuid() is built into PostgreSQL 13+ (used by Supabase)

-- =============================================================
-- RETRO_STICKIES TABLE
-- Participant-submitted sticky notes grouped by START/STOP/CONTINUE
-- =============================================================
create table retro_stickies (
  id uuid primary key default gen_random_uuid(),
  room_id uuid references rooms(id) on delete cascade,
  retro_column varchar(10) not null check (retro_column in ('start', 'stop', 'continue')),
  content text not null check (char_length(content) <= 140),
  participant_id uuid references participants(id) on delete set null,
  display_name varchar(100) not null default '',  -- stored at submit time for optional attribution
  is_anonymous boolean not null default true,
  created_at timestamptz default now()
);

-- Index for room-scoped sticky lookups
create index idx_retro_stickies_room_id on retro_stickies(room_id);

alter table retro_stickies enable row level security;

create policy "Stickies are viewable by everyone"
  on retro_stickies for select
  using (true);

create policy "Anyone can submit a sticky"
  on retro_stickies for insert
  with check (true);

-- =============================================================
-- RETRO_DOT_VOTES TABLE
-- 5 dots per person distributed across stickies (one per sticky)
-- REPLICA IDENTITY FULL required so DELETE events carry the old
-- row's sticky_id in the realtime payload.
-- =============================================================
create table retro_dot_votes (
  id uuid primary key default gen_random_uuid(),
  sticky_id uuid references retro_stickies(id) on delete cascade,
  participant_id uuid references participants(id) on delete cascade,
  room_id uuid references rooms(id) on delete cascade,  -- needed for realtime filter
  created_at timestamptz default now(),

  -- One vote per person per sticky
  unique (sticky_id, participant_id)
);

create index idx_retro_dot_votes_room_id on retro_dot_votes(room_id);
create index idx_retro_dot_votes_sticky_id on retro_dot_votes(sticky_id);

-- CRITICAL: required so DELETE realtime events carry the old row's sticky_id in the payload
alter table retro_dot_votes replica identity full;

alter table retro_dot_votes enable row level security;

create policy "Dot votes are viewable by everyone"
  on retro_dot_votes for select
  using (true);

create policy "Anyone can cast a dot vote"
  on retro_dot_votes for insert
  with check (true);

create policy "Anyone can retract a dot vote"
  on retro_dot_votes for delete
  using (true);

-- =============================================================
-- RETRO_ACTION_ITEMS TABLE
-- WHO/DO WHAT/BY WHEN for top-voted stickies
-- =============================================================
create table retro_action_items (
  id uuid primary key default gen_random_uuid(),
  sticky_id uuid references retro_stickies(id) on delete cascade,
  who varchar(100) not null,
  what text not null,
  by_when varchar(100) not null,
  created_at timestamptz default now()
);

alter table retro_action_items enable row level security;

create policy "Action items are viewable by everyone"
  on retro_action_items for select
  using (true);

create policy "Anyone can create an action item"
  on retro_action_items for insert
  with check (true);

-- =============================================================
-- REALTIME PUBLICATION
-- Add all three retro tables so postgres_changes subscriptions work
-- =============================================================
alter publication supabase_realtime add table retro_stickies;
alter publication supabase_realtime add table retro_dot_votes;
alter publication supabase_realtime add table retro_action_items;
