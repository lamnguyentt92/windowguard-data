-- Register the three review scraper providers (App Store, Google Play, Reddit)
-- as first-class integrations. Each one owns its own integrations row driving
-- a single Python subprocess scraper via the shared `reviews_weekly` cron.
--
-- The earlier-iteration `reviews_upload` provider bundled all three scrapers
-- behind one integration row. That shape is retired: `reviews_upload` is now
-- the manual `.txt` review file upload provider only, and never lands in
-- integrations.provider.
--
-- ROLLBACK: drop the new providers from the CHECK clause and restore
-- `reviews_upload` if reviving the bundled shape.

ALTER TABLE integrations
  DROP CONSTRAINT IF EXISTS integrations_provider_check;

ALTER TABLE integrations
  ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN (
    'app_store_reviews', 'asana', 'clickup', 'fathom', 'fireflies', 'gmail',
    'google_meet', 'google_play_reviews', 'google_sheets', 'granola',
    'hubspot', 'notion', 'reddit_reviews', 'slack', 'tally', 'zendesk', 'zoom'
  ));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. Excludes calls-only manual_upload and the '
  'virtual reviews_upload (.txt file uploads) / csv_upload providers; see '
  'provider manifest dbProviderColumn. app_store_reviews / google_play_reviews '
  '/ reddit_reviews each own their own integration row driving a single '
  'Python subprocess scraper.';

-- Legacy bundled-reviews uniqueness constraint — no longer relevant. Each new
-- provider gets its own integration row and there is no "one per company"
-- restriction (a tenant can re-connect to update config).
DROP INDEX IF EXISTS integrations_one_reviews_upload_per_company;

-- Restate calls_provider_check unchanged. The manifest-parity test treats
-- the most recent migration touching either CHECK as the source of truth
-- for BOTH, so restating here keeps test parity even though no review
-- provider writes to calls.
ALTER TABLE calls
  DROP CONSTRAINT IF EXISTS calls_provider_check;

ALTER TABLE calls
  ADD CONSTRAINT calls_provider_check
  CHECK (provider IN (
    'asana', 'clickup', 'fathom', 'fireflies', 'gmail', 'google_meet',
    'google_sheets', 'granola', 'hubspot', 'manual_upload', 'notion', 'slack',
    'tally', 'zendesk', 'zoom'
  ));

COMMENT ON CONSTRAINT calls_provider_check ON calls IS
  'Valid call providers. Includes calls-only manual_upload; excludes '
  'csv_upload, reviews_upload, and the review scraper providers because '
  'none of them write to calls.';
