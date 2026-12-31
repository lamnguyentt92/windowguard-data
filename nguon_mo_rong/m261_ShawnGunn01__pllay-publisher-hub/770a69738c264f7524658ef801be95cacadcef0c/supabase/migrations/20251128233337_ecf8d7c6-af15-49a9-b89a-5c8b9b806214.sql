-- Create kyc_users cache table
CREATE TABLE public.kyc_users (
  user_id TEXT PRIMARY KEY,
  status TEXT NOT NULL,
  tier TEXT NOT NULL,
  risk_tier TEXT,
  jurisdiction_allowed BOOLEAN DEFAULT true,
  risk_score NUMERIC(3,2),
  identity_score NUMERIC(3,2),
  location_country TEXT,
  location_state TEXT,
  last_updated_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  cached_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create kyc_admin_actions audit trail
CREATE TABLE public.kyc_admin_actions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id TEXT NOT NULL,
  action TEXT NOT NULL,
  payload JSONB,
  actor_id UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.kyc_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kyc_admin_actions ENABLE ROW LEVEL SECURITY;

-- RLS Policies for kyc_users
CREATE POLICY "Admins and moderators can view kyc_users"
  ON public.kyc_users
  FOR SELECT
  TO authenticated
  USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Admins and moderators can insert kyc_users"
  ON public.kyc_users
  FOR INSERT
  TO authenticated
  WITH CHECK (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Admins and moderators can update kyc_users"
  ON public.kyc_users
  FOR UPDATE
  TO authenticated
  USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

-- RLS Policies for kyc_admin_actions
CREATE POLICY "Admins and moderators can view admin actions"
  ON public.kyc_admin_actions
  FOR SELECT
  TO authenticated
  USING (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role));

CREATE POLICY "Authenticated users can insert their own actions"
  ON public.kyc_admin_actions
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = actor_id);

-- Create index for faster lookups
CREATE INDEX idx_kyc_users_status ON public.kyc_users(status);
CREATE INDEX idx_kyc_users_tier ON public.kyc_users(tier);
CREATE INDEX idx_kyc_admin_actions_user_id ON public.kyc_admin_actions(user_id);
CREATE INDEX idx_kyc_admin_actions_created_at ON public.kyc_admin_actions(created_at DESC);