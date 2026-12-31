-- ============================================================================
-- Add google_meet to integrations provider CHECK constraint
-- Created: 2026-03-13
-- Purpose: Allow Google Meet as an integration provider
-- ============================================================================
-- The calls table already includes google_meet in its provider constraint.
-- This migration brings the integrations table in sync.
--
-- backfill_status partial_success was already added in
-- 20250307000001_add_backfill_partial_success_status.sql, so no change needed.
-- ============================================================================

-- Drop the existing provider constraint by name
-- Note: Targets only the specific integrations_provider_check constraint.
DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.integrations'::regclass
      AND contype = 'c'
      AND conname = 'integrations_provider_check'
  LOOP
    EXECUTE format('ALTER TABLE public.integrations DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No provider constraint found, will add fresh constraint';
  END IF;
END;
$$;

-- Re-add with google_meet included
ALTER TABLE integrations
ADD CONSTRAINT integrations_provider_check
CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase', 'google_meet'));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
