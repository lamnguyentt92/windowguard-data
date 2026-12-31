-- Implement strict role-based access control
-- Remove moderator access from financial/sensitive tables
-- Restrict contracts to super_admin only

-- 1. player_wallets: Remove moderator access (admin + super_admin only)
DROP POLICY IF EXISTS "Admins and moderators can view all wallets" ON public.player_wallets;
DROP POLICY IF EXISTS "Admins and moderators can update wallets" ON public.player_wallets;

CREATE POLICY "Admins can view all wallets" 
ON public.player_wallets FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Admins can update wallets" 
ON public.player_wallets FOR UPDATE 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 2. withdrawal_requests: Remove moderator access 
DROP POLICY IF EXISTS "Admins and moderators can view all withdrawal requests" ON public.withdrawal_requests;
DROP POLICY IF EXISTS "Admins and moderators can update withdrawal requests" ON public.withdrawal_requests;

CREATE POLICY "Admins can view all withdrawal requests" 
ON public.withdrawal_requests FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Admins can update withdrawal requests" 
ON public.withdrawal_requests FOR UPDATE 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 3. transactions: Remove moderator access
DROP POLICY IF EXISTS "Admins and moderators can view all transactions" ON public.transactions;
DROP POLICY IF EXISTS "Admins and moderators can insert transactions" ON public.transactions;

CREATE POLICY "Admins can view all transactions" 
ON public.transactions FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Admins can insert transactions" 
ON public.transactions FOR INSERT 
TO authenticated 
WITH CHECK (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 4. kyc_requests: Remove moderator access (compliance personnel only)
DROP POLICY IF EXISTS "Admins and moderators can view all KYC requests" ON public.kyc_requests;
DROP POLICY IF EXISTS "Admins and moderators can update KYC requests" ON public.kyc_requests;

CREATE POLICY "Admins can view all KYC requests" 
ON public.kyc_requests FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role) OR
  auth.uid() = user_id
);

CREATE POLICY "Admins can update KYC requests" 
ON public.kyc_requests FOR UPDATE 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 5. kyc_users: Restrict to admins only
DROP POLICY IF EXISTS "Admins and moderators can view kyc_users" ON public.kyc_users;

CREATE POLICY "Admins can view kyc_users" 
ON public.kyc_users FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 6. contracts: Restrict to super_admin only
DROP POLICY IF EXISTS "Admins can view contracts for assigned publishers" ON public.contracts;
DROP POLICY IF EXISTS "Admins can insert contracts" ON public.contracts;
DROP POLICY IF EXISTS "Admins can update contracts" ON public.contracts;

-- 7. matches: Remove moderator access for financial data
DROP POLICY IF EXISTS "Admins and moderators can update matches in their publishers" ON public.matches;

CREATE POLICY "Admins can update matches in their publishers" 
ON public.matches FOR UPDATE 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
);