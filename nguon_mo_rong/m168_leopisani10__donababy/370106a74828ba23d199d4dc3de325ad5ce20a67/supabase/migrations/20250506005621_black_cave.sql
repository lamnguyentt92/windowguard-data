BEGIN;

-- Drop all policies first
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON profiles;
DROP POLICY IF EXISTS "Babysitters can update own profile" ON babysitters;
DROP POLICY IF EXISTS "Babysitter profiles are viewable by everyone" ON babysitters;

-- Add temporary UUID columns
ALTER TABLE profiles 
  ADD COLUMN temp_id uuid DEFAULT gen_random_uuid();
  
ALTER TABLE babysitters 
  ADD COLUMN temp_id uuid DEFAULT gen_random_uuid();

-- Update foreign key references in related tables
UPDATE appointments 
SET babysitter_id = b.temp_id
FROM babysitters b 
WHERE appointments.babysitter_id::text = b.id::text;

UPDATE reviews 
SET to_id = b.temp_id
FROM babysitters b 
WHERE reviews.to_id::text = b.id::text;

UPDATE certifications 
SET babysitter_id = b.temp_id
FROM babysitters b 
WHERE certifications.babysitter_id::text = b.id::text;

UPDATE availability 
SET babysitter_id = b.temp_id
FROM babysitters b 
WHERE availability.babysitter_id::text = b.id::text;

UPDATE babysitter_specialties 
SET babysitter_id = b.temp_id
FROM babysitters b 
WHERE babysitter_specialties.babysitter_id::text = b.id::text;

UPDATE favorites 
SET babysitter_id = b.temp_id
FROM babysitters b 
WHERE favorites.babysitter_id::text = b.id::text;

-- Drop existing primary keys and foreign key constraints
ALTER TABLE babysitters DROP CONSTRAINT IF EXISTS babysitters_pkey CASCADE;
ALTER TABLE profiles DROP CONSTRAINT IF EXISTS profiles_pkey CASCADE;

-- Drop old ID columns and rename new ones
ALTER TABLE profiles 
  DROP COLUMN id,
  ALTER COLUMN temp_id SET NOT NULL;

ALTER TABLE profiles 
  ALTER COLUMN temp_id SET DEFAULT gen_random_uuid(),
  ALTER COLUMN temp_id TYPE uuid USING temp_id::uuid;

ALTER TABLE profiles 
  RENAME COLUMN temp_id TO id;

ALTER TABLE babysitters 
  DROP COLUMN id,
  ALTER COLUMN temp_id SET NOT NULL;

ALTER TABLE babysitters 
  ALTER COLUMN temp_id SET DEFAULT gen_random_uuid(),
  ALTER COLUMN temp_id TYPE uuid USING temp_id::uuid;

ALTER TABLE babysitters 
  RENAME COLUMN temp_id TO id;

-- Recreate primary keys and foreign key constraints
ALTER TABLE profiles ADD PRIMARY KEY (id);
ALTER TABLE babysitters ADD PRIMARY KEY (id);

-- Add foreign key constraints back
ALTER TABLE babysitters
  ADD CONSTRAINT babysitters_id_fkey 
  FOREIGN KEY (id) 
  REFERENCES profiles(id) 
  ON DELETE CASCADE;

ALTER TABLE appointments
  ADD CONSTRAINT appointments_babysitter_id_fkey 
  FOREIGN KEY (babysitter_id) 
  REFERENCES babysitters(id) 
  ON DELETE CASCADE;

ALTER TABLE reviews
  ADD CONSTRAINT reviews_to_id_fkey 
  FOREIGN KEY (to_id) 
  REFERENCES profiles(id) 
  ON DELETE CASCADE;

ALTER TABLE certifications
  ADD CONSTRAINT certifications_babysitter_id_fkey 
  FOREIGN KEY (babysitter_id) 
  REFERENCES babysitters(id) 
  ON DELETE CASCADE;

ALTER TABLE availability
  ADD CONSTRAINT availability_babysitter_id_fkey 
  FOREIGN KEY (babysitter_id) 
  REFERENCES babysitters(id) 
  ON DELETE CASCADE;

ALTER TABLE babysitter_specialties
  ADD CONSTRAINT babysitter_specialties_babysitter_id_fkey 
  FOREIGN KEY (babysitter_id) 
  REFERENCES babysitters(id) 
  ON DELETE CASCADE;

ALTER TABLE favorites
  ADD CONSTRAINT favorites_babysitter_id_fkey 
  FOREIGN KEY (babysitter_id) 
  REFERENCES babysitters(id) 
  ON DELETE CASCADE;

-- Recreate all policies
CREATE POLICY "Public profiles are viewable by everyone"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Babysitter profiles are viewable by everyone"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Babysitters can update own profile"
  ON babysitters FOR UPDATE
  USING (auth.uid() = id);

COMMIT;