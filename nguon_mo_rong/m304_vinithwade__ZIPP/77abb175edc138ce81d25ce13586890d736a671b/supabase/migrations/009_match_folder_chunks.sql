-- ============================================================
-- match_folder_chunks: semantic search across ALL documents in a folder.
-- Returns chunk snippets plus the document title for citation rendering.
-- ============================================================

create or replace function public.match_folder_chunks(
  query_embedding vector(1536),
  folder_id uuid,
  match_count int default 8
)
returns table (
  id              uuid,
  document_id     uuid,
  document_title  text,
  chunk_index     int,
  content         text,
  similarity      float
)
language sql stable
as $$
  select
    c.id,
    c.document_id,
    d.title as document_title,
    c.chunk_index,
    c.content,
    1 - (c.embedding <=> query_embedding) as similarity
  from public.chunks c
  join public.documents d on d.id = c.document_id
  where d.folder_id = match_folder_chunks.folder_id
    and d.status = 'ready'
  order by c.embedding <=> query_embedding
  limit match_count;
$$;

grant execute on function public.match_folder_chunks(vector, uuid, int) to authenticated;
