-- Enable pgvector extension
CREATE EXTENSION IF NOT EXISTS vector;

-- Add embedding and layman_description to tools table
ALTER TABLE tools 
ADD COLUMN IF NOT EXISTS embedding vector(768),
ADD COLUMN IF NOT EXISTS layman_description text;

-- Create an index for faster vector searches
-- Note: Requires pgvector >= 0.5.0 for hnsw
CREATE INDEX IF NOT EXISTS tools_embedding_idx ON tools USING hnsw (embedding vector_cosine_ops);

-- Create a function to match tools based on vector cosine distance
-- Returns SETOF tools to preserve foreign key relationships for PostgREST
CREATE OR REPLACE FUNCTION match_tools(
  query_embedding vector(768),
  match_threshold float,
  match_count int
)
RETURNS SETOF tools AS $$
BEGIN
  RETURN QUERY
  SELECT *
  FROM tools
  WHERE status = 'published' 
    AND embedding IS NOT NULL
    -- cosine distance is '<=>' (1 - cosine_similarity).
    -- So cosine_similarity = 1 - (embedding <=> query_embedding)
    -- We want similarity > match_threshold, so distance < 1 - match_threshold
    AND (1 - (embedding <=> query_embedding)) > match_threshold
  ORDER BY embedding <=> query_embedding
  LIMIT match_count;
END;
$$ LANGUAGE plpgsql STABLE;
