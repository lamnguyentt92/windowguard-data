/*
  # Add Parent and Babysitter Preferences

  1. Changes
    - Add preferences to profiles table for parents
    - Add availability preferences to babysitters table
    - Add schedule preferences to appointments
*/

-- Add parent preferences
ALTER TABLE profiles
ADD COLUMN IF NOT EXISTS preferred_schedule jsonb,
ADD COLUMN IF NOT EXISTS child_info jsonb,
ADD COLUMN IF NOT EXISTS special_requirements text[];

-- Add babysitter preferences and qualifications
ALTER TABLE babysitters 
ADD COLUMN IF NOT EXISTS availability_schedule jsonb,
ADD COLUMN IF NOT EXISTS age_groups_experience text[],
ADD COLUMN IF NOT EXISTS special_needs_experience text[],
ADD COLUMN IF NOT EXISTS preferred_age_groups text[],
ADD COLUMN IF NOT EXISTS max_children integer DEFAULT 3,
ADD COLUMN IF NOT EXISTS transportation boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS cooking_ability boolean DEFAULT false,
ADD COLUMN IF NOT EXISTS light_housekeeping boolean DEFAULT false;

-- Add more details to appointments
ALTER TABLE appointments
ADD COLUMN IF NOT EXISTS children_count integer,
ADD COLUMN IF NOT EXISTS special_instructions text,
ADD COLUMN IF NOT EXISTS activities_done text[],
ADD COLUMN IF NOT EXISTS meal_provided boolean DEFAULT false;

COMMENT ON COLUMN profiles.preferred_schedule IS 'Parent''s preferred schedule for babysitting';
COMMENT ON COLUMN profiles.child_info IS 'Information about children (ages, names, etc)';
COMMENT ON COLUMN profiles.special_requirements IS 'Special requirements or preferences';

COMMENT ON COLUMN babysitters.availability_schedule IS 'Weekly availability schedule';
COMMENT ON COLUMN babysitters.age_groups_experience IS 'Experience with different age groups';
COMMENT ON COLUMN babysitters.special_needs_experience IS 'Experience with special needs';
COMMENT ON COLUMN babysitters.preferred_age_groups IS 'Preferred age groups to work with';