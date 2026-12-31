-- Step 1: Add email column as nullable
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 
    FROM information_schema.columns 
    WHERE table_name = 'profiles' 
    AND column_name = 'email'
  ) THEN
    ALTER TABLE profiles ADD COLUMN email TEXT;
  END IF;
END $$;

-- Step 2: Copy emails from auth.users
UPDATE profiles 
SET email = (
  SELECT email 
  FROM auth.users 
  WHERE auth.users.id = profiles.id
)
WHERE profiles.email IS NULL;

-- Step 3: Verify all emails are populated
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 
    FROM profiles 
    WHERE email IS NULL AND id IN (SELECT id FROM auth.users WHERE email IS NOT NULL)
  ) THEN
    RAISE EXCEPTION 'Alguns perfis que deveriam ter email (usuário correspondente em auth.users tem email) ainda possuem emails NULOS após a atualização. Verifique o passo 2.';
  END IF;
END $$;

-- Step 4: Make email NOT NULL
ALTER TABLE profiles 
ALTER COLUMN email SET NOT NULL;

-- Step 5: Add unique constraint
-- Primeiro, remove a restrição se ela já existir por algum motivo (para tornar idempotente)
ALTER TABLE profiles DROP CONSTRAINT IF EXISTS profiles_email_key;
ALTER TABLE profiles 
ADD CONSTRAINT profiles_email_key UNIQUE (email);

-- Add comment
COMMENT ON COLUMN profiles.email IS 'User email address from auth.users';