-- ============================================================
-- Full-text search on chunks for ⌘K command-palette snippet results.
-- Documents/folders fall back to ILIKE on title/name (small datasets,
-- fast enough). The FTS index is what makes "find that one paragraph
-- I wrote about derivatives" feasible at scale.
-- ============================================================

-- pg_trgm is required for the trigram indexes below — must exist first
create extension if not exists pg_trgm;

alter table public.chunks
  add column if not exists fts tsvector
  generated always as (to_tsvector('english', coalesce(content, ''))) stored;

create index if not exists chunks_fts_idx on public.chunks using gin (fts);

-- Title search index for documents (still per-user via RLS)
create index if not exists documents_title_trgm_idx
  on public.documents using gin (title gin_trgm_ops);

create index if not exists folders_name_trgm_idx
  on public.folders using gin (name gin_trgm_ops);
