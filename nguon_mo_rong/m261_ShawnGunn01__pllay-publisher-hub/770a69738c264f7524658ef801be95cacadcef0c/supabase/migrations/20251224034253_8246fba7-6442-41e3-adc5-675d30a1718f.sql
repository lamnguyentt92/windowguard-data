-- Add column to toggle between direct execution and proposal mode
ALTER TABLE public.automated_risk_settings 
ADD COLUMN use_proposal_mode BOOLEAN NOT NULL DEFAULT true;

-- Add comment explaining the column
COMMENT ON COLUMN public.automated_risk_settings.use_proposal_mode IS 'When true, AI proposes actions for admin approval. When false, actions execute directly.';