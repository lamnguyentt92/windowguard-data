-- Enable pg_trgm extension for fuzzy matching
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Create a robust search function that combines full-text search with trigram similarity
CREATE OR REPLACE FUNCTION search_tools(search_term text)
RETURNS SETOF tools AS $$
BEGIN
  RETURN QUERY
  SELECT *
  FROM tools
  WHERE
    status = 'published'
    AND (
      -- Full-text search on name, tagline, description
      to_tsvector('english', name || ' ' || coalesce(tagline, '') || ' ' || coalesce(description, '')) @@ plainto_tsquery('english', search_term)
      -- Fuzzy match on name (handles typos like 'namp' -> 'nmap')
      OR name % search_term
    )
  ORDER BY
    (
      -- Combine ts_rank and similarity score
      ts_rank(to_tsvector('english', name || ' ' || coalesce(tagline, '') || ' ' || coalesce(description, '')), plainto_tsquery('english', search_term))
      + similarity(name, search_term) * 2 -- Double weight for fuzzy name matches
    ) DESC;
END;
$$ LANGUAGE plpgsql STABLE;
