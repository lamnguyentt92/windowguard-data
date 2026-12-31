-- Create table for tracking publisher onboarding milestones
CREATE TABLE public.publisher_onboarding_progress (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  
  -- Milestone statuses
  account_created BOOLEAN NOT NULL DEFAULT true,
  account_created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  
  api_key_generated BOOLEAN NOT NULL DEFAULT false,
  api_key_generated_at TIMESTAMP WITH TIME ZONE,
  
  sdk_installed BOOLEAN NOT NULL DEFAULT false,
  sdk_installed_at TIMESTAMP WITH TIME ZONE,
  sdk_version TEXT,
  
  first_game_created BOOLEAN NOT NULL DEFAULT false,
  first_game_created_at TIMESTAMP WITH TIME ZONE,
  first_game_id TEXT,
  
  webhook_configured BOOLEAN NOT NULL DEFAULT false,
  webhook_configured_at TIMESTAMP WITH TIME ZONE,
  
  sandbox_tested BOOLEAN NOT NULL DEFAULT false,
  sandbox_tested_at TIMESTAMP WITH TIME ZONE,
  sandbox_test_count INTEGER DEFAULT 0,
  
  first_wager BOOLEAN NOT NULL DEFAULT false,
  first_wager_at TIMESTAMP WITH TIME ZONE,
  first_wager_match_id TEXT,
  
  kyc_verified BOOLEAN NOT NULL DEFAULT false,
  kyc_verified_at TIMESTAMP WITH TIME ZONE,
  
  first_payout BOOLEAN NOT NULL DEFAULT false,
  first_payout_at TIMESTAMP WITH TIME ZONE,
  first_payout_amount_cents INTEGER,
  
  go_live BOOLEAN NOT NULL DEFAULT false,
  go_live_at TIMESTAMP WITH TIME ZONE,
  
  -- Progress tracking
  completion_percentage INTEGER DEFAULT 10,
  current_step TEXT DEFAULT 'api_key_generated',
  
  -- Metadata
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  
  UNIQUE(publisher_id)
);

-- Enable RLS
ALTER TABLE public.publisher_onboarding_progress ENABLE ROW LEVEL SECURITY;

-- RLS policies
CREATE POLICY "Super admins can manage onboarding progress"
ON public.publisher_onboarding_progress
FOR ALL
USING (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Users can view onboarding progress based on publisher access"
ON public.publisher_onboarding_progress
FOR SELECT
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR 
  has_publisher_access(auth.uid(), publisher_id)
);

CREATE POLICY "Admins can update onboarding progress for their publishers"
ON public.publisher_onboarding_progress
FOR UPDATE
USING (
  has_role(auth.uid(), 'admin'::app_role) AND 
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);

-- Create function to update completion percentage
CREATE OR REPLACE FUNCTION public.calculate_onboarding_completion()
RETURNS TRIGGER AS $$
DECLARE
  total_milestones INTEGER := 10;
  completed_count INTEGER := 0;
  next_step TEXT := 'account_created';
BEGIN
  -- Count completed milestones
  IF NEW.account_created THEN completed_count := completed_count + 1; END IF;
  IF NEW.api_key_generated THEN completed_count := completed_count + 1; END IF;
  IF NEW.sdk_installed THEN completed_count := completed_count + 1; END IF;
  IF NEW.first_game_created THEN completed_count := completed_count + 1; END IF;
  IF NEW.webhook_configured THEN completed_count := completed_count + 1; END IF;
  IF NEW.sandbox_tested THEN completed_count := completed_count + 1; END IF;
  IF NEW.first_wager THEN completed_count := completed_count + 1; END IF;
  IF NEW.kyc_verified THEN completed_count := completed_count + 1; END IF;
  IF NEW.first_payout THEN completed_count := completed_count + 1; END IF;
  IF NEW.go_live THEN completed_count := completed_count + 1; END IF;
  
  -- Calculate percentage
  NEW.completion_percentage := (completed_count * 100) / total_milestones;
  
  -- Determine current step
  IF NOT NEW.api_key_generated THEN next_step := 'api_key_generated';
  ELSIF NOT NEW.sdk_installed THEN next_step := 'sdk_installed';
  ELSIF NOT NEW.first_game_created THEN next_step := 'first_game_created';
  ELSIF NOT NEW.webhook_configured THEN next_step := 'webhook_configured';
  ELSIF NOT NEW.sandbox_tested THEN next_step := 'sandbox_tested';
  ELSIF NOT NEW.first_wager THEN next_step := 'first_wager';
  ELSIF NOT NEW.kyc_verified THEN next_step := 'kyc_verified';
  ELSIF NOT NEW.first_payout THEN next_step := 'first_payout';
  ELSIF NOT NEW.go_live THEN next_step := 'go_live';
  ELSE next_step := 'completed';
  END IF;
  
  NEW.current_step := next_step;
  NEW.updated_at := now();
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- Create trigger
CREATE TRIGGER calculate_onboarding_completion_trigger
BEFORE INSERT OR UPDATE ON public.publisher_onboarding_progress
FOR EACH ROW
EXECUTE FUNCTION public.calculate_onboarding_completion();

-- Create index for faster lookups
CREATE INDEX idx_publisher_onboarding_publisher_id ON public.publisher_onboarding_progress(publisher_id);
CREATE INDEX idx_publisher_onboarding_completion ON public.publisher_onboarding_progress(completion_percentage);