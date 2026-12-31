/*
  # Add couple_id column to rewards table

  1. Schema Changes
    - Add couple_id column to rewards table
    - Update existing rewards to have couple_id based on creator's profile
    - Add index for better performance

  2. Data Migration
    - Populate couple_id for all existing rewards based on their creator's profile
    - This ensures existing rewards work with the new RLS policies

  3. Security
    - Maintains existing RLS policies
    - Ensures data consistency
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