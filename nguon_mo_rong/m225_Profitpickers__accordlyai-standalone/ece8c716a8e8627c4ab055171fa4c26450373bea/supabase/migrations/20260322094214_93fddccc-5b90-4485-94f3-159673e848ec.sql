
ALTER TABLE public.suppliers
  ADD COLUMN IF NOT EXISTS owner_name text DEFAULT '',
  ADD COLUMN IF NOT EXISTS owner_role text DEFAULT '',
  ADD COLUMN IF NOT EXISTS contact_name text DEFAULT '',
  ADD COLUMN IF NOT EXISTS contact_role text DEFAULT '',
  ADD COLUMN IF NOT EXISTS communication_channels jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS product_subcategory text DEFAULT '';
