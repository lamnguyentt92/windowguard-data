-- Añade `text/markdown` a los tipos MIME permitidos en el bucket
-- article-documents. No modifica la migración original
-- (20260701120010_create_article_storage_buckets.sql) — la agrega, tal
-- como pide el laboratorio.
--
-- Los 3 artículos semilla originales (supabase/seed.sql) siempre tuvieron
-- document_path en .md (articles/writer1/intro-postgresql.md, etc.),
-- evidencia de que el soporte de Markdown fue la intención original y
-- nunca llegó a implementarse — ni aquí (bucket) ni en
-- services/storage.service.ts / lib/documents/extract-text.ts (corregidos
-- junto con esta migración). Markdown es texto plano puro para efectos de
-- extracción: mismo tratamiento que .txt, sin parser adicional.
update storage.buckets
set allowed_mime_types = array[
  'text/plain',
  'text/markdown',
  'application/pdf',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
]
where id = 'article-documents';
