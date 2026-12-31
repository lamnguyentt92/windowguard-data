-- ============================================================================
-- Migration: Fix search_path on update_updated_at_column()
-- ============================================================================
-- SECURITY: Adds SET search_path = '' to the update_updated_at_column()
-- trigger function for consistency with other RLS helpers (company_id(),
-- user_role()) and the search_path hardening in 20260329000002.
--
-- Without search_path pinning, a malicious schema could shadow NOW() or
-- other built-in functions. This is defense-in-depth — the trigger only
-- calls NOW() so the practical risk is minimal, but consistency matters.
-- ============================================================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = '';

COMMENT ON FUNCTION update_updated_at_column IS
  'Trigger function to auto-update updated_at column to current timestamp on row update.';