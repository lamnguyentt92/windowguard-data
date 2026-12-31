-- =============================================
-- SECURITY HARDENING: Restrict Sensitive Data Access
-- Complete the remaining policies that failed
-- =============================================

-- 10. Contracts - Drop existing and recreate
DROP POLICY IF EXISTS "Super admins can manage contracts" ON public.contracts;
DROP POLICY IF EXISTS "Super admins can view contracts" ON public.contracts;
DROP POLICY IF EXISTS "Authenticated users can view contracts" ON public.contracts;
DROP POLICY IF EXISTS "Users can view contracts" ON public.contracts;
DROP POLICY IF EXISTS "Admins can view contracts" ON public.contracts;

CREATE POLICY "Super admins can view contracts"
ON public.contracts FOR SELECT
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Super admins can manage contracts"
ON public.contracts FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- 11. Cash Flow Forecasts - Restrict to super_admin only
DROP POLICY IF EXISTS "Super admins can view cash flow forecasts" ON public.cash_flow_forecasts;
DROP POLICY IF EXISTS "Super admins can manage cash flow forecasts" ON public.cash_flow_forecasts;
DROP POLICY IF EXISTS "Authenticated users can view forecasts" ON public.cash_flow_forecasts;
DROP POLICY IF EXISTS "Users can view forecasts" ON public.cash_flow_forecasts;

CREATE POLICY "Super admins can view cash flow forecasts"
ON public.cash_flow_forecasts FOR SELECT
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Super admins can manage cash flow forecasts"
ON public.cash_flow_forecasts FOR ALL
TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'));

-- 12. Accounts Receivable - Restrict to super_admin and admin only
DROP POLICY IF EXISTS "Admins can view accounts receivable" ON public.accounts_receivable;
DROP POLICY IF EXISTS "Admins can manage accounts receivable" ON public.accounts_receivable;
DROP POLICY IF EXISTS "Authenticated users can view AR" ON public.accounts_receivable;
DROP POLICY IF EXISTS "Users can view accounts receivable" ON public.accounts_receivable;

CREATE POLICY "Admins can view accounts receivable"
ON public.accounts_receivable FOR SELECT
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

CREATE POLICY "Admins can manage accounts receivable"
ON public.accounts_receivable FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- 13. Accounts Payable - Restrict to super_admin and admin only
DROP POLICY IF EXISTS "Admins can view accounts payable" ON public.accounts_payable;
DROP POLICY IF EXISTS "Admins can manage accounts payable" ON public.accounts_payable;
DROP POLICY IF EXISTS "Authenticated users can view AP" ON public.accounts_payable;
DROP POLICY IF EXISTS "Users can view accounts payable" ON public.accounts_payable;

CREATE POLICY "Admins can view accounts payable"
ON public.accounts_payable FOR SELECT
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

CREATE POLICY "Admins can manage accounts payable"
ON public.accounts_payable FOR ALL
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_role(auth.uid(), 'admin')
);

-- 14. Matches - Ensure publisher-scoped access
DROP POLICY IF EXISTS "Publisher-scoped match access" ON public.matches;
DROP POLICY IF EXISTS "Users can view matches" ON public.matches;
DROP POLICY IF EXISTS "Admins can view all matches" ON public.matches;

CREATE POLICY "Publisher-scoped match access"
ON public.matches FOR SELECT
TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin') OR
  public.has_publisher_access(auth.uid(), publisher_id)
);