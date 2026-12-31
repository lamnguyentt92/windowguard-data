-- ============================================================
-- match_chunks: cosine-similarity nearest-neighbor search
-- over a single document's chunks. Used by the RAG chat endpoint.
--
-- Cosine distance: 0 = identical, 2 = opposite. Similarity = 1 - distance.
-- ============================================================

create or replace function public.match_chunks(
  query_embedding vector(1536),
  doc_id uuid,
  match_count int default 5
)
returns table (
  id uuid,
  chunk_index int,
  content text,
  similarity float
)
language sql stable
as $$
  select
    c.id,
    c.chunk_index,
    c.content,
    1 - (c.embedding <=> query_embedding) as similarity
  from public.chunks c
  where c.document_id = doc_id
  order by c.embedding <=> query_embedding
  limit match_count;
$$;

-- Allow authenticated users to call it (RLS on the underlying chunks table
-- still gates access — they can only retrieve chunks of documents they own).
grant execute on function public.match_chunks(vector, uuid, int) to authenticated;
