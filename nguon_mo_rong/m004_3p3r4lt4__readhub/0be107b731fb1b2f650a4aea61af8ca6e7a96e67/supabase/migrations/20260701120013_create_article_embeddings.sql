-- ARTICLE_EMBEDDINGS
-- Almacena las representaciones vectoriales del contenido de cada artículo,
-- usadas por el sistema RAG para búsqueda semántica.
--
-- Diseñado por chunk (no una fila por artículo) desde el inicio: aunque esta
-- fase no genera embeddings todavía, un artículo puede requerir dividirse en
-- varios fragmentos cuando se implemente la extracción de texto, y agregar
-- `chunk_index` más adelante obligaría a recrear la tabla con datos ya
-- cargados. `unique (article_id, chunk_index)` permite además reindexar de
-- forma idempotente (upsert) sin generar duplicados.
--
-- Dimensión del vector fijada en 1024 (Voyage AI, modelo voyage-3).
create table if not exists public.article_embeddings (
  id uuid primary key default gen_random_uuid(),
  article_id uuid not null references public.articles (id) on delete cascade,
  chunk_index int not null default 0,
  content text not null,
  embedding vector(1024) not null,
  created_at timestamptz not null default now(),
  unique (article_id, chunk_index)
);

create index if not exists idx_article_embeddings_article_id
  on public.article_embeddings (article_id);

-- Índice HNSW sobre distancia coseno: no requiere una muestra de datos
-- representativa para construirse (a diferencia de ivfflat, que necesita
-- filas ya cargadas para calcular sus centroides) y ofrece buen recall
-- incluso mientras la tabla crece desde cero, que es exactamente el estado
-- en el que queda esta fase (sin embeddings todavía).
create index if not exists idx_article_embeddings_embedding_hnsw
  on public.article_embeddings
  using hnsw (embedding vector_cosine_ops);

alter table public.article_embeddings enable row level security;
-- Sin políticas: igual que otras tablas internas del proyecto (p. ej.
-- `likes` sin SELECT), el acceso directo queda denegado por defecto para
-- `anon`/`authenticated`. La escritura de embeddings es una tarea de
-- servidor (pipeline de indexación, sesión siguiente) y la lectura pasa
-- únicamente por la función `security definer` `match_article_embeddings`
-- definida en la siguiente migración — el mismo patrón ya usado por
-- `get_public_articles`/`get_article_comments`.
