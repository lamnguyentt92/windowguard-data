-- Add first_insight_at to companies table
--
-- Persists when a company first generated insights. Used to distinguish
-- onboarding (State 1: checklist) from degraded (State 2: banner) UI.
-- One-way latch: once set, never cleared.

-- 1. Add column
ALTER TABLE companies ADD COLUMN IF NOT EXISTS first_insight_at TIMESTAMPTZ;

-- 2. Backfill for existing companies that already have insights
UPDATE companies c
SET first_insight_at = sub.earliest
FROM (
  SELECT company_id, MIN(created_at) AS earliest
  FROM insights
  WHERE status = 'active'
  GROUP BY company_id
) sub
WHERE c.id = sub.company_id
  AND c.first_insight_at IS NULL;

-- 3. Trigger function: set first_insight_at on first insight INSERT
CREATE OR REPLACE FUNCTION set_company_first_insight_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE companies
  SET first_insight_at = NOW()
  WHERE id = NEW.company_id
    AND first_insight_at IS NULL;
  RETURN NEW;
END;
$$;

-- 4. Trigger on insights table
DROP TRIGGER IF EXISTS after_insert_insight_set_first_insight ON insights;
CREATE TRIGGER after_insert_insight_set_first_insight
  AFTER INSERT ON insights
  FOR EACH ROW
  EXECUTE FUNCTION set_company_first_insight_at();

-- 5. Comment
COMMENT ON COLUMN companies.first_insight_at IS 'Timestamp of first insight generation. Set by trigger on insights INSERT, never cleared. Used to distinguish onboarding vs degraded UI state.';
