-- Add INSERT policy to kyc_audit_log for admins and moderators
CREATE POLICY "Admins and moderators can insert audit log entries"
ON public.kyc_audit_log
FOR INSERT
WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));