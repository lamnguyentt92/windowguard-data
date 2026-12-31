/*
  # Fix Reward Redemption RLS Policies

  1. Problem Analysis
    - The current RLS policy for rewards UPDATE is too restrictive
    - Users cannot redeem rewards because the policy blocks the update
    - Need to allow users to redeem available rewards created by their partner

  2. Solution
    - Drop existing UPDATE policy for rewards
    - Create new policy that allows:
      - Creators to update their own rewards
      - Users to redeem available rewards (even if created by partner)
      - Proper access control for redemption process

  3. Security
    - Maintain data integrity
    - Prevent unauthorized access
    - Allow legitimate redemption operations
*/

-- Drop the existing UPDATE policy for rewards
DROP POLICY IF EXISTS "Rewards: Update for creation and redemption" ON rewards;

-- Create a comprehensive UPDATE policy for rewards
CREATE POLICY "Rewards: Update own or redeem partner rewards"
  ON rewards
  FOR UPDATE
  TO authenticated
  USING (
    -- User created the reward (can update anything)
    created_by = auth.uid() OR
    -- User can redeem rewards created by their partner
    (
      created_by IN (
        SELECT partner_id 
        FROM profiles 
        WHERE id = auth.uid() AND partner_id IS NOT NULL
      ) AND
      status = 'available' AND
      redeemed_by IS NULL
    ) OR
    -- User can update rewards they have redeemed
    redeemed_by = auth.uid()
  )
  WITH CHECK (
    -- If user created the reward, they can update most fields
    (
      created_by = auth.uid() AND
      created_by = OLD.created_by  -- Can't change creator
    ) OR
    -- If user is redeeming a reward, only allow redemption-related changes
    (
      OLD.created_by = created_by AND        -- Can't change creator
      OLD.title = title AND                  -- Can't change title
      OLD.description = description AND      -- Can't change description
      OLD.cost = cost AND                    -- Can't change cost
      OLD.category = category AND            -- Can't change category
      redeemed_by = auth.uid() AND           -- Must be redeeming for themselves
      status IN ('redeemed', 'fulfilled')    -- Can set to redeemed or fulfilled
    )
  );

-- Also ensure the SELECT policy allows users to see partner's rewards
DROP POLICY IF EXISTS "Rewards: Read own and partner rewards" ON rewards;

CREATE POLICY "Rewards: Read own and partner rewards"
  ON rewards
  FOR SELECT
  TO authenticated
  USING (
    created_by = auth.uid() OR
    created_by IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    ) OR
    redeemed_by = auth.uid()
  );