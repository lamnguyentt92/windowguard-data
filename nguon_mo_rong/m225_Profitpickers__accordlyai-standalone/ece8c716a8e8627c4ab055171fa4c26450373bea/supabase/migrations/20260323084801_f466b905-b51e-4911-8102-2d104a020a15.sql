ALTER TABLE public.telegram_bot_state 
ADD COLUMN IF NOT EXISTS locked_at timestamptz DEFAULT NULL,
ADD COLUMN IF NOT EXISTS locked_by text DEFAULT NULL;