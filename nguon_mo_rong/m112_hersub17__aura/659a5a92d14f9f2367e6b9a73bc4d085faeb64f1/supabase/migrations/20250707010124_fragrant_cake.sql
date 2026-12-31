/*
  # Fix Date Nights RLS Policies

  1. Changes
    - Drop existing problematic RLS policies for date_nights
    - Create new RLS policies that match the actual table schema
    - Use `created_by` column instead of non-existent `couple_id`
    - Allow users to read their own date nights and their partner's date nights

  2. Security
    - Users can only access their own data and their partner's data
    - Proper INSERT policies with correct WITH CHECK clauses
    - Maintain data isolation between different couples
*/

-- Drop all existing policies for date_nights table
DROP POLICY IF EXISTS "DateNights: Read own and partner date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Create own date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Update own date nights" ON date_nights;
DROP POLICY IF EXISTS "DateNights: Delete own date nights" ON date_nights;

-- DATE_NIGHTS TABLE POLICIES

-- SELECT: Users can read their own date nights and their partner's date nights
CREATE POLICY "DateNights: Read own and partner date nights"
  ON date_nights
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

-- INSERT: Users can create date nights for themselves
CREATE POLICY "DateNights: Create own date nights"
  ON date_nights
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

-- UPDATE: Users can update their own date nights
CREATE POLICY "DateNights: Update own date nights"
  ON date_nights
  FOR UPDATE
  TO authenticated
  USING (created_by = auth.uid())
  WITH CHECK (created_by = auth.uid());

-- DELETE: Users can delete their own date nights
CREATE POLICY "DateNights: Delete own date nights"
  ON date_nights
  FOR DELETE
  TO authenticated
  USING (created_by = auth.uid());