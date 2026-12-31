/*
  # Fix Reward RLS Policies for Redemption

  1. Policy Updates
    - Update reward UPDATE policy to allow users to redeem rewards (not just update their own created rewards)
    - Allow users to update rewards for redemption if they're the redeemer
    - Maintain security by only allowing specific fields to be updated during redemption

  2. Security
    - Users can only redeem available rewards
    - Users cannot modify reward details, only redemption status
    - Maintain existing policies for creation and reading
*/

-- Drop the existing UPDATE policy for rewards
DROP POLICY IF EXISTS "Rewards: Update own rewards" ON rewards;

-- Create a new UPDATE policy that allows:
-- 1. Creators to update their own rewards
-- 2. Users to redeem available rewards (update status, redeemed_by, redeemed_at)
-- 3. Creators to fulfill redeemed rewards
CREATE POLICY "Rewards: Update for creation and redemption"
  ON rewards
  FOR UPDATE
  TO authenticated
  USING (
    -- User created the reward (can update anything)
    created_by = auth.uid() OR
    -- User is redeeming an available reward (limited updates)
    (status = 'available' AND redeemed_by IS NULL) OR
    -- User already redeemed this reward (can update redemption details)
    redeemed_by = auth.uid()
  )
  WITH CHECK (
    -- If user created the reward, they can update anything
    created_by = auth.uid() OR
    -- If user is redeeming, only allow specific redemption fields to change
    (
      OLD.created_by = created_by AND  -- Can't change creator
      OLD.title = title AND           -- Can't change title
      OLD.description = description AND -- Can't change description
      OLD.cost = cost AND             -- Can't change cost
      OLD.category = category AND     -- Can't change category
      redeemed_by = auth.uid() AND    -- Must be redeeming for themselves
      status = 'redeemed'             -- Must be setting status to redeemed
    )
  );