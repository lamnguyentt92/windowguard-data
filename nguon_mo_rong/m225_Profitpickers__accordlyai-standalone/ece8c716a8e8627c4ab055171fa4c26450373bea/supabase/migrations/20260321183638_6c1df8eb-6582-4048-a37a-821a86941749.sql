ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS follow_up_notes jsonb DEFAULT '[]'::jsonb;
ALTER TABLE public.clients ADD COLUMN IF NOT EXISTS address text DEFAULT '';