-- Fix remaining security issues

-- 1. notifications: Drop overly permissive policy and fix others
DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can view their notifications" ON public.notifications;
DROP POLICY IF EXISTS "Admins can view broadcast notifications" ON public.notifications;

-- Users can only view their own notifications (where they are the recipient)
CREATE POLICY "Users can view their own notifications" 
ON public.notifications FOR SELECT 
TO authenticated 
USING (recipient_id = auth.uid());

-- Admins can view all notifications including broadcasts
CREATE POLICY "Admins can view all notifications" 
ON public.notifications FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role)
);

-- 2. jurisdiction_rules: Remove public access, restrict to authenticated users
DROP POLICY IF EXISTS "Anyone can view jurisdiction rules" ON public.jurisdiction_rules;
DROP POLICY IF EXISTS "Admins can view jurisdiction rules" ON public.jurisdiction_rules;

-- Only authenticated admins/moderators can view jurisdiction rules
-- Regular users don't need to see the internal compliance reasoning
CREATE POLICY "Authenticated staff can view jurisdiction rules" 
ON public.jurisdiction_rules FOR SELECT 
TO authenticated 
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_role(auth.uid(), 'admin'::app_role) OR
  has_role(auth.uid(), 'moderator'::app_role)
);