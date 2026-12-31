-- Fix processing_costs grants for authenticated role
--
-- Supabase's ALTER DEFAULT PRIVILEGES auto-grants INSERT, UPDATE, DELETE,
-- REFERENCES, TRIGGER, TRUNCATE to authenticated on new tables. The original
-- migration (20250215000001) only granted SELECT explicitly but didn't revoke
-- the extra default privileges, causing schema drift.

REVOKE INSERT ON TABLE public.processing_costs FROM authenticated;
REVOKE UPDATE ON TABLE public.processing_costs FROM authenticated;
REVOKE DELETE ON TABLE public.processing_costs FROM authenticated;
REVOKE REFERENCES ON TABLE public.processing_costs FROM authenticated;
REVOKE TRIGGER ON TABLE public.processing_costs FROM authenticated;
REVOKE TRUNCATE ON TABLE public.processing_costs FROM authenticated;
