create table if not exists public.accordly_expansion_assessments (
  id uuid primary key default gen_random_uuid(),
  company_name text not null,
  contact_name text not null,
  contact_email text not null,
  phone_optional text,
  role text,
  company_type text,
  sector text,
  current_expansion_goal text not null,
  target_partner_type text,
  current_tools text,
  biggest_problem text not null,
  recent_missed_opportunity text,
  followup_process text,
  crm_usage text,
  paid_for_commercial_support text,
  budget_signal text,
  pricing_reaction text,
  pilot_interest text,
  consent_to_contact boolean not null default false,
  privacy_acknowledged boolean not null default false,
  raw_answers_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint accordly_expansion_assessments_contact_email_format
    check (contact_email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
  constraint accordly_expansion_assessments_privacy_required
    check (privacy_acknowledged = true),
  constraint accordly_expansion_assessments_raw_answers_object
    check (jsonb_typeof(raw_answers_json) = 'object')
);

alter table public.accordly_expansion_assessments enable row level security;

revoke all on table public.accordly_expansion_assessments from anon;
revoke all on table public.accordly_expansion_assessments from authenticated;

grant insert on table public.accordly_expansion_assessments to anon;

create policy "Allow anonymous assessment submissions"
on public.accordly_expansion_assessments
for insert
to anon
with check (
  privacy_acknowledged = true
  and contact_email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'
  and length(trim(company_name)) > 1
  and length(trim(contact_name)) > 1
  and length(trim(current_expansion_goal)) > 1
  and length(trim(biggest_problem)) > 1
  and jsonb_typeof(raw_answers_json) = 'object'
);
