-- ============================================================================
-- Add hubspot to integrations provider CHECK constraint
-- Created: 2026-03-17
-- Purpose: Allow HubSpot as a CRM enrichment integration provider
-- ============================================================================
-- The crm_accounts table already includes 'hubspot' in its provider constraint
-- (see 20250101000005_data_tables.sql). This migration brings the integrations
-- table in sync so HubSpot OAuth credentials can be stored.
-- ============================================================================

-- Drop the existing provider constraint by name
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

-- Re-add with hubspot included
ALTER TABLE integrations
ADD CONSTRAINT integrations_provider_check
CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase', 'google_meet', 'hubspot'));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
