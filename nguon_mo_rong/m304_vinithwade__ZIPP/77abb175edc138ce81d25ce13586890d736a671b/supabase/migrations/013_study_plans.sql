-- ============================================================
-- Study planner: extend the existing study_plans table from migration 001
-- with the columns the AI planner needs (title, duration, status, optional
-- folder ref + exam metadata grouping).
-- ============================================================

alter table public.study_plans
  add column if not exists title         text,
  add column if not exists folder_id     uuid references public.folders(id) on delete set null,
  add column if not exists duration_min  int  not null default 30,
  add column if not exists status        text not null default 'pending'
    check (status in ('pending', 'done', 'skipped')),
  add column if not exists plan_group_id uuid,    -- ties together sessions from one generation
  add column if not exists exam_date     date;

create index if not exists study_plans_user_when_idx
  on public.study_plans (user_id, scheduled_for);

create index if not exists study_plans_group_idx
  on public.study_plans (plan_group_id);
