-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE artists, auth.identities, auth.users, profiles, realtime.messages, songs, storage.buckets, storage.objects CASCADE;











INSERT INTO public.artists VALUES
	('00000000-0000-0000-0000-000000000000', 'Housefires');






INSERT INTO public.songs VALUES
	('00000000-0000-0000-0000-000000000000', 'build-my-life', 'Build My Life', '00000000-0000-0000-0000-000000000000', 'E', '
{section Intro}
[E] [A]
[E/G#] [A]
{/section}

{section Verse 1}
[E]_ Worthy of every [A]song we could ever sing
[E/G#]_ Worthy of all the [A]praise we could ever bring
[E]_ Worthy of every [A]breath we could ever breathe
We live for [E/G#]You [A]
{/section}

{section Verse 2}
[E]_ Jesus the name a-[A]bove every other name
[E/G#]_ Jesus the only [A]One who could ever save
[E]_ Worthy of every [A]breath we could ever breathe
We live for [E/G#]You
We live for [A]You
{/section}

{section Chorus}
[A]Holy, there is no one [F#m]like you
There is none be-[E]side you
Open up my [C#m]eyes in wonder
[A]Show me who You are and [F#m]fill me with Your heart
And [E]lead me in Your love to [C#m]those around me
{/section}

{goto Verse 1}
{goto Verse 2}
{goto Chorus #repeat=2}

{section Instrumental}
[A] [B] [C#m] [E/G#]
{/section}

{section Bridge #repeat=2}
[A]I will build my [B]life upon Your [C#m]love
It is a [E/G#]firm foundation
[A]I will put my [B]trust in You a[C#m]lone
And I will [E/G#]not be shaken
{/section}

{goto Chorus #repeat=2}
{goto Bridge}
        ', 'worship devotion faith surrender praise holiness trust foundation spiritual transformation redemption grace gratitude adoration commitment discipleship purpose eternal values kingdom intimacy prayer consecration renewal dedication reverence love service mission', '
Worthy of every song we could ever sing
Worthy of all the praise we could ever bring
Worthy of every breath we could ever breathe
We live for You

Jesus the name a-bove every other name
Jesus the only One who could ever save
Worthy of every breath we could ever breathe
We live for You
We live for You

Holy, there is no one like you
There is none be-side you
Open up my eyes in wonder
Show me who You are and fill me with Your heart
And lead me in Your love to those around me

I will build my life upon Your love
It is a firm foundation
I will put my trust in You alone
And I will not be shaken
        ', '{C#3,C#4}', 'https://www.youtube.com/watch?v=G2bGxCJHnkM');













