-- Remove external_supabase provider from CHECK constraints
-- This provider is no longer supported.

-- Step 1: Mark any existing external_supabase integrations as inactive
UPDATE public.integrations
SET status = 'inactive',
    updated_at = now()
WHERE provider = 'external_supabase'
  AND status != 'inactive';

-- Step 2: Replace integrations.provider CHECK constraint (remove external_supabase)
-- Uses NOT VALID to avoid ACCESS EXCLUSIVE lock during full table scan,
-- then VALIDATE CONSTRAINT which only takes SHARE UPDATE EXCLUSIVE (reads still work).
ALTER TABLE public.integrations DROP CONSTRAINT IF EXISTS integrations_provider_check;
ALTER TABLE public.integrations ADD CONSTRAINT integrations_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload'))
  NOT VALID;
ALTER TABLE public.integrations VALIDATE CONSTRAINT integrations_provider_check;

-- Step 3: Replace calls.provider CHECK constraint (remove external_supabase)
ALTER TABLE public.calls DROP CONSTRAINT IF EXISTS calls_provider_check;
ALTER TABLE public.calls ADD CONSTRAINT calls_provider_check
  CHECK (provider IN ('zoom', 'fireflies', 'tally', 'google_sheets', 'google_meet', 'slack', 'gmail', 'manual_upload'))
  NOT VALID;
ALTER TABLE public.calls VALIDATE CONSTRAINT calls_provider_check;
