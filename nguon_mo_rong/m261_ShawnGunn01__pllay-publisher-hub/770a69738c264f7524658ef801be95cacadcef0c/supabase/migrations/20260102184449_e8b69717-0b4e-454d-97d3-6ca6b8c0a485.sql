-- Fix remaining conflicting policies

-- 1. contracts: Remove overly permissive policy (super_admin only as per user preference)
DROP POLICY IF EXISTS "Authenticated users can view contracts" ON public.contracts;

-- 2. support_tickets: Remove overly permissive policy
DROP POLICY IF EXISTS "Authenticated users can view tickets" ON public.support_tickets;

-- 3. publisher_api_keys: Remove less restrictive policy
DROP POLICY IF EXISTS "Users can view API keys for their assigned publishers" ON public.publisher_api_keys;

-- Update to require admin role for API key access
DROP POLICY IF EXISTS "Users can view API keys for assigned publishers" ON public.publisher_api_keys;

CREATE POLICY "Admins can view API keys for assigned publishers" 
ON public.publisher_api_keys FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
);

-- 4. publisher_webhooks: Require admin role
DROP POLICY IF EXISTS "Users can view webhooks for publishers they have access to" ON public.publisher_webhooks;

CREATE POLICY "Admins can view webhooks for publishers" 
ON public.publisher_webhooks FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
);

-- 5. invitations: Restrict to super_admin only
DROP POLICY IF EXISTS "Admins can view all invitations" ON public.invitations;

CREATE POLICY "Super admins can view invitations" 
ON public.invitations FOR SELECT 
TO authenticated 
USING (has_role(auth.uid(), 'super_admin'::app_role));

-- 6. ceo_briefings: Restrict to super_admin only
ALTER TABLE public.ceo_briefings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Authenticated users can view ceo_briefings" ON public.ceo_briefings;
DROP POLICY IF EXISTS "Admins can view CEO briefings" ON public.ceo_briefings;

CREATE POLICY "Super admins can view CEO briefings" 
ON public.ceo_briefings FOR SELECT 
TO authenticated 
USING (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Super admins can manage CEO briefings" 
ON public.ceo_briefings FOR ALL 
TO authenticated 
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

-- 7. sales_leads: Already fixed earlier, but ensure it's admin-only
DROP POLICY IF EXISTS "Authenticated users can view sales_leads" ON public.sales_leads;

-- 8. cash_flow_forecasts: Already fixed earlier, but verify super_admin only
DROP POLICY IF EXISTS "Authenticated users can view cash_flow_forecasts" ON public.cash_flow_forecasts;

-- 9. players: Require admin role in addition to publisher access
DROP POLICY IF EXISTS "Users can view players based on publisher access" ON public.players;

-- Keep the stricter policy that requires role + publisher access

-- 10. publishers: Already correctly restricted

-- 11. wallet_freeze_requests: Already correctly restricted to admins