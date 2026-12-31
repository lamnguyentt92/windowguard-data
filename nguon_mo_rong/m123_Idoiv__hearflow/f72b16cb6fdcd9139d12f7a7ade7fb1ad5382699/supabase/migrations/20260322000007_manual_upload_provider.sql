-- ============================================================================
-- Migration: Manual Upload Provider
-- Created: 2026-03-22
-- Purpose: Add 'manual_upload' to calls.provider CHECK constraint
--          to support direct transcript file uploads (txt/docx)
-- ============================================================================
-- DEPENDENCIES:
--   - calls table from 20250101000004_integration_tables.sql
--   - calls_provider_check from 20260318000001_slack_integration.sql
-- ============================================================================
-- ROLLBACK:
--   ALTER TABLE public.calls DROP CONSTRAINT IF EXISTS calls_provider_check;
--   ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check
--     CHECK (provider IN ('zoom','fireflies','tally','google_sheets','external_supabase','google_meet','slack'));
-- ============================================================================

-- Drop existing calls provider constraint (dynamic lookup)
DO $$
DECLARE
  constraint_rec RECORD;
  found_any BOOLEAN := FALSE;
BEGIN
  FOR constraint_rec IN
    SELECT conname
    FROM pg_constraint
    WHERE conrelid = 'public.calls'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%provider%'
  LOOP
    EXECUTE format('ALTER TABLE public.calls DROP CONSTRAINT %I', constraint_rec.conname);
    RAISE NOTICE 'Dropped calls constraint: %', constraint_rec.conname;
    found_any := TRUE;
  END LOOP;

  IF NOT found_any THEN
    RAISE NOTICE 'No calls provider constraint found';
  END IF;
END;
$$;

-- Re-add calls provider constraint with manual_upload included
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'calls' AND column_name = 'provider'
  ) AND NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.calls'::regclass
      AND conname = 'calls_provider_check'
  ) THEN
    EXECUTE 'ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check CHECK (provider IN (''zoom'', ''fireflies'', ''tally'', ''google_sheets'', ''external_supabase'', ''google_meet'', ''slack'', ''manual_upload''))';
  END IF;
END;
$$;

-- Guard COMMENT so it only runs when the constraint exists
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.calls'::regclass
      AND conname = 'calls_provider_check'
  ) THEN
    EXECUTE $exec$COMMENT ON CONSTRAINT calls_provider_check ON public.calls IS
      'Valid call providers including manual_upload for direct transcript file uploads.'$exec$;
  END IF;
END;
$$;
