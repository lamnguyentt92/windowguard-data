-- Función SQL reutilizable para búsqueda semántica por similitud de coseno.
-- No se invoca todavía desde la aplicación (no existen Services/Route
-- Handlers para el sistema RAG en esta fase); queda lista para que
-- vector-search.service la consuma vía `supabase.rpc(...)` en una sesión
-- posterior.
--
-- Sigue el mismo patrón que get_public_articles/get_article_comments:
-- security definer + grant explícito, porque article_embeddings no tiene
-- ninguna política de SELECT (ver migración anterior). Filtra
-- explícitamente `is_public = true` para no filtrar por esta vía contenido
-- de artículos privados/borradores que las políticas RLS de `articles` sí
-- protegen.
create or replace function public.match_article_embeddings(
  query_embedding vector(1024),
  match_count int default 5,
  match_threshold float default 0.0
)
returns table (
  article_id uuid,
  chunk_index int,
  content text,
  similarity float
)
language sql
stable
security definer
set search_path = public
as $$
  select
    e.article_id,
    e.chunk_index,
    e.content,
    1 - (e.embedding <=> query_embedding) as similarity
  from public.article_embeddings e
  join public.articles a on a.id = e.article_id
  where a.is_public = true
    and 1 - (e.embedding <=> query_embedding) >= match_threshold
  order by e.embedding <=> query_embedding
  limit match_count;
$$;

grant execute on function public.match_article_embeddings(vector, int, float) to anon, authenticated;
