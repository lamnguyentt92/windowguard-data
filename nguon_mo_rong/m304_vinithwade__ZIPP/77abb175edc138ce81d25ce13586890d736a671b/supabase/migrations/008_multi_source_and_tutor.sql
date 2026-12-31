-- ============================================================
-- 1. Multi-source documents
--    A document may have N source files (multiple recordings + uploads
--    combined into one note). When document_sources has rows for a
--    document, the pipeline ingests each in order; otherwise it falls
--    back to documents.storage_path / source_url for legacy single-source.
--
-- 2. Chat-mode flag
--    chat_messages now distinguishes 'chat' (RAG Q&A) from 'tutor'
--    (Socratic tutor session) so both can coexist on one document.
-- ============================================================

create type document_source_kind as enum ('audio', 'pdf', 'youtube', 'website');

create table public.document_sources (
  id           uuid primary key default uuid_generate_v4(),
  document_id  uuid not null references public.documents(id) on delete cascade,
  kind         document_source_kind not null,
  storage_path text,            -- for audio/pdf
  source_url   text,            -- for youtube/website
  order_index  int not null default 0,
  created_at   timestamptz not null default now(),
  check ((storage_path is not null) or (source_url is not null))
);
create index document_sources_doc_idx on public.document_sources (document_id, order_index);

alter table public.document_sources enable row level security;
create policy "document_sources via document" on public.document_sources
  for all using (
    exists (
      select 1 from public.documents d
      where d.id = document_sources.document_id and d.user_id = auth.uid()
    )
  );

-- ── Chat mode column ────────────────────────────────────
alter table public.chat_messages
  add column if not exists mode text not null default 'chat'
  check (mode in ('chat', 'tutor'));

create index if not exists chat_messages_mode_idx
  on public.chat_messages (document_id, user_id, mode, created_at);
