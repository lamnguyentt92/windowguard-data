-- Drop existing policies
DROP POLICY IF EXISTS "Users can view appointments" ON appointments;
DROP POLICY IF EXISTS "Users can view messages" ON messages;
DROP POLICY IF EXISTS "Users can view favorites" ON favorites;
DROP POLICY IF EXISTS "Users can view own profile" ON profiles;
DROP POLICY IF EXISTS "Babysitter profiles are viewable by everyone" ON babysitters;

-- Create more permissive policies
CREATE POLICY "Everyone can view profiles"
  ON profiles FOR SELECT
  USING (true);

CREATE POLICY "Everyone can view babysitters"
  ON babysitters FOR SELECT
  USING (true);

CREATE POLICY "Users can view appointments"
  ON appointments FOR SELECT
  USING (true);

CREATE POLICY "Users can view messages"
  ON messages FOR SELECT
  USING (true);

CREATE POLICY "Users can view favorites"
  ON favorites FOR SELECT
  USING (true);