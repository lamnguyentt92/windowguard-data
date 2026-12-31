-- =====================================================
-- SECURITY FIX: Add RLS policies to protect sensitive data
-- =====================================================

-- 1. PUBLISHERS TABLE - Protect contact information
-- Enable RLS if not already enabled
ALTER TABLE public.publishers ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if any to avoid conflicts
DROP POLICY IF EXISTS "Super admins can view all publishers" ON public.publishers;
DROP POLICY IF EXISTS "Users can view assigned publishers" ON public.publishers;
DROP POLICY IF EXISTS "Super admins can manage publishers" ON public.publishers;

-- Super admins can view all publishers
CREATE POLICY "Super admins can view all publishers" 
ON public.publishers 
FOR SELECT 
USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Users can view publishers they are assigned to
CREATE POLICY "Users can view assigned publishers" 
ON public.publishers 
FOR SELECT 
USING (has_publisher_access(auth.uid(), id));

-- Only super admins can insert/update/delete publishers
CREATE POLICY "Super admins can manage publishers" 
ON public.publishers 
FOR ALL 
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

-- 2. CONTRACTS TABLE - Protect financial terms
ALTER TABLE public.contracts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Super admins can view all contracts" ON public.contracts;
DROP POLICY IF EXISTS "Admins can view contracts for assigned publishers" ON public.contracts;
DROP POLICY IF EXISTS "Super admins can manage contracts" ON public.contracts;

-- Only super admins can view all contracts (financial data)
CREATE POLICY "Super admins can view all contracts" 
ON public.contracts 
FOR SELECT 
USING (has_role(auth.uid(), 'super_admin'::app_role));

-- Admins can view contracts for their assigned publishers
CREATE POLICY "Admins can view contracts for assigned publishers" 
ON public.contracts 
FOR SELECT 
USING (
  has_role(auth.uid(), 'admin'::app_role) AND 
  has_publisher_access(auth.uid(), publisher_id)
);

-- Only super admins can manage contracts
CREATE POLICY "Super admins can manage contracts" 
ON public.contracts 
FOR ALL 
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

-- 3. PLAYERS TABLE - Tighten email access
-- First drop overly permissive policies
DROP POLICY IF EXISTS "Users can view players for assigned publishers" ON public.players;

-- Recreate with stricter access - only admin+ can see contact info
CREATE POLICY "Users can view players for assigned publishers" 
ON public.players 
FOR SELECT 
USING (
  has_publisher_access(auth.uid(), publisher_id) AND (
    -- Admins, moderators, super_admins can see full player data
    has_role(auth.uid(), 'admin'::app_role) OR
    has_role(auth.uid(), 'moderator'::app_role) OR
    has_role(auth.uid(), 'super_admin'::app_role)
  )
);

-- 4. NOTIFICATIONS TABLE - Restrict broadcast notifications
DROP POLICY IF EXISTS "Users can view their notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can view broadcast notifications" ON public.notifications;

-- Users can view their own notifications
CREATE POLICY "Users can view their notifications" 
ON public.notifications 
FOR SELECT 
USING (recipient_id = auth.uid());

-- Only admins can view broadcast notifications (where recipient_id IS NULL)
CREATE POLICY "Admins can view broadcast notifications" 
ON public.notifications 
FOR SELECT 
USING (
  recipient_id IS NULL AND (
    has_role(auth.uid(), 'admin'::app_role) OR
    has_role(auth.uid(), 'super_admin'::app_role)
  )
);