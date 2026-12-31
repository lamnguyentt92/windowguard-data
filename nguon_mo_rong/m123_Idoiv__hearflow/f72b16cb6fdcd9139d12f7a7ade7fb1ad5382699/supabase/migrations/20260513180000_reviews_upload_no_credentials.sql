-- Exempt the three review scraper providers from chk_active_has_credentials.
--
-- The original chk_active_has_credentials (added in
-- 20250220000001_make_credentials_nullable.sql) assumed every active
-- integration stores credentials -- which was true for the OAuth/API-key
-- providers we had at the time. Review scrapers are different:
--   * app_store_reviews, google_play_reviews: unauthenticated public endpoints.
--   * reddit_reviews: uses Hearflow-owned global env vars, never per-tenant tokens.
--
-- Without this exemption, POST /api/v1/integrations/reviews/connect fails
-- with 23514 ("new row for relation 'integrations' violates check
-- constraint 'chk_active_has_credentials'") on the initial INSERT because
-- the route stores `credentials = NULL` while `status = 'active'`.
--
-- ROLLBACK: drop this constraint and re-add the original definition:
--   ALTER TABLE integrations
--     ADD CONSTRAINT chk_active_has_credentials
--     CHECK (status != 'active' OR credentials IS NOT NULL);

ALTER TABLE integrations DROP CONSTRAINT IF EXISTS chk_active_has_credentials;

ALTER TABLE integrations
  ADD CONSTRAINT chk_active_has_credentials
  CHECK (
    status != 'active'
    OR credentials IS NOT NULL
    OR provider IN ('app_store_reviews', 'google_play_reviews', 'reddit_reviews')
  );

COMMENT ON CONSTRAINT chk_active_has_credentials ON integrations IS
  'Active integrations must have credentials, except the three review '
  'scraper providers (unauthenticated public scrapers + Hearflow-owned '
  'global Reddit creds). Inactive (soft-deleted) rows may have NULL '
  'credentials.';
