-- 001_initial.sql
-- Database schema for Agile Playground: rooms and participants
-- Phase 1, Plan 02: Foundation data layer

-- gen_random_uuid() is built into PostgreSQL 13+ (used by Supabase)

-- =============================================================
-- ROOMS TABLE
-- =============================================================
create table rooms (
  id uuid primary key default gen_random_uuid(),
  code varchar(6) unique not null,
  presenter_password varchar not null,
  active_game varchar,
  game_state jsonb default '{}',
  created_at timestamptz default now()
);

-- Index for room lookup by code (join flow)
create index idx_rooms_code on rooms(code);

-- =============================================================
-- PARTICIPANTS TABLE
-- =============================================================
create table participants (
  id uuid primary key default gen_random_uuid(),
  room_id uuid references rooms(id) on delete cascade,
  session_id varchar not null,
  display_name varchar(30) not null,
  role varchar default 'participant',
  joined_at timestamptz default now(),

  -- One session per room (reconnection uses upsert on this constraint)
  unique (room_id, session_id)
);

-- Index for participant lookup by room
create index idx_participants_room_id on participants(room_id);

-- =============================================================
-- ROW LEVEL SECURITY
-- =============================================================
-- No auth in this app. RLS policies are permissive for the anon key.

alter table rooms enable row level security;
alter table participants enable row level security;

-- Rooms: SELECT for all (lookup by code), INSERT for all (room creation)
create policy "Rooms are viewable by everyone"
  on rooms for select
  using (true);

create policy "Anyone can create a room"
  on rooms for insert
  with check (true);

-- Participants: SELECT for all, INSERT for all (join), UPDATE for all (reconnect)
create policy "Participants are viewable by everyone"
  on participants for select
  using (true);

create policy "Anyone can join a room"
  on participants for insert
  with check (true);

create policy "Participants can update their own record"
  on participants for update
  using (true);
