-- Add welcome modal tracking to orientation state
ALTER TABLE public.user_orientation_state 
ADD COLUMN IF NOT EXISTS welcome_seen_at TIMESTAMP WITH TIME ZONE,
ADD COLUMN IF NOT EXISTS welcome_dismissed_at TIMESTAMP WITH TIME ZONE;