/*
  # Fix Punishments Table Schema

  1. Changes
    - Ensure completion_notes column exists in punishments table
    - Add any other missing columns that might be needed
    - Update the table structure to match the TypeScript interface

  2. Security
    - Maintain existing RLS policies
    - Ensure proper column constraints
*/

-- Add completion_notes column if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'completion_notes'
  ) THEN
    ALTER TABLE punishments ADD COLUMN completion_notes text;
  END IF;
END $$;

-- Ensure all other columns exist with proper types
DO $$ 
BEGIN
  -- Check and add missing columns one by one
  
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'title'
  ) THEN
    ALTER TABLE punishments ADD COLUMN title text NOT NULL DEFAULT '';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'description'
  ) THEN
    ALTER TABLE punishments ADD COLUMN description text;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'severity'
  ) THEN
    ALTER TABLE punishments ADD COLUMN severity text DEFAULT 'light' CHECK (severity IN ('light', 'moderate', 'severe'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'duration'
  ) THEN
    ALTER TABLE punishments ADD COLUMN duration integer DEFAULT 30;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'status'
  ) THEN
    ALTER TABLE punishments ADD COLUMN status text DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'completed', 'cancelled'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'assigned_by'
  ) THEN
    ALTER TABLE punishments ADD COLUMN assigned_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE DEFAULT auth.uid();
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'assigned_to'
  ) THEN
    ALTER TABLE punishments ADD COLUMN assigned_to uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'reason'
  ) THEN
    ALTER TABLE punishments ADD COLUMN reason text;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'start_time'
  ) THEN
    ALTER TABLE punishments ADD COLUMN start_time timestamptz;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'end_time'
  ) THEN
    ALTER TABLE punishments ADD COLUMN end_time timestamptz;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'couple_id'
  ) THEN
    ALTER TABLE punishments ADD COLUMN couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'created_at'
  ) THEN
    ALTER TABLE punishments ADD COLUMN created_at timestamptz DEFAULT now();
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'punishments' AND column_name = 'updated_at'
  ) THEN
    ALTER TABLE punishments ADD COLUMN updated_at timestamptz DEFAULT now();
  END IF;
END $$;

-- Refresh the schema cache
NOTIFY pgrst, 'reload schema';