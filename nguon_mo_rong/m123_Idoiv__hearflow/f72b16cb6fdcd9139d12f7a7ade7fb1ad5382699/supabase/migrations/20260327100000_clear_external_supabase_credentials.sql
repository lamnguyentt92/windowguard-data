-- Clear encrypted credentials for removed external_supabase provider.
-- The provider was deactivated in 20260327000000 but credentials were left intact.
-- Defense-in-depth: remove encrypted tokens that are no longer needed.
-- PERMANENT: credentials cannot be recovered after this migration.
UPDATE public.integrations
SET credentials = NULL,
    updated_at = now()
WHERE provider = 'external_supabase';
