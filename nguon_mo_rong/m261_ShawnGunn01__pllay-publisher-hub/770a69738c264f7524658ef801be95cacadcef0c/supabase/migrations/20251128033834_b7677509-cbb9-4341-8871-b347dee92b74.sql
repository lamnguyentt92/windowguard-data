-- Create app_role enum for user roles
CREATE TYPE public.app_role AS ENUM ('admin', 'moderator', 'user');

-- Create user_roles table
CREATE TABLE public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  role public.app_role NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  UNIQUE(user_id, role)
);

-- Enable RLS on user_roles
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

-- Security definer function to check roles
CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role public.app_role)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles
    WHERE user_id = _user_id AND role = _role
  )
$$;

-- RLS policies for user_roles
CREATE POLICY "Admins can view all roles"
  ON public.user_roles FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

CREATE POLICY "Users can view own roles"
  ON public.user_roles FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- KYC status enum
CREATE TYPE public.kyc_status AS ENUM ('pending', 'under_review', 'approved', 'rejected', 'requires_info');

-- KYC requests table
CREATE TABLE public.kyc_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  player_id TEXT NOT NULL,
  document_url TEXT,
  document_type TEXT,
  status public.kyc_status DEFAULT 'pending',
  review_notes TEXT,
  reviewer_id UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.kyc_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view all KYC requests"
  ON public.kyc_requests FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

CREATE POLICY "Users can view own KYC requests"
  ON public.kyc_requests FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own KYC requests"
  ON public.kyc_requests FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins and moderators can update KYC requests"
  ON public.kyc_requests FOR UPDATE
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- KYC audit log
CREATE TABLE public.kyc_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kyc_request_id UUID REFERENCES public.kyc_requests(id) ON DELETE CASCADE NOT NULL,
  action TEXT NOT NULL,
  performed_by UUID REFERENCES auth.users(id) NOT NULL,
  old_status public.kyc_status,
  new_status public.kyc_status,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.kyc_audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view audit log"
  ON public.kyc_audit_log FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Match status enum
CREATE TYPE public.match_status AS ENUM ('pending', 'in_progress', 'completed', 'disputed', 'manually_resolved', 'cancelled');

-- Matches/Wagers table
CREATE TABLE public.matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id TEXT UNIQUE NOT NULL,
  game_id TEXT NOT NULL,
  match_type TEXT NOT NULL,
  status public.match_status DEFAULT 'pending',
  entry_tokens INTEGER NOT NULL,
  pot_tokens INTEGER NOT NULL,
  winner_player_id TEXT,
  loser_player_id TEXT,
  auto_resolution_failed BOOLEAN DEFAULT FALSE,
  manual_resolution_reason TEXT,
  resolved_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  settled_at TIMESTAMP WITH TIME ZONE
);

ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view matches"
  ON public.matches FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Admins and moderators can update matches"
  ON public.matches FOR UPDATE
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Match resolution audit log
CREATE TABLE public.match_resolution_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID REFERENCES public.matches(id) ON DELETE CASCADE NOT NULL,
  action TEXT NOT NULL,
  performed_by UUID REFERENCES auth.users(id) NOT NULL,
  old_winner TEXT,
  new_winner TEXT,
  old_status public.match_status,
  new_status public.match_status,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

ALTER TABLE public.match_resolution_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins and moderators can view match resolution log"
  ON public.match_resolution_log FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin') OR public.has_role(auth.uid(), 'moderator'));

-- Trigger function for updating timestamps
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for KYC requests
CREATE TRIGGER update_kyc_requests_updated_at
  BEFORE UPDATE ON public.kyc_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Trigger function to log KYC status changes
CREATE OR REPLACE FUNCTION public.log_kyc_status_change()
RETURNS TRIGGER AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.kyc_audit_log (
      kyc_request_id,
      action,
      performed_by,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      'status_change',
      NEW.reviewer_id,
      OLD.status,
      NEW.status,
      NEW.review_notes
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER kyc_status_change_trigger
  AFTER UPDATE ON public.kyc_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.log_kyc_status_change();

-- Trigger function to log match resolution
CREATE OR REPLACE FUNCTION public.log_match_resolution()
RETURNS TRIGGER AS $$
BEGIN
  IF OLD.winner_player_id IS DISTINCT FROM NEW.winner_player_id 
     OR OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.match_resolution_log (
      match_id,
      action,
      performed_by,
      old_winner,
      new_winner,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      'manual_resolution',
      NEW.resolved_by,
      OLD.winner_player_id,
      NEW.winner_player_id,
      OLD.status,
      NEW.status,
      NEW.manual_resolution_reason
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER match_resolution_trigger
  AFTER UPDATE ON public.matches
  FOR EACH ROW
  EXECUTE FUNCTION public.log_match_resolution();