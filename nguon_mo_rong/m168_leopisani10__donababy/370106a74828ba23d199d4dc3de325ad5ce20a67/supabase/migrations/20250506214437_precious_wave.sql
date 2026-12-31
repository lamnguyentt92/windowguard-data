-- Ajusta as policies para garantir acesso correto aos dados
CREATE POLICY "Users can view appointments"
  ON appointments FOR SELECT
  TO public
  USING (
    auth.uid() = parent_id OR 
    auth.uid() = babysitter_id
  );

CREATE POLICY "Users can view messages"
  ON messages FOR SELECT
  TO public
  USING (
    auth.uid() = from_id OR 
    auth.uid() = to_id
  );

CREATE POLICY "Users can view favorites"
  ON favorites FOR SELECT
  TO public
  USING (auth.uid() = parent_id);

-- Garante que profiles possam ser visualizados pelos próprios usuários
CREATE POLICY "Users can view own profile"
  ON profiles FOR SELECT
  TO public
  USING (auth.uid() = id);