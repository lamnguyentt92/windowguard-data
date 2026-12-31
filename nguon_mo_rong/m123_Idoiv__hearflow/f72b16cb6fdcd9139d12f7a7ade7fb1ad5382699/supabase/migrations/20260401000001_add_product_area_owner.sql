-- Migration: Add Product Owner to Product Areas
-- Allows assigning a team member as the owner/PM of a product area.
-- Insights inherit their owner through their linked product area.

-- 1. Add unique constraint on users(id, company_id) to enable composite FK.
--    id is already PK so this is logically redundant but required by PostgreSQL
--    for composite foreign key targets.
ALTER TABLE users
  ADD CONSTRAINT uq_users_id_company UNIQUE (id, company_id);

-- 2. Add owner_id column to product_areas (nullable — owner is optional)
ALTER TABLE product_areas
  ADD COLUMN owner_id UUID;

-- 3. Composite FK for tenant isolation: owner must belong to the same company.
ALTER TABLE product_areas
  ADD CONSTRAINT fk_product_areas_owner_company
  FOREIGN KEY (owner_id, company_id)
  REFERENCES users(id, company_id)
  ON DELETE SET NULL;

-- 4. Partial index for owner lookups and filtering
CREATE INDEX idx_product_areas_owner
  ON product_areas(owner_id)
  WHERE owner_id IS NOT NULL;
