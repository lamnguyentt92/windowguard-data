-- ============================================================
-- Turbo AI clone — initial schema
-- Run in Supabase SQL editor, or: supabase db push
-- ============================================================

create extension if not exists "uuid-ossp";
create extension if not exists vector;

-- ============================================================
-- profiles  (mirrors auth.users 1:1, holds plan + usage)
-- ============================================================
create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  email       text not null,
  display_name text,
  plan        text not null default 'free' check (plan in ('free','pro','team')),
  created_at  timestamptz not null default now()
);

-- Auto-create a profile row whenever a new auth user signs up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, display_name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'name', split_part(new.email,'@',1)));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================
-- folders
-- ============================================================
create table public.folders (
  id              uuid primary key default uuid_generate_v4(),
  user_id         uuid not null references public.profiles(id) on delete cascade,
  parent_folder_id uuid references public.folders(id) on delete cascade,
  name            text not null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create index folders_user_idx on public.folders(user_id);

-- ============================================================
-- documents (a note's source — pdf, audio, youtube, blank)
-- ============================================================
create type document_source as enum ('blank','pdf','docx','pptx','audio','youtube','website');
create type document_status as enum ('pending','processing','ready','failed');

create table public.documents (
  id          uuid primary key default uuid_generate_v4(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  folder_id   uuid references public.folders(id) on delete set null,
  title       text not null default 'Untitled',
  source_type document_source not null,
  source_url  text,            -- external URL (youtube, website)
  storage_path text,           -- path in supabase storage bucket
  status      document_status not null default 'pending',
  error       text,
  created_at  timestamptz not null default now(),
  last_opened_at timestamptz not null default now()
);
create index documents_user_idx on public.documents(user_id);
create index documents_folder_idx on public.documents(folder_id);

-- ============================================================
-- notes (the AI-generated rich-text content for a document)
-- ============================================================
create table public.notes (
  id           uuid primary key default uuid_generate_v4(),
  document_id  uuid not null unique references public.documents(id) on delete cascade,
  content_md   text,                    -- markdown source-of-truth
  content_json jsonb,                   -- TipTap doc state
  yjs_state    bytea,                   -- CRDT state for collab
  updated_at   timestamptz not null default now()
);

-- ============================================================
-- chunks (for RAG / chat-with-notes)
-- ============================================================
create table public.chunks (
  id           uuid primary key default uuid_generate_v4(),
  document_id  uuid not null references public.documents(id) on delete cascade,
  chunk_index  int not null,
  content      text not null,
  embedding    vector(1536),            -- OpenAI text-embedding-3-small
  created_at   timestamptz not null default now()
);
create index chunks_document_idx on public.chunks(document_id);
create index chunks_embedding_idx on public.chunks
  using ivfflat (embedding vector_cosine_ops) with (lists = 100);

-- ============================================================
-- flashcards (with FSRS spaced-repetition state)
--   due_at is a real column (not computed from srs JSON) so
--   Postgres can index it — text→timestamptz casts aren't IMMUTABLE.
-- ============================================================
create table public.flashcards (
  id          uuid primary key default uuid_generate_v4(),
  document_id uuid not null references public.documents(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  front       text not null,
  back        text not null,
  due_at      timestamptz,            -- next review time (null = brand-new card)
  srs         jsonb not null default '{"stability":0,"difficulty":0,"reps":0,"lapses":0}'::jsonb,
  created_at  timestamptz not null default now()
);
create index flashcards_user_due_idx on public.flashcards(user_id, due_at);

-- ============================================================
-- quizzes
-- ============================================================
create table public.quizzes (
  id          uuid primary key default uuid_generate_v4(),
  document_id uuid not null references public.documents(id) on delete cascade,
  questions   jsonb not null,           -- [{type:'mcq'|'frq', prompt, choices?, answer}]
  created_at  timestamptz not null default now()
);

-- ============================================================
-- podcasts
-- ============================================================
create table public.podcasts (
  id          uuid primary key default uuid_generate_v4(),
  document_id uuid not null references public.documents(id) on delete cascade,
  audio_url   text not null,
  duration_sec int,
  transcript  text,
  created_at  timestamptz not null default now()
);

-- ============================================================
-- shares (for "Shared with Me")
-- ============================================================
create type share_perm as enum ('view','edit');
create table public.shares (
  id              uuid primary key default uuid_generate_v4(),
  document_id     uuid not null references public.documents(id) on delete cascade,
  shared_by_user_id uuid not null references public.profiles(id) on delete cascade,
  shared_with_user_id uuid not null references public.profiles(id) on delete cascade,
  permission      share_perm not null default 'view',
  created_at      timestamptz not null default now(),
  unique(document_id, shared_with_user_id)
);

-- ============================================================
-- chat_messages (chat-with-notes history)
-- ============================================================
create table public.chat_messages (
  id          uuid primary key default uuid_generate_v4(),
  document_id uuid not null references public.documents(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  role        text not null check (role in ('user','assistant')),
  content     text not null,
  created_at  timestamptz not null default now()
);
create index chat_messages_doc_idx on public.chat_messages(document_id, created_at);

-- ============================================================
-- usage_meter (monthly quota tracking for free-tier limits)
-- ============================================================
create table public.usage_meter (
  user_id        uuid not null references public.profiles(id) on delete cascade,
  month          date not null,         -- first day of the month
  documents      int not null default 0,
  audio_minutes  int not null default 0,
  ai_tokens_in   bigint not null default 0,
  ai_tokens_out  bigint not null default 0,
  primary key (user_id, month)
);

-- ============================================================
-- ROW LEVEL SECURITY
-- Every table is locked down: a user can only see their own rows.
-- ============================================================
alter table public.profiles      enable row level security;
alter table public.folders       enable row level security;
alter table public.documents     enable row level security;
alter table public.notes         enable row level security;
alter table public.chunks        enable row level security;
alter table public.flashcards    enable row level security;
alter table public.quizzes       enable row level security;
alter table public.podcasts      enable row level security;
alter table public.shares        enable row level security;
alter table public.chat_messages enable row level security;
alter table public.usage_meter   enable row level security;

-- profiles: user reads/updates their own row
create policy "profile self read"   on public.profiles for select using (auth.uid() = id);
create policy "profile self update" on public.profiles for update using (auth.uid() = id);

-- folders: full CRUD on your own
create policy "folders owner all" on public.folders
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- documents: owner OR shared-with
create policy "documents owner all" on public.documents
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "documents shared read" on public.documents
  for select using (
    exists (select 1 from public.shares s
            where s.document_id = documents.id and s.shared_with_user_id = auth.uid())
  );

-- notes: follow the document's permissions
create policy "notes via document" on public.notes
  for all using (
    exists (select 1 from public.documents d
            where d.id = notes.document_id and d.user_id = auth.uid())
    or exists (select 1 from public.shares s
               where s.document_id = notes.document_id and s.shared_with_user_id = auth.uid())
  );

-- chunks/quizzes/podcasts: owner only (read derived data)
create policy "chunks via document" on public.chunks
  for all using (
    exists (select 1 from public.documents d
            where d.id = chunks.document_id and d.user_id = auth.uid())
  );
create policy "quizzes via document" on public.quizzes
  for all using (
    exists (select 1 from public.documents d
            where d.id = quizzes.document_id and d.user_id = auth.uid())
  );
create policy "podcasts via document" on public.podcasts
  for all using (
    exists (select 1 from public.documents d
            where d.id = podcasts.document_id and d.user_id = auth.uid())
  );

-- flashcards: per-user (each user has their own SRS schedule)
create policy "flashcards owner all" on public.flashcards
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- shares: owner can manage; recipient can read
create policy "shares owner manage" on public.shares
  for all using (auth.uid() = shared_by_user_id) with check (auth.uid() = shared_by_user_id);
create policy "shares recipient read" on public.shares
  for select using (auth.uid() = shared_with_user_id);

-- chat: per user per document
create policy "chat owner all" on public.chat_messages
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- usage_meter: read own only (writes happen via service role from workers)
create policy "usage self read" on public.usage_meter for select using (auth.uid() = user_id);

-- ============================================================
-- STORAGE BUCKETS
-- Run after creating the buckets in Supabase dashboard, or via
-- supabase storage create. Bucket names: 'sources', 'podcasts'
-- ============================================================
-- Source files (PDFs, audio uploads) — private; access via signed URL
-- Podcast outputs — private; signed URLs for playback

-- Sample policy you'll add via dashboard:
-- (storage.foldername(name))[1] = auth.uid()::text
