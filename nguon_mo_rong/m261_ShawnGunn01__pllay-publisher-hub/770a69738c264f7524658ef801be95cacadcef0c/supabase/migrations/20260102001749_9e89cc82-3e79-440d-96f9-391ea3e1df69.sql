-- =============================================
-- SECURITY FIX: Comprehensive RLS Policy Update
-- =============================================

-- First, drop existing overly permissive policies and create restrictive ones

-- =============================================
-- WALLET_FREEZE_REQUESTS - Admin/Super Admin only
-- =============================================
DROP POLICY IF EXISTS "Admin users can view all wallet freeze requests" ON wallet_freeze_requests;
DROP POLICY IF EXISTS "Admin users can manage wallet freeze requests" ON wallet_freeze_requests;

CREATE POLICY "Only admins can view wallet freeze requests"
ON wallet_freeze_requests FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can insert wallet freeze requests"
ON wallet_freeze_requests FOR INSERT TO authenticated
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can update wallet freeze requests"
ON wallet_freeze_requests FOR UPDATE TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- KYC_USERS - Super Admin only (compliance)
-- =============================================
ALTER TABLE kyc_users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admin and moderator access to KYC users" ON kyc_users;
DROP POLICY IF EXISTS "Admins can manage kyc_users" ON kyc_users;

CREATE POLICY "Only super admins can view kyc users"
ON kyc_users FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Only super admins can manage kyc users"
ON kyc_users FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));

-- =============================================
-- KYC_REQUESTS - Super Admin only
-- =============================================
ALTER TABLE kyc_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage kyc_requests" ON kyc_requests;

CREATE POLICY "Only super admins can view kyc requests"
ON kyc_requests FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Only super admins can manage kyc requests"
ON kyc_requests FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));

-- =============================================
-- WITHDRAWAL_REQUESTS - Admin/Super Admin only
-- =============================================
ALTER TABLE withdrawal_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage withdrawal_requests" ON withdrawal_requests;

CREATE POLICY "Only admins can view withdrawal requests"
ON withdrawal_requests FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage withdrawal requests"
ON withdrawal_requests FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- TRANSACTIONS - Admin/Super Admin only
-- =============================================
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage transactions" ON transactions;

CREATE POLICY "Only admins can view transactions"
ON transactions FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage transactions"
ON transactions FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- PLAYER_WALLETS - Admin/Super Admin only
-- =============================================
ALTER TABLE player_wallets ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage player_wallets" ON player_wallets;

CREATE POLICY "Only admins can view player wallets"
ON player_wallets FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage player wallets"
ON player_wallets FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- SUPPORT_TICKETS - Admin/Super Admin only
-- =============================================
ALTER TABLE support_tickets ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage support_tickets" ON support_tickets;

CREATE POLICY "Only admins can view support tickets"
ON support_tickets FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage support tickets"
ON support_tickets FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- PUBLISHER_API_KEYS - Super Admin or Publisher Access
-- =============================================
DROP POLICY IF EXISTS "Super admins can manage all API keys" ON publisher_api_keys;
DROP POLICY IF EXISTS "Users can view API keys for assigned publishers" ON publisher_api_keys;

CREATE POLICY "Super admins can manage all API keys"
ON publisher_api_keys FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Users can view API keys for assigned publishers"
ON publisher_api_keys FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_publisher_access(auth.uid(), publisher_id)
);

-- =============================================
-- MATCHES - Publisher Access Required
-- =============================================
ALTER TABLE matches ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage matches" ON matches;

CREATE POLICY "Admins can view all matches"
ON matches FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Admins can manage matches"
ON matches FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- GAMES - Publisher Access Required
-- =============================================
ALTER TABLE games ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage games" ON games;

CREATE POLICY "Admins and assigned users can view games"
ON games FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role) OR
  public.has_publisher_access(auth.uid(), publisher_id)
);

CREATE POLICY "Only admins can manage games"
ON games FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- COLLUSION_INVESTIGATION_CASES - Admin only
-- =============================================
ALTER TABLE collusion_investigation_cases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage collusion cases" ON collusion_investigation_cases;

CREATE POLICY "Only admins can view collusion cases"
ON collusion_investigation_cases FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage collusion cases"
ON collusion_investigation_cases FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- INCIDENTS - Admin only
-- =============================================
ALTER TABLE incidents ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage incidents" ON incidents;

CREATE POLICY "Only admins can view incidents"
ON incidents FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage incidents"
ON incidents FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- SALES_LEADS - Admin only
-- =============================================
ALTER TABLE sales_leads ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage sales_leads" ON sales_leads;

CREATE POLICY "Only admins can view sales leads"
ON sales_leads FOR SELECT TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

CREATE POLICY "Only admins can manage sales leads"
ON sales_leads FOR ALL TO authenticated
USING (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
)
WITH CHECK (
  public.has_role(auth.uid(), 'super_admin'::app_role) OR 
  public.has_role(auth.uid(), 'admin'::app_role)
);

-- =============================================
-- CASH_FLOW_FORECASTS - Super Admin only (finance)
-- =============================================
ALTER TABLE cash_flow_forecasts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage cash_flow_forecasts" ON cash_flow_forecasts;

CREATE POLICY "Only super admins can view cash flow forecasts"
ON cash_flow_forecasts FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Only super admins can manage cash flow forecasts"
ON cash_flow_forecasts FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));

-- =============================================
-- ACCOUNTS_RECEIVABLE - Super Admin only
-- =============================================
ALTER TABLE accounts_receivable ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage accounts_receivable" ON accounts_receivable;

CREATE POLICY "Only super admins can view accounts receivable"
ON accounts_receivable FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Only super admins can manage accounts receivable"
ON accounts_receivable FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));

-- =============================================
-- ACCOUNTS_PAYABLE - Super Admin only
-- =============================================
ALTER TABLE accounts_payable ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can manage accounts_payable" ON accounts_payable;

CREATE POLICY "Only super admins can view accounts payable"
ON accounts_payable FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Only super admins can manage accounts payable"
ON accounts_payable FOR ALL TO authenticated
USING (public.has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (public.has_role(auth.uid(), 'super_admin'::app_role));