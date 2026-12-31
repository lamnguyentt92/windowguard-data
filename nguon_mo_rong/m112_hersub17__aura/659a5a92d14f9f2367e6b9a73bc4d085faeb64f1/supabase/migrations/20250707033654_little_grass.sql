/*
  # Fix RLS Policies for Scenes and Toys

  1. Problem
    - The current RLS INSERT policies for scenes and toys are too restrictive
    - They rely on DEFAULT auth.uid() which doesn't work properly with RLS
    - Users cannot create scenes or toys due to RLS violations

  2. Solution
    - Drop existing problematic INSERT policies
    - Create new INSERT policies that properly check created_by/added_by fields
    - Ensure the policies allow authenticated users to create their own content

  3. Security
    - Maintain proper access control
    - Users can only create content for themselves
    - Partners can read each other's content
*/

-- Drop existing INSERT policies for scenes
DROP POLICY IF EXISTS "Scenes: Create if authenticated" ON scenes;
DROP POLICY IF EXISTS "Scenes: Create own scenes" ON scenes;

-- Drop existing INSERT policies for toys
DROP POLICY IF EXISTS "Toys: Create if authenticated" ON toys;
DROP POLICY IF EXISTS "Toys: Create own toys" ON toys;

-- Create new INSERT policy for scenes
CREATE POLICY "Scenes: Create own scenes"
  ON scenes
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

-- Create new INSERT policy for toys
CREATE POLICY "Toys: Create own toys"
  ON toys
  FOR INSERT
  TO authenticated
  WITH CHECK (added_by = auth.uid());

-- Remove DEFAULT auth.uid() from scenes table (causes issues with RLS)
ALTER TABLE scenes ALTER COLUMN created_by DROP DEFAULT;

-- Remove DEFAULT auth.uid() from toys table (causes issues with RLS)
ALTER TABLE toys ALTER COLUMN added_by DROP DEFAULT;

-- Refresh the schema cache
NOTIFY pgrst, 'reload schema';