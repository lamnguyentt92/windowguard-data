-- ============================================================
-- Note version history.
-- A snapshot is created automatically by the editor every ~5 minutes
-- of active editing, OR explicitly via the "Save version" button.
-- The most recent version is the one currently in `notes` — these are
-- the older snapshots you can preview / restore.
-- ============================================================

create table public.note_versions (
  id           uuid primary key default uuid_generate_v4(),
  document_id  uuid not null references public.documents(id) on delete cascade,
  content_md   text,
  content_json jsonb,
  label        text,
  created_by   uuid references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now()
);

create index note_versions_doc_idx on public.note_versions (document_id, created_at desc);

alter table public.note_versions enable row level security;

-- The note's owner can read / create / restore / delete their own versions
create policy "versions via document owner" on public.note_versions
  for all using (
    exists (
      select 1 from public.documents d
      where d.id = note_versions.document_id and d.user_id = auth.uid()
    )
  );
