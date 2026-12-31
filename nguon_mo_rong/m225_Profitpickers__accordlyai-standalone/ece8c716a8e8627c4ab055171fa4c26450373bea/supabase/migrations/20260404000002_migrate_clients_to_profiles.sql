-- Migration: add CRM-specific columns to profiles and create profiles_trash
-- Customers are stored in the profiles table with role = 'customer'

-- Add CRM columns to profiles (nullable to avoid semantic pollution of non-customer profiles)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS name text,
  ADD COLUMN IF NOT EXISTS email text,
  ADD COLUMN IF NOT EXISTS status text,
  ADD COLUMN IF NOT EXISTS value numeric,
  ADD COLUMN IF NOT EXISTS last_contact date,
  ADD COLUMN IF NOT EXISTS notes jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS follow_up_notes jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS appointments jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS address text,
  ADD COLUMN IF NOT EXISTS vat_number text,
  ADD COLUMN IF NOT EXISTS communication_channels jsonb DEFAULT '[]'::jsonb;

-- Create profiles_trash table to replace clients_trash
CREATE TABLE IF NOT EXISTS public.profiles_trash (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  company text NOT NULL DEFAULT '',
  email text,
  phone text,
  status text NOT NULL DEFAULT 'prospect',
  value numeric NOT NULL DEFAULT 0,
  deleted_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT profiles_trash_pkey PRIMARY KEY (id)
);

ALTER TABLE public.profiles_trash ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own profiles_trash"
  ON public.profiles_trash
  FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
