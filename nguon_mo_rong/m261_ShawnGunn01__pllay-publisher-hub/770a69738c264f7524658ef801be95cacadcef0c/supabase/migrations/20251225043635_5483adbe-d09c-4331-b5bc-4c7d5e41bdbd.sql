-- Create orientation_type enum for different orientation categories
CREATE TYPE public.orientation_type AS ENUM ('command', 'financial', 'compliance', 'agents', 'growth');

-- Create table to persist user orientation state
CREATE TABLE public.user_orientation_state (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    orientation_type orientation_type NOT NULL DEFAULT 'command',
    completed_at TIMESTAMP WITH TIME ZONE,
    skipped_at TIMESTAMP WITH TIME ZONE,
    current_step INTEGER NOT NULL DEFAULT 0,
    total_steps INTEGER NOT NULL DEFAULT 0,
    last_viewed_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
    UNIQUE(user_id, orientation_type)
);

-- Enable RLS
ALTER TABLE public.user_orientation_state ENABLE ROW LEVEL SECURITY;

-- Users can view their own orientation state
CREATE POLICY "Users can view own orientation state"
ON public.user_orientation_state
FOR SELECT
USING (auth.uid() = user_id);

-- Users can insert their own orientation state
CREATE POLICY "Users can insert own orientation state"
ON public.user_orientation_state
FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- Users can update their own orientation state
CREATE POLICY "Users can update own orientation state"
ON public.user_orientation_state
FOR UPDATE
USING (auth.uid() = user_id);

-- Create updated_at trigger
CREATE TRIGGER update_user_orientation_state_updated_at
BEFORE UPDATE ON public.user_orientation_state
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();