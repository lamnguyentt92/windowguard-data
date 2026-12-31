/*
  # Add couple_id to rewards table and fix RLS policies

  1. Schema Changes
    - Add couple_id column to rewards table
    - Update existing rewards to have couple_id based on creator's profile
    - Add index for better performance

  2. RLS Policy Updates
    - Update all rewards policies to use couple_id instead of individual user checks
    - Ensure consistent access control across all tables
    - Allow couple members to read, create, and update rewards

  3. Security
    - Maintain proper access control for couples
    - Prevent access to rewards from other couples
    - Allow both partners to redeem rewards within their couple
*/

-- Add couple_id column to rewards table
ALTER TABLE rewards ADD COLUMN IF NOT EXISTS couple_id uuid REFERENCES couples(id) ON DELETE CASCADE;

-- Update existing rewards to have couple_id based on creator's profile
UPDATE rewards r
SET couple_id = p.couple_id
FROM profiles p
WHERE r.created_by = p.id
AND p.couple_id IS NOT NULL
AND r.couple_id IS NULL;

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_rewards_couple_id ON rewards(couple_id);

-- Drop all existing RLS policies for rewards
DROP POLICY IF EXISTS "Rewards: Read own and partner rewards" ON rewards;
DROP POLICY IF EXISTS "Rewards: Update own or redeem partner rewards" ON rewards;
DROP POLICY IF EXISTS "Rewards: Create own rewards" ON rewards;
DROP POLICY IF EXISTS "Rewards: Delete own rewards" ON rewards;

-- Create new RLS policies using couple_id

-- SELECT: Users can read rewards belonging to their couple
CREATE POLICY "Rewards: Read couple rewards"
  ON rewards
  FOR SELECT
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- INSERT: Users can create rewards for their couple
CREATE POLICY "Rewards: Create couple rewards"
  ON rewards
  FOR INSERT
  TO authenticated
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );

-- UPDATE: Users can update rewards in their couple
CREATE POLICY "Rewards: Update couple rewards"
  ON rewards
  FOR UPDATE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  )
  WITH CHECK (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL)
  );

-- DELETE: Users can delete rewards they created in their couple
CREATE POLICY "Rewards: Delete own couple rewards"
  ON rewards
  FOR DELETE
  TO authenticated
  USING (
    couple_id IN (SELECT p.couple_id FROM profiles p WHERE p.id = auth.uid() AND p.couple_id IS NOT NULL) AND
    created_by = auth.uid()
  );