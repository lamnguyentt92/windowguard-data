-- 002_game_triggers.sql
-- game_events table + rooms broadcast trigger
-- Phase 2, Plan 01: Presenter dashboard server foundation

-- =============================================================
-- GAME_EVENTS TABLE
-- Stores game events for Phase 3 (Planning Poker votes etc.)
-- =============================================================
create table game_events (
  id uuid primary key default gen_random_uuid(),
  room_id uuid references rooms(id) on delete cascade,
  participant_id uuid references participants(id) on delete set null,
  game varchar not null,
  event_type varchar not null,
  payload jsonb default '{}',
  created_at timestamptz default now()
);

create index idx_game_events_room_id on game_events(room_id);
create index idx_game_events_room_game on game_events(room_id, game);

alter table game_events enable row level security;

create policy "Game events are viewable by everyone"
  on game_events for select
  using (true);

create policy "Anyone can submit game events"
  on game_events for insert
  with check (true);

-- =============================================================
-- ROOMS BROADCAST TRIGGER
-- Fires realtime.send to room:{code} channel when game_state
-- or active_game changes, so all clients receive updates
-- without polling.
-- =============================================================
create or replace function broadcast_room_state_change()
returns trigger
security definer
language plpgsql
as $$
begin
  perform realtime.send(
    jsonb_build_object(
      'active_game', new.active_game,
      'game_state', new.game_state,
      'updated_at', now()
    ),
    'game_state_changed',
    'room:' || new.code,
    false
  );
  return new;
end;
$$;

create trigger room_state_broadcast
  after update on rooms
  for each row
  when (
    old.game_state is distinct from new.game_state
    or old.active_game is distinct from new.active_game
  )
  execute function broadcast_room_state_change();
