/*
  # Add Task Approval Fields

  1. Schema Updates
    - Add completion_feedback column to tasks table
    - Add approval_feedback column to tasks table
    - Add pending_approval column to tasks table
    - These fields support the task approval workflow

  2. Security
    - Maintain existing RLS policies
    - Ensure proper access control for task approval
*/

-- Add completion_feedback column to tasks table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'tasks' AND column_name = 'completion_feedback'
  ) THEN
    ALTER TABLE tasks ADD COLUMN completion_feedback text;
  END IF;
END $$;

-- Add approval_feedback column to tasks table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'tasks' AND column_name = 'approval_feedback'
  ) THEN
    ALTER TABLE tasks ADD COLUMN approval_feedback text;
  END IF;
END $$;

-- Add pending_approval column to tasks table if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'tasks' AND column_name = 'pending_approval'
  ) THEN
    ALTER TABLE tasks ADD COLUMN pending_approval boolean DEFAULT false;
  END IF;
END $$;

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_tasks_pending_approval ON tasks(pending_approval);

-- Modify the award_task_points function to only award points when approved by dominant
CREATE OR REPLACE FUNCTION award_task_points()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Only award points if task is being marked as completed, points haven't been awarded yet,
  -- and it's not pending approval (meaning it has been approved)
  IF NEW.status = 'completed' AND OLD.status != 'completed' AND 
     NOT COALESCE(OLD.points_awarded, false) AND 
     NOT COALESCE(NEW.pending_approval, false) THEN
    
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

-- Refresh the schema cache to ensure the columns are recognized
NOTIFY pgrst, 'reload schema';