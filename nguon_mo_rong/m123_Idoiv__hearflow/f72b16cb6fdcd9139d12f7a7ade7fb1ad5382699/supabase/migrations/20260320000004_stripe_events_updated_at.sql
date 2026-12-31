-- ============================================================================
-- Migration: Add updated_at to stripe_events
-- ============================================================================
-- The webhook handler uses updated_at for stale-event reclaim CAS guards,
-- but the column was never created. Without it:
--   - existing.updated_at is always NULL → isStale is always true
--   - CAS guard .eq("updated_at", existing.updated_at) is never appended
--   - Two concurrent workers can both "win" the reclaim race (double-processing)
-- ============================================================================

ALTER TABLE stripe_events
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Auto-update updated_at on every UPDATE so CAS guards work correctly
CREATE OR REPLACE FUNCTION update_stripe_events_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Drop first for idempotency, then create
DROP TRIGGER IF EXISTS trg_stripe_events_updated_at ON stripe_events;

CREATE TRIGGER trg_stripe_events_updated_at
  BEFORE UPDATE ON stripe_events
  FOR EACH ROW EXECUTE FUNCTION update_stripe_events_updated_at();
