-- Separate manual review uploads from scraper-driven ones.
--
-- The "Reviews Upload" card on /dashboard/integrations counts and surfaces
-- processing state from review_uploads. The Customer Reviews integration
-- (App Store / Play Store / Reddit scrapers in scrape-review-source.ts)
-- writes into the same table, which leaks the scraper's syncing state into
-- the manual upload card.
--
-- Adding an explicit origin column lets the API filter by source and keeps
-- the two surfaces visually independent.
--
-- ROLLBACK: ALTER TABLE review_uploads DROP COLUMN origin;

BEGIN;

ALTER TABLE review_uploads
  ADD COLUMN IF NOT EXISTS origin TEXT NOT NULL DEFAULT 'manual'
    CHECK (origin IN ('manual', 'scraper'));

COMMENT ON COLUMN review_uploads.origin IS
  'How this upload entered the system: "manual" (user-uploaded via /api/v1/review-uploads) or "scraper" (auto-synced by scrape-review-source.ts for the reviews_upload integration).';

-- Backfill scraper-origin rows from the deterministic filename pattern the
-- scraper uses (`auto-{appstore|playstore|reddit}-YYYY-MM-DD.txt`). Manual
-- uploads keep the default 'manual' tag.
UPDATE review_uploads
SET origin = 'scraper'
WHERE filename LIKE 'auto-appstore-%'
   OR filename LIKE 'auto-playstore-%'
   OR filename LIKE 'auto-reddit-%';

CREATE INDEX IF NOT EXISTS idx_review_uploads_company_origin
  ON review_uploads(company_id, origin);

COMMIT;
