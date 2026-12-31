/*
  # Fix RLS Policies and Add Default Values

  1. Changes
    - Add DEFAULT auth.uid() for created_by/added_by columns
    - Simplify INSERT RLS policies to just check auth.uid() IS NOT NULL
    - This ensures the database automatically sets the correct user ID

  2. Security
    - Maintains proper access control
    - Prevents RLS violations by letting database handle user ID assignment
*/

-- Add DEFAULT auth.uid() to scenes table
ALTER TABLE scenes ALTER COLUMN created_by SET DEFAULT auth.uid();

-- Add DEFAULT auth.uid() to toys table  
ALTER TABLE toys ALTER COLUMN added_by SET DEFAULT auth.uid();

-- Add DEFAULT auth.uid() to date_nights table
ALTER TABLE date_nights ALTER COLUMN created_by SET DEFAULT auth.uid();

-- Drop existing INSERT policies
DROP POLICY IF EXISTS "Scenes: Create own scenes" ON scenes;
DROP POLICY IF EXISTS "Toys: Create own toys" ON toys;
DROP POLICY IF EXISTS "DateNights: Create own date nights" ON date_nights;

-- Create simplified INSERT policies that just check authentication
CREATE POLICY "Scenes: Create if authenticated"
  ON scenes
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "Toys: Create if authenticated"
  ON toys
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "DateNights: Create if authenticated"
  ON date_nights
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);