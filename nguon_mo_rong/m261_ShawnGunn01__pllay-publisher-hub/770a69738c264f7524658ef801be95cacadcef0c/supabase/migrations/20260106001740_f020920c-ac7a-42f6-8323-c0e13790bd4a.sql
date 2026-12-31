-- =============================================
-- FINAL SECURITY HARDENING: Remaining sensitive tables
-- =============================================

-- Anticheat Integrations - Restrict to super_admin only (contains webhook_secret)
DROP POLICY IF EXISTS "Admins can manage anticheat integrations" ON public.anticheat_integrations;
DROP POLICY IF EXISTS "Users with publisher access can view integrations" ON public.anticheat_integrations;
DROP POLICY IF EXISTS "Admins can view anticheat integrations" ON public.anticheat_integrations;

CREATE POLICY "Super admins can access anticheat integrations"
ON public.anticheat_integrations FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- API Request Log - Restrict to admin roles only
DROP POLICY IF EXISTS "Users with publisher access can view logs" ON public.api_request_log;
DROP POLICY IF EXISTS "Authenticated users can view logs" ON public.api_request_log;

CREATE POLICY "Admins can view API request logs"
ON public.api_request_log FOR SELECT
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- Publisher Portal Access Log - Restrict to super_admin only
DROP POLICY IF EXISTS "Users can view portal access" ON public.publisher_portal_access_log;
DROP POLICY IF EXISTS "Authenticated users can view portal access" ON public.publisher_portal_access_log;

CREATE POLICY "Super admins can view portal access logs"
ON public.publisher_portal_access_log FOR SELECT
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'));

-- Wallet Freeze Requests: Remove player_email exposure via stricter policy (already added, ensure no duplicates)
DROP POLICY IF EXISTS "Admins can view wallet freeze requests" ON public.wallet_freeze_requests;
DROP POLICY IF EXISTS "Admins can manage wallet freeze requests" ON public.wallet_freeze_requests;

CREATE POLICY "Super admins can manage freeze requests"
ON public.wallet_freeze_requests FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));