-- Extensión pgvector: tipo `vector` y métodos de acceso a índice ivfflat/hnsw,
-- requerida para almacenar y consultar embeddings de artículos (sistema RAG).
create extension if not exists vector;
