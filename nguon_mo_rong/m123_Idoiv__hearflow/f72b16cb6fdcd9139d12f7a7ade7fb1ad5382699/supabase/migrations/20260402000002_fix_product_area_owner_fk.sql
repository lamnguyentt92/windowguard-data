-- ============================================================================
-- Migration: Fix Product Area Owner FK for PostgREST Compatibility
-- ============================================================================
-- PostgREST does not support composite FK hints for resource embedding.
-- The composite FK fk_product_areas_owner_company (owner_id, company_id) →
-- users(id, company_id) causes PGRST200 errors when used with the !hint syntax.
--
-- This migration replaces it with:
-- 1. A simple single-column FK: product_areas(owner_id) → users(id)
-- 2. A trigger to enforce tenant isolation (owner must belong to same company)
-- ============================================================================

-- 1. Drop the composite FK that PostgREST cannot resolve
ALTER TABLE product_areas
  DROP CONSTRAINT IF EXISTS fk_product_areas_owner_company;

-- 2. Drop the unique constraint on users(id, company_id) that was only needed
--    for the composite FK target (id is already PK so uniqueness is guaranteed)
ALTER TABLE users
  DROP CONSTRAINT IF EXISTS uq_users_id_company;

-- 3. Add a simple single-column FK that PostgREST can resolve
ALTER TABLE product_areas
  ADD CONSTRAINT fk_product_areas_owner
  FOREIGN KEY (owner_id)
  REFERENCES users(id)
  ON DELETE SET NULL;

-- 4. Create trigger function to enforce tenant isolation
--    (owner must belong to the same company as the product area)
CREATE OR REPLACE FUNCTION check_product_area_owner_company()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Skip check if owner_id is NULL (owner is optional)
  IF NEW.owner_id IS NULL THEN
    RETURN NEW;
  END IF;

  -- Verify the owner belongs to the same company
  IF NOT EXISTS (
    SELECT 1 FROM users
    WHERE id = NEW.owner_id
      AND company_id = NEW.company_id
  ) THEN
    RAISE EXCEPTION 'Product area owner must belong to the same company'
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;

-- 5. Attach trigger to product_areas for INSERT and UPDATE
CREATE TRIGGER trg_check_product_area_owner_company
  BEFORE INSERT OR UPDATE OF owner_id, company_id
  ON product_areas
  FOR EACH ROW
  EXECUTE FUNCTION check_product_area_owner_company();

-- 6. Notify PostgREST to reload its schema cache
NOTIFY pgrst, 'reload schema';
