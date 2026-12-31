/*
  # Fix appointment viewing policy

  1. Changes
    - Drop existing appointment viewing policies
    - Create new policy with proper joins and existence checks
    - Ensure policy name is unique
*/

-- Drop all existing appointment viewing policies to avoid conflicts
DROP POLICY IF EXISTS "Users can view their appointments" ON appointments;
DROP POLICY IF EXISTS "Appointment viewing restricted to participants" ON appointments;
DROP POLICY IF EXISTS "Users can view appointments" ON appointments;

-- Create new viewing policy with proper joins
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies 
    WHERE tablename = 'appointments' 
    AND policyname = 'Appointment viewing restricted to participants'
  ) THEN
    CREATE POLICY "Appointment viewing restricted to participants"
      ON appointments FOR SELECT
      USING (
        auth.uid() IN (parent_id, babysitter_id) AND
        EXISTS (
          SELECT 1 FROM profiles
          WHERE profiles.id = appointments.parent_id
        ) AND
        EXISTS (
          SELECT 1 FROM babysitters
          WHERE babysitters.id = appointments.babysitter_id
        )
      );
  END IF;
END $$;