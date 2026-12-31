-- Starter questions for the chat panel.
-- Generated once per note from its content (Haiku) and reused forever.
-- Stored as a JSONB array of strings; default empty array so the column
-- is always defined and the client never has to handle null.

alter table public.notes
  add column if not exists starter_questions jsonb not null default '[]'::jsonb;

-- No index needed — we always read this alongside content_md/content_json,
-- which is keyed on document_id (already indexed by the implicit PK there).
