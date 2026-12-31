-- ============================================================================
-- Fix Provider Check Constraint
-- Created: 2025-02-06
-- Purpose: Ensure external_supabase provider is allowed in integrations table
-- ============================================================================
-- This migration ensures the provider CHECK constraint includes all valid
-- providers, fixing the "integrations_provider_check" violation error.
-- ============================================================================

-- Drop the existing constraint (auto-named by PostgreSQL)
-- The constraint may be named either:
--   - integrations_provider_check (default auto-naming)
--   - or use the inline CHECK constraint
-- We use DO block to safely handle either case

DO $$
DECLARE
  v_constraint_name TEXT;
BEGIN
  -- Find the provider check constraint
  SELECT conname INTO v_constraint_name
  FROM pg_constraint
  WHERE conrelid = 'integrations'::regclass
    AND contype = 'c'
    AND pg_get_constraintdef(oid) LIKE '%provider%';

  IF v_constraint_name IS NOT NULL THEN
    EXECUTE format('ALTER TABLE integrations DROP CONSTRAINT %I', v_constraint_name);
    RAISE NOTICE 'Dropped constraint: %', v_constraint_name;
  ELSE
    RAISE NOTICE 'No provider constraint found, will add fresh constraint';
  END IF;
END;
$$;

-- Re-add the constraint with all valid providers
ALTER TABLE integrations
ADD CONSTRAINT integrations_provider_check
CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'external_supabase'));

COMMENT ON CONSTRAINT integrations_provider_check ON integrations IS
  'Valid integration providers. See VALID_PROVIDERS in packages/shared/types/integrations.ts for authoritative list.';
