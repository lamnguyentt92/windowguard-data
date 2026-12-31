/*
  # Create Punishments Table

  1. New Tables
    - `punishments`
      - `id` (uuid, primary key)
      - `title` (text, not null)
      - `description` (text)
      - `severity` (text, check constraint: 'light', 'moderate', 'severe')
      - `duration` (integer, minutes)
      - `status` (text, check constraint: 'pending', 'active', 'completed', 'cancelled')
      - `assigned_by` (uuid, references profiles)
      - `assigned_to` (uuid, references profiles)
      - `reason` (text)
      - `start_time` (timestamp)
      - `end_time` (timestamp)
      - `completion_notes` (text)
      - `couple_id` (uuid, references couples)
      - `created_at` (timestamp)
      - `updated_at` (timestamp)

  2. Security
    - Enable RLS on punishments table
    - Add policies for users to access their own and partner's punishments
*/

-- Create punishments table
CREATE TABLE IF NOT EXISTS punishments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  severity text DEFAULT 'light' CHECK (severity IN ('light', 'moderate', 'severe')),
  duration integer DEFAULT 30, -- Duration in minutes
  status text DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'completed', 'cancelled')),
  assigned_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  assigned_to uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  reason text,
  start_time timestamptz,
  end_time timestamptz,
  completion_notes text,
  couple_id uuid REFERENCES couples(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Enable RLS
ALTER TABLE punishments ENABLE ROW LEVEL SECURITY;

-- Add DEFAULT auth.uid() for assigned_by
ALTER TABLE punishments ALTER COLUMN assigned_by SET DEFAULT auth.uid();

-- RLS Policies for punishments table

-- SELECT: Users can read punishments in their couple
CREATE POLICY "Punishments: Read couple punishments"
  ON punishments
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- INSERT: Users can create punishments for their couple
CREATE POLICY "Punishments: Create couple punishments"
  ON punishments
  FOR INSERT
  TO authenticated
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    assigned_by = auth.uid()
  );

-- UPDATE: Users can update punishments in their couple
CREATE POLICY "Punishments: Update couple punishments"
  ON punishments
  FOR UPDATE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  )
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- DELETE: Users can delete punishments they created in their couple
CREATE POLICY "Punishments: Delete own couple punishments"
  ON punishments
  FOR DELETE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    assigned_by = auth.uid()
  );

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_punishments_couple_id ON punishments(couple_id);
CREATE INDEX IF NOT EXISTS idx_punishments_assigned_by ON punishments(assigned_by);
CREATE INDEX IF NOT EXISTS idx_punishments_assigned_to ON punishments(assigned_to);
CREATE INDEX IF NOT EXISTS idx_punishments_status ON punishments(status);
CREATE INDEX IF NOT EXISTS idx_punishments_severity ON punishments(severity);

-- Create trigger for updated_at
CREATE TRIGGER update_punishments_updated_at BEFORE UPDATE ON punishments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();