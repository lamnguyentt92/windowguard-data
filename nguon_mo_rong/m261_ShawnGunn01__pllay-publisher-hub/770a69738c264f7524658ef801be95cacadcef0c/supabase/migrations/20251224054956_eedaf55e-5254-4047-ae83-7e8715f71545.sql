-- Create wallet freeze requests table for approval workflow
CREATE TABLE public.wallet_freeze_requests (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  player_id TEXT NOT NULL,
  player_email TEXT,
  action_type TEXT NOT NULL DEFAULT 'freeze', -- 'freeze', 'unfreeze', 'pause_payouts'
  status TEXT NOT NULL DEFAULT 'pending', -- 'pending', 'approved', 'rejected', 'executed', 'expired'
  priority TEXT NOT NULL DEFAULT 'high', -- 'critical', 'high', 'medium'
  risk_score INTEGER,
  risk_tier TEXT,
  reason TEXT NOT NULL,
  evidence JSONB DEFAULT '[]'::jsonb,
  fraud_indicators JSONB DEFAULT '[]'::jsonb,
  requested_by TEXT NOT NULL DEFAULT 'system',
  requested_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  reviewed_by UUID REFERENCES auth.users(id),
  reviewed_at TIMESTAMP WITH TIME ZONE,
  review_notes TEXT,
  executed_at TIMESTAMP WITH TIME ZONE,
  expires_at TIMESTAMP WITH TIME ZONE DEFAULT (now() + interval '24 hours'),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable Row Level Security
ALTER TABLE public.wallet_freeze_requests ENABLE ROW LEVEL SECURITY;

-- Create policies for admin access
CREATE POLICY "Admins can view all wallet freeze requests" 
ON public.wallet_freeze_requests 
FOR SELECT 
USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Admins can insert wallet freeze requests" 
ON public.wallet_freeze_requests 
FOR INSERT 
WITH CHECK (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Admins can update wallet freeze requests" 
ON public.wallet_freeze_requests 
FOR UPDATE 
USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'super_admin'));

-- Create audit log for wallet freeze actions
CREATE TABLE public.wallet_freeze_audit_log (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  request_id UUID REFERENCES public.wallet_freeze_requests(id) ON DELETE CASCADE,
  action TEXT NOT NULL, -- 'created', 'approved', 'rejected', 'executed', 'expired'
  performed_by UUID REFERENCES auth.users(id),
  performed_by_system BOOLEAN DEFAULT false,
  old_status TEXT,
  new_status TEXT,
  notes TEXT,
  metadata JSONB,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on audit log
ALTER TABLE public.wallet_freeze_audit_log ENABLE ROW LEVEL SECURITY;

-- Create policies for audit log
CREATE POLICY "Admins can view wallet freeze audit log" 
ON public.wallet_freeze_audit_log 
FOR SELECT 
USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'super_admin'));

CREATE POLICY "Admins can insert wallet freeze audit log" 
ON public.wallet_freeze_audit_log 
FOR INSERT 
WITH CHECK (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'super_admin'));

-- Create trigger for logging status changes
CREATE OR REPLACE FUNCTION public.log_wallet_freeze_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.wallet_freeze_audit_log (
      request_id,
      action,
      performed_by,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      CASE 
        WHEN NEW.status = 'approved' THEN 'approved'
        WHEN NEW.status = 'rejected' THEN 'rejected'
        WHEN NEW.status = 'executed' THEN 'executed'
        WHEN NEW.status = 'expired' THEN 'expired'
        ELSE 'status_change'
      END,
      NEW.reviewed_by,
      OLD.status,
      NEW.status,
      NEW.review_notes
    );
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER wallet_freeze_status_change_trigger
AFTER UPDATE ON public.wallet_freeze_requests
FOR EACH ROW
EXECUTE FUNCTION public.log_wallet_freeze_status_change();

-- Create trigger for updated_at
CREATE TRIGGER update_wallet_freeze_requests_updated_at
BEFORE UPDATE ON public.wallet_freeze_requests
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Create index for faster queries
CREATE INDEX idx_wallet_freeze_requests_status ON public.wallet_freeze_requests(status);
CREATE INDEX idx_wallet_freeze_requests_player ON public.wallet_freeze_requests(player_id);
CREATE INDEX idx_wallet_freeze_requests_priority ON public.wallet_freeze_requests(priority);