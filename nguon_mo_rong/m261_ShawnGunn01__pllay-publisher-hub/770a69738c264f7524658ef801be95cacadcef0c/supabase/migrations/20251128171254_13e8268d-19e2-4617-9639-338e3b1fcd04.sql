-- Create user_publisher_assignments table to link users to specific publishers
CREATE TABLE public.user_publisher_assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  publisher_id UUID NOT NULL REFERENCES public.publishers(id) ON DELETE CASCADE,
  assigned_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  assigned_by UUID REFERENCES auth.users(id),
  UNIQUE(user_id, publisher_id)
);

-- Enable RLS on user_publisher_assignments
ALTER TABLE public.user_publisher_assignments ENABLE ROW LEVEL SECURITY;

-- Create index for faster lookups
CREATE INDEX idx_user_publisher_assignments_user_id ON public.user_publisher_assignments(user_id);
CREATE INDEX idx_user_publisher_assignments_publisher_id ON public.user_publisher_assignments(publisher_id);

-- Security definer function to check if user has access to a publisher
CREATE OR REPLACE FUNCTION public.has_publisher_access(_user_id UUID, _publisher_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  -- Super admins have access to everything
  SELECT 
    has_role(_user_id, 'super_admin'::app_role) OR
    -- OR user is assigned to this publisher
    EXISTS (
      SELECT 1
      FROM public.user_publisher_assignments
      WHERE user_id = _user_id 
        AND publisher_id = _publisher_id
    ) OR
    -- OR publisher_id is NULL (legacy/unassigned data)
    _publisher_id IS NULL
$$;

-- RLS policies for user_publisher_assignments
CREATE POLICY "Super admins can manage all publisher assignments"
ON public.user_publisher_assignments
FOR ALL
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

CREATE POLICY "Users can view their own publisher assignments"
ON public.user_publisher_assignments
FOR SELECT
USING (auth.uid() = user_id);

-- Update RLS policies for games to respect publisher assignments
DROP POLICY IF EXISTS "Users can view games" ON public.games;
CREATE POLICY "Users can view games based on publisher access"
ON public.games
FOR SELECT
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR
  has_publisher_access(auth.uid(), publisher_id)
);

-- Update RLS policies for players to respect publisher assignments
DROP POLICY IF EXISTS "Users can view players" ON public.players;
DROP POLICY IF EXISTS "Authenticated users can view players" ON public.players;
CREATE POLICY "Users can view players based on publisher access"
ON public.players
FOR SELECT
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR
  has_publisher_access(auth.uid(), publisher_id)
);

-- Update RLS policies for matches to respect publisher assignments
DROP POLICY IF EXISTS "Users can view matches" ON public.matches;
DROP POLICY IF EXISTS "Authenticated users can view matches" ON public.matches;
CREATE POLICY "Users can view matches based on publisher access"
ON public.matches
FOR SELECT
USING (
  has_role(auth.uid(), 'super_admin'::app_role) OR
  has_publisher_access(auth.uid(), publisher_id)
);

-- Update policies for admins/moderators to respect publisher assignments
DROP POLICY IF EXISTS "Admins and moderators can update players" ON public.players;
CREATE POLICY "Admins and moderators can update players in their publishers"
ON public.players
FOR UPDATE
USING (
  (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role)) AND
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);

DROP POLICY IF EXISTS "Admins and moderators can update matches" ON public.matches;
CREATE POLICY "Admins and moderators can update matches in their publishers"
ON public.matches
FOR UPDATE
USING (
  (has_role(auth.uid(), 'admin'::app_role) OR has_role(auth.uid(), 'moderator'::app_role)) AND
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);

DROP POLICY IF EXISTS "Admins can update games" ON public.games;
CREATE POLICY "Admins can update games in their publishers"
ON public.games
FOR UPDATE
USING (
  has_role(auth.uid(), 'admin'::app_role) AND
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);

DROP POLICY IF EXISTS "Admins can insert games" ON public.games;
CREATE POLICY "Admins can insert games in their publishers"
ON public.games
FOR INSERT
WITH CHECK (
  has_role(auth.uid(), 'admin'::app_role) AND
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);

DROP POLICY IF EXISTS "Admins can delete games" ON public.games;
CREATE POLICY "Admins can delete games in their publishers"
ON public.games
FOR DELETE
USING (
  has_role(auth.uid(), 'admin'::app_role) AND
  (has_role(auth.uid(), 'super_admin'::app_role) OR has_publisher_access(auth.uid(), publisher_id))
);