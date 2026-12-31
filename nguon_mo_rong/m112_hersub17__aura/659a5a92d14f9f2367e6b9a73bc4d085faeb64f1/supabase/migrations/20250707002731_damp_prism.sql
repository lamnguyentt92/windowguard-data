/*
  # Fix RLS Policies for Scenes and Toys Tables

  1. Changes
    - Drop existing incorrect RLS policies that reference non-existent columns
    - Create new RLS policies that match the actual table schema
    - Use `created_by` for scenes table and `added_by` for toys table
    - Ensure policies allow proper CRUD operations for authenticated users

  2. Security
    - Users can only access their own data and their partner's data
    - Proper INSERT policies with correct WITH CHECK clauses
    - Maintain data isolation between different couples
*/

-- First, create the scenes table if it doesn't exist
CREATE TABLE IF NOT EXISTS scenes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  duration integer DEFAULT 60,
  status text DEFAULT 'available' CHECK (status IN ('available', 'planned', 'completed', 'in-progress')),
  category text NOT NULL,
  difficulty text DEFAULT 'beginner' CHECK (difficulty IN ('beginner', 'easy', 'intermediate', 'advanced')),
  created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  last_used timestamptz,
  rating integer CHECK (rating >= 1 AND rating <= 5),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Create the toys table if it doesn't exist
CREATE TABLE IF NOT EXISTS toys (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  category text NOT NULL,
  status text DEFAULT 'available' CHECK (status IN ('available', 'in-use', 'charging', 'maintenance', 'retired')),
  intensity text DEFAULT 'gentle' CHECK (intensity IN ('gentle', 'moderate', 'intense')),
  last_used timestamptz,
  rating integer CHECK (rating >= 1 AND rating <= 5),
  battery_level integer CHECK (battery_level >= 0 AND battery_level <= 100),
  is_wireless boolean DEFAULT false,
  added_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Enable RLS on both tables
ALTER TABLE scenes ENABLE ROW LEVEL SECURITY;
ALTER TABLE toys ENABLE ROW LEVEL SECURITY;

-- Drop all existing policies for scenes table
DROP POLICY IF EXISTS "Users can read own scenes" ON scenes;
DROP POLICY IF EXISTS "Users can read partner scenes" ON scenes;
DROP POLICY IF EXISTS "Users can create own scenes" ON scenes;
DROP POLICY IF EXISTS "Users can update own scenes" ON scenes;
DROP POLICY IF EXISTS "Users can delete own scenes" ON scenes;

-- Drop all existing policies for toys table
DROP POLICY IF EXISTS "Users can read own toys" ON toys;
DROP POLICY IF EXISTS "Users can read partner toys" ON toys;
DROP POLICY IF EXISTS "Users can create own toys" ON toys;
DROP POLICY IF EXISTS "Users can update own toys" ON toys;
DROP POLICY IF EXISTS "Users can delete own toys" ON toys;

-- SCENES TABLE POLICIES

-- SELECT: Users can read their own scenes and their partner's scenes
CREATE POLICY "Scenes: Read own and partner scenes"
  ON scenes
  FOR SELECT
  TO authenticated
  USING (
    created_by = auth.uid() OR 
    created_by IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- INSERT: Users can create scenes for themselves
CREATE POLICY "Scenes: Create own scenes"
  ON scenes
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

-- UPDATE: Users can update their own scenes
CREATE POLICY "Scenes: Update own scenes"
  ON scenes
  FOR UPDATE
  TO authenticated
  USING (created_by = auth.uid())
  WITH CHECK (created_by = auth.uid());

-- DELETE: Users can delete their own scenes
CREATE POLICY "Scenes: Delete own scenes"
  ON scenes
  FOR DELETE
  TO authenticated
  USING (created_by = auth.uid());

-- TOYS TABLE POLICIES

-- SELECT: Users can read their own toys and their partner's toys
CREATE POLICY "Toys: Read own and partner toys"
  ON toys
  FOR SELECT
  TO authenticated
  USING (
    added_by = auth.uid() OR 
    added_by IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- INSERT: Users can create toys for themselves
CREATE POLICY "Toys: Create own toys"
  ON toys
  FOR INSERT
  TO authenticated
  WITH CHECK (added_by = auth.uid());

-- UPDATE: Users can update their own toys
CREATE POLICY "Toys: Update own toys"
  ON toys
  FOR UPDATE
  TO authenticated
  USING (added_by = auth.uid())
  WITH CHECK (added_by = auth.uid());

-- DELETE: Users can delete their own toys
CREATE POLICY "Toys: Delete own toys"
  ON toys
  FOR DELETE
  TO authenticated
  USING (added_by = auth.uid());

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_scenes_created_by ON scenes(created_by);
CREATE INDEX IF NOT EXISTS idx_scenes_status ON scenes(status);
CREATE INDEX IF NOT EXISTS idx_toys_added_by ON toys(added_by);
CREATE INDEX IF NOT EXISTS idx_toys_status ON toys(status);

-- Create triggers for updated_at
CREATE TRIGGER update_scenes_updated_at BEFORE UPDATE ON scenes
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_toys_updated_at BEFORE UPDATE ON toys
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();