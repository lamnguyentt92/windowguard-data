-- Dự án mini để kiểm thử bộ nạp (fullschema) và bộ sinh họ thử (familygen). Không phải dữ liệu nghiên cứu.
CREATE EXTENSION IF NOT EXISTS "pg_graphql" WITH SCHEMA graphql;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

CREATE TYPE public.message_status AS ENUM ('draft', 'sent', 'archived');

CREATE TABLE public.teams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  plan text NOT NULL CHECK (plan IN ('free', 'pro')),
  created_by uuid NOT NULL REFERENCES auth.users (id),
  note text
);

CREATE TABLE public.messages (
  id bigint PRIMARY KEY,
  team_id uuid NOT NULL REFERENCES public.teams (id) ON DELETE CASCADE,
  content text NOT NULL,
  status public.message_status NOT NULL DEFAULT 'draft'
);

CREATE TABLE public.audit_log (
  id bigserial PRIMARY KEY,
  team_id uuid,
  action text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.contacts (
  id integer PRIMARY KEY,
  email varchar(40) NOT NULL UNIQUE,
  score integer NOT NULL CHECK (score BETWEEN 100 AND 200),
  joined date NOT NULL
);
ALTER TABLE public.contacts OWNER TO "supabase_admin";

CREATE TABLE public.announcements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  body text
);

CREATE TABLE public.bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  room varchar(12) NOT NULL,
  starts_at timestamptz NOT NULL,
  is_open boolean NOT NULL
);
