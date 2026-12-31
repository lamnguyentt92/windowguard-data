-- ============================================================================
-- Migration: Last-Owner Guard
-- ============================================================================
-- Defense-in-depth triggers that prevent removing or demoting the sole owner
-- of a company. API already blocks owner modification generically, but these
-- triggers guard against direct DB manipulation or future code bugs.
-- ============================================================================

-- ============================================================================
-- 1. Trigger function: prevent last owner removal / demotion
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_last_owner_removal()
RETURNS TRIGGER AS $$
DECLARE
  v_owner_count INT;
BEGIN
  -- Only check when deleting/demoting an owner
  IF TG_OP = 'DELETE' AND OLD.role != 'owner' THEN
    RETURN OLD;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    -- Only care if role is changing FROM owner
    IF OLD.role != 'owner' OR NEW.role = 'owner' THEN
      RETURN NEW;
    END IF;
  END IF;

  -- Count remaining owners in the company (excluding the current row)
  SELECT count(*) INTO v_owner_count
  FROM users
  WHERE company_id = OLD.company_id
    AND role = 'owner'
    AND id != OLD.id;

  IF v_owner_count = 0 THEN
    RAISE EXCEPTION 'Cannot remove or demote the last owner of a company'
      USING ERRCODE = 'P0008';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION public.prevent_last_owner_removal() IS
  'BEFORE DELETE/UPDATE trigger on users that prevents removing or demoting '
  'the sole owner of a company. Raises P0008 if this would leave no owners.';

-- ============================================================================
-- 2. Attach triggers to users table
-- ============================================================================

CREATE TRIGGER guard_last_owner_delete
  BEFORE DELETE ON users
  FOR EACH ROW
  EXECUTE FUNCTION prevent_last_owner_removal();

CREATE TRIGGER guard_last_owner_update
  BEFORE UPDATE OF role ON users
  FOR EACH ROW
  EXECUTE FUNCTION prevent_last_owner_removal();
