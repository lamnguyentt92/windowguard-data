-- Fix medium-risk RLS policies - restrict to admin roles since no ownership columns exist

-- 1. Fix sales_email_drafts - restrict to admins/moderators
DROP POLICY IF EXISTS "Users can update own email drafts" ON public.sales_email_drafts;
DROP POLICY IF EXISTS "Users can delete own email drafts" ON public.sales_email_drafts;
DROP POLICY IF EXISTS "Authenticated users can update email drafts" ON public.sales_email_drafts;
DROP POLICY IF EXISTS "Authenticated users can delete email drafts" ON public.sales_email_drafts;

CREATE POLICY "Admins can update email drafts" ON public.sales_email_drafts
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

CREATE POLICY "Admins can delete email drafts" ON public.sales_email_drafts
FOR DELETE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

-- 2. Fix sales_proposals - restrict to admins/moderators
DROP POLICY IF EXISTS "Users can update own proposals" ON public.sales_proposals;
DROP POLICY IF EXISTS "Users can delete own proposals" ON public.sales_proposals;
DROP POLICY IF EXISTS "Authenticated users can update proposals" ON public.sales_proposals;
DROP POLICY IF EXISTS "Authenticated users can delete proposals" ON public.sales_proposals;

CREATE POLICY "Admins can update proposals" ON public.sales_proposals
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

CREATE POLICY "Admins can delete proposals" ON public.sales_proposals
FOR DELETE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

-- 3. Fix incident_actions - restrict to admins/moderators
DROP POLICY IF EXISTS "Admins can update incident actions" ON public.incident_actions;
DROP POLICY IF EXISTS "Authenticated users can update actions" ON public.incident_actions;

CREATE POLICY "Admins can update incident actions" ON public.incident_actions
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

-- 4. Fix incidents table - restrict to admins/moderators
DROP POLICY IF EXISTS "Admins can update incidents" ON public.incidents;
DROP POLICY IF EXISTS "Authenticated users can update incidents" ON public.incidents;

CREATE POLICY "Admins can update incidents" ON public.incidents
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role) OR
  public.has_role(auth.uid(), 'moderator'::app_role)
);

-- 5. Fix contract_violations - restrict to admins only (sensitive)
DROP POLICY IF EXISTS "Admins can update contract violations" ON public.contract_violations;
DROP POLICY IF EXISTS "Authenticated users can update violations" ON public.contract_violations;

CREATE POLICY "Admins can update contract violations" ON public.contract_violations
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role)
);

-- 6. Fix contract_enforcement_actions - restrict to admins only
DROP POLICY IF EXISTS "Admins can update enforcement actions" ON public.contract_enforcement_actions;
DROP POLICY IF EXISTS "Authenticated users can update enforcement actions" ON public.contract_enforcement_actions;

CREATE POLICY "Admins can update enforcement actions" ON public.contract_enforcement_actions
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role)
);

-- 7. Fix contract_renewals - restrict to admins only
DROP POLICY IF EXISTS "Admins can update contract renewals" ON public.contract_renewals;
DROP POLICY IF EXISTS "Authenticated users can update renewals" ON public.contract_renewals;

CREATE POLICY "Admins can update contract renewals" ON public.contract_renewals
FOR UPDATE USING (
  public.has_role(auth.uid(), 'admin'::app_role) OR 
  public.has_role(auth.uid(), 'super_admin'::app_role)
);