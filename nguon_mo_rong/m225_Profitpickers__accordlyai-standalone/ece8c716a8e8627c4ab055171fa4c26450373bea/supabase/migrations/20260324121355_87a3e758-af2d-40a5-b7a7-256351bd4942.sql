
-- Add referral_points and current_plan to profiles
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS referral_points integer NOT NULL DEFAULT 0;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS current_plan text NOT NULL DEFAULT 'essential';

-- Academy modules
CREATE TABLE public.academy_modules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  sort_order integer NOT NULL DEFAULT 0,
  required_plan text NOT NULL DEFAULT 'essential',
  required_points integer NOT NULL DEFAULT 100,
  icon_emoji text DEFAULT '📚',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.academy_modules ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Anyone authenticated can view modules" ON public.academy_modules FOR SELECT TO authenticated USING (true);

-- Academy lessons
CREATE TABLE public.academy_lessons (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  module_id uuid NOT NULL REFERENCES public.academy_modules(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  content_markdown text,
  sort_order integer NOT NULL DEFAULT 0,
  video_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.academy_lessons ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Anyone authenticated can view lessons" ON public.academy_lessons FOR SELECT TO authenticated USING (true);

-- User lesson progress
CREATE TABLE public.user_lesson_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  lesson_id uuid NOT NULL REFERENCES public.academy_lessons(id) ON DELETE CASCADE,
  completed boolean NOT NULL DEFAULT false,
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, lesson_id)
);

ALTER TABLE public.user_lesson_progress ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own progress" ON public.user_lesson_progress FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own progress" ON public.user_lesson_progress FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own progress" ON public.user_lesson_progress FOR UPDATE TO authenticated USING (auth.uid() = user_id);

-- User module unlocks
CREATE TABLE public.user_module_unlocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  module_id uuid NOT NULL REFERENCES public.academy_modules(id) ON DELETE CASCADE,
  unlocked_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, module_id)
);

ALTER TABLE public.user_module_unlocks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view own unlocks" ON public.user_module_unlocks FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can insert own unlocks" ON public.user_module_unlocks FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);

-- Function: unlock module with points
CREATE OR REPLACE FUNCTION public.unlock_module_with_points(p_module_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_required_points integer;
  v_current_points integer;
BEGIN
  SELECT required_points INTO v_required_points FROM academy_modules WHERE id = p_module_id;
  IF NOT FOUND THEN RETURN false; END IF;

  SELECT referral_points INTO v_current_points FROM profiles WHERE user_id = p_user_id;
  IF v_current_points IS NULL OR v_current_points < v_required_points THEN RETURN false; END IF;

  IF EXISTS (SELECT 1 FROM user_module_unlocks WHERE user_id = p_user_id AND module_id = p_module_id) THEN RETURN true; END IF;

  UPDATE profiles SET referral_points = referral_points - v_required_points WHERE user_id = p_user_id;
  INSERT INTO user_module_unlocks (user_id, module_id) VALUES (p_user_id, p_module_id);
  RETURN true;
END;
$$;

-- Function: complete lesson
CREATE OR REPLACE FUNCTION public.complete_lesson(p_lesson_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO user_lesson_progress (user_id, lesson_id, completed, completed_at)
  VALUES (p_user_id, p_lesson_id, true, now())
  ON CONFLICT (user_id, lesson_id) DO UPDATE SET completed = true, completed_at = now();
  RETURN true;
END;
$$;
