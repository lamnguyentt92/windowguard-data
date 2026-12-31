-- Migration A: Add payment/logistics fields to suppliers for proposal pre-fill
ALTER TABLE public.suppliers
  ADD COLUMN IF NOT EXISTS shipping_method TEXT DEFAULT '',
  ADD COLUMN IF NOT EXISTS bank_name TEXT DEFAULT '',
  ADD COLUMN IF NOT EXISTS iban TEXT DEFAULT '',
  ADD COLUMN IF NOT EXISTS delivery_time TEXT DEFAULT '';
