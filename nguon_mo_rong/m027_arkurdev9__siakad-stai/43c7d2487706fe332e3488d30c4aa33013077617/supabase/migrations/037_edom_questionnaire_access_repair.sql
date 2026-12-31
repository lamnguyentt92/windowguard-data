-- Repair EDOM questionnaire schema drift between the legacy live schema and newer questionnaire workflow.

create table if not exists public.edom_questionnaires (
  id uuid primary key default gen_random_uuid(),
  tahun_akademik_id uuid references public.tahun_akademik(id) on delete set null,
  judul text not null,
  deskripsi text,
  start_date timestamptz not null,
  end_date timestamptz not null,
  is_active boolean not null default true,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.edom_questions add column if not exists questionnaire_id uuid references public.edom_questionnaires(id) on delete cascade;
alter table public.edom_questions add column if not exists kategori text;
alter table public.edom_questions add column if not exists pertanyaan text;
alter table public.edom_questions add column if not exists tipe text;
alter table public.edom_questions add column if not exists urutan integer default 0;
alter table public.edom_questions add column if not exists is_required boolean default true;
alter table public.edom_questions add column if not exists deleted_at timestamptz;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name = 'edom_questions' AND column_name = 'category') THEN
    EXECUTE 'UPDATE public.edom_questions SET kategori = coalesce(kategori, category, ''Pembelajaran'')';
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name = 'edom_questions' AND column_name = 'question_text') THEN
    EXECUTE 'UPDATE public.edom_questions SET pertanyaan = coalesce(pertanyaan, question_text)';
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name = 'edom_questions' AND column_name = 'sort_order') THEN
    EXECUTE 'UPDATE public.edom_questions SET urutan = coalesce(urutan, sort_order, 0)';
  END IF;
END $$;

update public.edom_questions
set
  kategori = coalesce(kategori, 'Pembelajaran'),
  tipe = coalesce(tipe, 'RATING'),
  urutan = coalesce(urutan, 0),
  is_required = coalesce(is_required, true);

alter table public.edom_responses add column if not exists questionnaire_id uuid references public.edom_questionnaires(id) on delete set null;
alter table public.edom_responses add column if not exists tahun_akademik_id uuid references public.tahun_akademik(id) on delete cascade;
alter table public.edom_responses add column if not exists dosen_id uuid references public.dosen(id) on delete cascade;
alter table public.edom_responses add column if not exists average_score numeric(4,2) not null default 0 check (average_score >= 0 and average_score <= 5);
alter table public.edom_responses add column if not exists comment text;
alter table public.edom_responses add column if not exists saran text;
alter table public.edom_responses add column if not exists created_at timestamptz not null default now();
alter table public.edom_responses add column if not exists updated_at timestamptz not null default now();

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name = 'edom_responses' AND column_name = 'comment') THEN
    EXECUTE 'UPDATE public.edom_responses SET saran = coalesce(saran, comment)';
  END IF;
END $$;

alter table public.edom_response_answers add column if not exists score integer;
alter table public.edom_response_answers add column if not exists nilai_rating integer check (nilai_rating >= 1 and nilai_rating <= 5);
alter table public.edom_response_answers add column if not exists jawaban_essay text;

alter table public.edom_response_answers alter column score drop not null;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name = 'edom_response_answers' AND column_name = 'score') THEN
    EXECUTE 'UPDATE public.edom_response_answers SET nilai_rating = coalesce(nilai_rating, score)';
  END IF;
END $$;

create index if not exists idx_edom_questionnaires_ta on public.edom_questionnaires(tahun_akademik_id);
create index if not exists idx_edom_responses_questionnaire on public.edom_responses(questionnaire_id);
create index if not exists idx_edom_responses_jadwal on public.edom_responses(jadwal_id);

alter table public.edom_questionnaires enable row level security;
alter table public.edom_questions enable row level security;
alter table public.edom_responses enable row level security;
alter table public.edom_response_answers enable row level security;

grant all privileges on table public.edom_questionnaires to service_role;
grant all privileges on table public.edom_questions to service_role;
grant all privileges on table public.edom_responses to service_role;
grant all privileges on table public.edom_response_answers to service_role;

grant select on table public.edom_questionnaires to authenticated;
grant select on table public.edom_questions to authenticated;
grant select on table public.edom_responses to authenticated;
grant select on table public.edom_response_answers to authenticated;

do $$
begin
  if exists (select 1 from pg_proc where proname = 'set_updated_at') then
    if not exists (select 1 from pg_trigger where tgname = 'trg_edom_questionnaires_updated') then
      create trigger trg_edom_questionnaires_updated before update on public.edom_questionnaires
      for each row execute function public.set_updated_at();
    end if;
    if not exists (select 1 from pg_trigger where tgname = 'trg_edom_questions_updated') then
      create trigger trg_edom_questions_updated before update on public.edom_questions
      for each row execute function public.set_updated_at();
    end if;
    if not exists (select 1 from pg_trigger where tgname = 'trg_edom_responses_updated') then
      create trigger trg_edom_responses_updated before update on public.edom_responses
      for each row execute function public.set_updated_at();
    end if;
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'edom_questionnaires' and policyname = 'Service role manage edom_questionnaires'
  ) then
    create policy "Service role manage edom_questionnaires"
    on public.edom_questionnaires for all to service_role
    using (true) with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'edom_questions' and policyname = 'Service role manage edom_questions'
  ) then
    create policy "Service role manage edom_questions"
    on public.edom_questions for all to service_role
    using (true) with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'edom_responses' and policyname = 'Service role manage edom_responses'
  ) then
    create policy "Service role manage edom_responses"
    on public.edom_responses for all to service_role
    using (true) with check (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'edom_response_answers' and policyname = 'Service role manage edom_response_answers'
  ) then
    create policy "Service role manage edom_response_answers"
    on public.edom_response_answers for all to service_role
    using (true) with check (true);
  end if;
end
$$;