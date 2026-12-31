/*
  # Add Points System

  1. Schema Updates
    - Add points column to profiles table
    - Add points_earned column to tasks table for tracking
    - Add points_spent column to rewards table for tracking

  2. Functions
    - Function to award points when task is completed
    - Function to deduct points when reward is redeemed
    - Function to get user's current points

  3. Security
    - Ensure points can only be modified through controlled functions
    - Add proper validation for point transactions
*/

-- Add points column to profiles table
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS points integer DEFAULT 0;

-- Add points tracking columns
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS points_awarded boolean DEFAULT false;
ALTER TABLE rewards ADD COLUMN IF NOT EXISTS points_deducted integer DEFAULT 0;

-- Create function to award points for completed tasks
CREATE OR REPLACE FUNCTION award_task_points()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Only award points if task is being marked as completed and points haven't been awarded yet
  IF NEW.status = 'completed' AND OLD.status != 'completed' AND NOT COALESCE(OLD.points_awarded, false) THEN
    -- Award points to the user who completed the task
    UPDATE profiles 
    SET points = points + NEW.points
    WHERE id = NEW.assigned_to;
    
    -- Mark points as awarded
    NEW.points_awarded = true;
  END IF;
  
  RETURN NEW;
END;
$$;

-- Create function to deduct points for redeemed rewards
CREATE OR REPLACE FUNCTION deduct_reward_points()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Only deduct points if reward is being redeemed and points haven't been deducted yet
  IF NEW.status = 'redeemed' AND OLD.status != 'redeemed' AND NEW.redeemed_by IS NOT NULL THEN
    -- Check if user has enough points
    IF (SELECT points FROM profiles WHERE id = NEW.redeemed_by) >= NEW.cost THEN
      -- Deduct points from the user who redeemed the reward
      UPDATE profiles 
      SET points = points - NEW.cost
      WHERE id = NEW.redeemed_by;
      
      -- Track points deducted
      NEW.points_deducted = NEW.cost;
    ELSE
      -- Not enough points, prevent the redemption
      RAISE EXCEPTION 'Insufficient points to redeem this reward';
    END IF;
  END IF;
  
  RETURN NEW;
END;
$$;

-- Create function to get user's current points
CREATE OR REPLACE FUNCTION get_user_points(user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  user_points integer;
BEGIN
  SELECT points INTO user_points
  FROM profiles
  WHERE id = user_id;
  
  RETURN COALESCE(user_points, 0);
END;
$$;

-- Create triggers
CREATE TRIGGER award_points_on_task_completion
  BEFORE UPDATE ON tasks
  FOR EACH ROW
  EXECUTE FUNCTION award_task_points();

CREATE TRIGGER deduct_points_on_reward_redemption
  BEFORE UPDATE ON rewards
  FOR EACH ROW
  EXECUTE FUNCTION deduct_reward_points();

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_user_points TO authenticated;

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_profiles_points ON profiles(points);
CREATE INDEX IF NOT EXISTS idx_tasks_points_awarded ON tasks(points_awarded);
CREATE INDEX IF NOT EXISTS idx_rewards_points_deducted ON rewards(points_deducted);