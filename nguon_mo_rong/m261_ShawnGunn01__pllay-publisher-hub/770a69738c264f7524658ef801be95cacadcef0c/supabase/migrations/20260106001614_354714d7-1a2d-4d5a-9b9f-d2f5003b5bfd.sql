-- =============================================
-- CLEANUP: Remove conflicting permissive policies
-- These old policies with qual:true override our security restrictions
-- =============================================

-- Contracts: Remove permissive insert/update policies
DROP POLICY IF EXISTS "Authenticated users can insert contracts" ON public.contracts;
DROP POLICY IF EXISTS "Authenticated users can update contracts" ON public.contracts;
DROP POLICY IF EXISTS "Super admins can view all contracts" ON public.contracts;

-- Sales Leads: Remove permissive policies
DROP POLICY IF EXISTS "Authenticated users can delete sales leads" ON public.sales_leads;
DROP POLICY IF EXISTS "Authenticated users can insert sales leads" ON public.sales_leads;
DROP POLICY IF EXISTS "Authenticated users can update sales leads" ON public.sales_leads;
DROP POLICY IF EXISTS "Authenticated users can view sales leads" ON public.sales_leads;

-- Support Tickets: Remove permissive policy
DROP POLICY IF EXISTS "Authenticated users can manage tickets" ON public.support_tickets;

-- Anticheat Telemetry: Tighten to super_admin only (remove admin)
DROP POLICY IF EXISTS "Admin access to anticheat telemetry" ON public.anticheat_telemetry;

CREATE POLICY "Super admins only anticheat telemetry"
ON public.anticheat_telemetry FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- Publisher API Keys: Ensure only super_admin access
DROP POLICY IF EXISTS "Admins can view API keys for assigned publishers" ON public.publisher_api_keys;

-- Publisher Webhooks: Ensure super_admin only
DROP POLICY IF EXISTS "Users with publisher access can view webhooks" ON public.publisher_webhooks;
DROP POLICY IF EXISTS "Super admins can view all webhooks" ON public.publisher_webhooks;
DROP POLICY IF EXISTS "Super admins can manage webhooks" ON public.publisher_webhooks;

CREATE POLICY "Super admins can access webhooks"
ON public.publisher_webhooks FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- Game Servers: Restrict to super_admin only
DROP POLICY IF EXISTS "Admins can view game servers" ON public.game_servers;
DROP POLICY IF EXISTS "Users with publisher access can view game servers" ON public.game_servers;

CREATE POLICY "Super admins can access game servers"
ON public.game_servers FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- Collusion Investigation Cases: Restrict to admin/super_admin
DROP POLICY IF EXISTS "Authenticated users can view cases" ON public.collusion_investigation_cases;
DROP POLICY IF EXISTS "Users can view cases" ON public.collusion_investigation_cases;

CREATE POLICY "Fraud team can access investigation cases"
ON public.collusion_investigation_cases FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- AI Proposed Actions: Restrict to admin/super_admin
DROP POLICY IF EXISTS "Authenticated users can view proposed actions" ON public.ai_proposed_actions;
DROP POLICY IF EXISTS "Users can view proposed actions" ON public.ai_proposed_actions;

CREATE POLICY "Risk team can access AI proposed actions"
ON public.ai_proposed_actions FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- KYC Requests: Tighten to admin only
DROP POLICY IF EXISTS "Authenticated users can view KYC requests" ON public.kyc_requests;
DROP POLICY IF EXISTS "Users can view KYC requests" ON public.kyc_requests;

CREATE POLICY "Admins can access KYC requests"
ON public.kyc_requests FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- Withdrawal Requests: Ensure admin-only access
DROP POLICY IF EXISTS "Authenticated users can view withdrawals" ON public.withdrawal_requests;
DROP POLICY IF EXISTS "Users can view withdrawal requests" ON public.withdrawal_requests;

CREATE POLICY "Admins can access withdrawal requests"
ON public.withdrawal_requests FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);