-- ============================================================
-- Note comments — flat (no threads), anchored to a snippet of selected text.
-- We don't try to track exact text ranges in the editor (TipTap positions
-- shift with edits); storing the snippet is robust enough for "what did
-- you say about this paragraph?" use cases.
-- ============================================================

create table public.note_comments (
  id           uuid primary key default uuid_generate_v4(),
  document_id  uuid not null references public.documents(id) on delete cascade,
  user_id      uuid not null references public.profiles(id) on delete cascade,
  anchor_text  text not null,        -- the highlighted snippet at time of comment
  body         text not null,
  resolved     boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index note_comments_doc_idx on public.note_comments (document_id, created_at desc);
create index note_comments_user_idx on public.note_comments (user_id);

alter table public.note_comments enable row level security;

-- Comment author can do anything to their own comments
create policy "comments owner all" on public.note_comments
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- The note's owner can also see / resolve / delete comments on their notes
-- (so shared collaborators' comments are visible to the host)
create policy "comments visible to note owner" on public.note_comments
  for select using (
    exists (
      select 1 from public.documents d
      where d.id = note_comments.document_id and d.user_id = auth.uid()
    )
  );
create policy "comments resolvable by note owner" on public.note_comments
  for update using (
    exists (
      select 1 from public.documents d
      where d.id = note_comments.document_id and d.user_id = auth.uid()
    )
  );
