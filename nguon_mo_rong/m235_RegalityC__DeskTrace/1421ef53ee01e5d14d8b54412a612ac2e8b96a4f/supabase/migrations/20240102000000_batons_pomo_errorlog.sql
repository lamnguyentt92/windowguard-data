-- AsyncBaton, Pomodoro, and error log tables
-- Run after 20240101000000_initial.sql

-- Batons (async handoff cards)
create table if not exists batons (
  id                uuid primary key default uuid_generate_v4(),
  user_id           uuid references auth.users(id) on delete set null,
  task_name         text not null,
  current_state     text not null,
  open_questions    text not null default '',
  author            text not null default '',
  confidence_score  integer not null default 50 check (confidence_score between 0 and 100),
  summary           text not null default '',
  next_steps        text[] not null default '{}',
  ai_open_questions text[] not null default '{}',
  handoff_note      text not null default '',
  slug              text not null unique,
  created_at        timestamptz not null default now()
);

create index if not exists batons_slug_idx       on batons(slug);
create index if not exists batons_created_at_idx on batons(created_at desc);

-- Pomodoro sessions
create table if not exists pomo_sessions (
  id               uuid primary key default uuid_generate_v4(),
  user_label       text not null default '',
  focus_minutes    integer not null default 0,
  cycles_completed integer not null default 0,
  started_at       timestamptz not null,
  ended_at         timestamptz,
  created_at       timestamptz not null default now()
);

-- Error log (best-effort fallback — never blocks the main request)
create table if not exists error_log (
  id          uuid primary key default uuid_generate_v4(),
  context     text not null,
  message     text not null,
  occurred_at timestamptz not null default now()
);

-- RLS
alter table batons       enable row level security;
alter table pomo_sessions enable row level security;
alter table error_log    enable row level security;

-- Service role full access
create policy "service role all" on batons        for all using (auth.role() = 'service_role');
create policy "service role all" on pomo_sessions for all using (auth.role() = 'service_role');
create policy "service role all" on error_log     for all using (auth.role() = 'service_role');

-- Public read for shareable baton links
create policy "public read batons" on batons for select using (true);
