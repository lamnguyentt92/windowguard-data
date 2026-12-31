
-- Enums
CREATE TYPE public.app_role AS ENUM ('admin','user');
CREATE TYPE public.verification_status AS ENUM ('unverified','pending','approved','rejected');
CREATE TYPE public.item_condition AS ENUM ('new','good','acceptable');
CREATE TYPE public.item_status AS ENUM ('draft','pending','approved','rejected','inactive');
CREATE TYPE public.booking_status AS ENUM ('pending','approved','rejected','cancelled','active','returned','completed');
CREATE TYPE public.payment_method AS ENUM ('cash','online');
CREATE TYPE public.payment_status AS ENUM ('unpaid','paid','refunded');
CREATE TYPE public.review_direction AS ENUM ('renter_to_owner','owner_to_renter');

-- Profiles
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT,
  email TEXT,
  phone TEXT,
  avatar_url TEXT,
  language TEXT NOT NULL DEFAULT 'en',
  theme TEXT NOT NULL DEFAULT 'system',
  verification_status public.verification_status NOT NULL DEFAULT 'unverified',
  is_suspended BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;
GRANT SELECT ON public.profiles TO anon;
GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Profiles are viewable by everyone" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Users insert own profile" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);

-- Roles
CREATE TABLE public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  UNIQUE (user_id, role)
);
GRANT SELECT ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users see own roles" ON public.user_roles FOR SELECT USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role public.app_role)
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role)
$$;

CREATE OR REPLACE FUNCTION public.is_verified(_user_id UUID)
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = _user_id AND verification_status = 'approved')
$$;

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', split_part(NEW.email,'@',1)),
    NEW.email,
    NEW.raw_user_meta_data->>'avatar_url'
  );
  INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, 'user');
  RETURN NEW;
END;
$$;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Verification requests
CREATE TABLE public.verification_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  national_id_url TEXT NOT NULL,
  selfie_url TEXT NOT NULL,
  status public.verification_status NOT NULL DEFAULT 'pending',
  rejection_reason TEXT,
  reviewed_by UUID REFERENCES auth.users(id),
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.verification_requests(user_id);
CREATE INDEX ON public.verification_requests(status);
GRANT SELECT, INSERT, UPDATE ON public.verification_requests TO authenticated;
GRANT ALL ON public.verification_requests TO service_role;
ALTER TABLE public.verification_requests ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users view own verification" ON public.verification_requests FOR SELECT USING (auth.uid() = user_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY "Users insert own verification" ON public.verification_requests FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Admins update verification" ON public.verification_requests FOR UPDATE USING (public.has_role(auth.uid(),'admin'));

-- Categories
CREATE TABLE public.categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id UUID REFERENCES public.categories(id) ON DELETE CASCADE,
  name_en TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.categories(parent_id);
GRANT SELECT ON public.categories TO anon, authenticated;
GRANT ALL ON public.categories TO service_role;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Categories public read" ON public.categories FOR SELECT USING (true);
CREATE POLICY "Admins manage categories" ON public.categories FOR ALL USING (public.has_role(auth.uid(),'admin')) WITH CHECK (public.has_role(auth.uid(),'admin'));

-- Items
CREATE TABLE public.items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id UUID REFERENCES public.categories(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  condition public.item_condition NOT NULL DEFAULT 'good',
  price_per_day NUMERIC(10,2) NOT NULL CHECK (price_per_day >= 0),
  deposit NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (deposit >= 0),
  status public.item_status NOT NULL DEFAULT 'pending',
  rejection_reason TEXT,
  avg_rating NUMERIC(3,2) NOT NULL DEFAULT 0,
  review_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.items(owner_id);
CREATE INDEX ON public.items(category_id);
CREATE INDEX ON public.items(status);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.items TO authenticated;
GRANT SELECT ON public.items TO anon;
GRANT ALL ON public.items TO service_role;
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Approved items public" ON public.items FOR SELECT USING (status='approved' OR owner_id=auth.uid() OR public.has_role(auth.uid(),'admin'));
CREATE POLICY "Verified users create items" ON public.items FOR INSERT WITH CHECK (auth.uid() = owner_id AND public.is_verified(auth.uid()));
CREATE POLICY "Owners update own items" ON public.items FOR UPDATE USING (auth.uid() = owner_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY "Owners delete own items" ON public.items FOR DELETE USING (auth.uid() = owner_id OR public.has_role(auth.uid(),'admin'));

-- Item photos
CREATE TABLE public.item_photos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id UUID NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  url TEXT NOT NULL,
  position INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.item_photos(item_id);
GRANT SELECT, INSERT, DELETE ON public.item_photos TO authenticated;
GRANT SELECT ON public.item_photos TO anon;
GRANT ALL ON public.item_photos TO service_role;
ALTER TABLE public.item_photos ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Photos public read" ON public.item_photos FOR SELECT USING (true);
CREATE POLICY "Owners manage photos" ON public.item_photos FOR ALL USING (EXISTS (SELECT 1 FROM public.items i WHERE i.id = item_id AND i.owner_id = auth.uid())) WITH CHECK (EXISTS (SELECT 1 FROM public.items i WHERE i.id = item_id AND i.owner_id = auth.uid()));

-- Availability blocks
CREATE TABLE public.availability_blocks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id UUID NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (end_date >= start_date)
);
CREATE INDEX ON public.availability_blocks(item_id);
GRANT SELECT, INSERT, DELETE ON public.availability_blocks TO authenticated;
GRANT SELECT ON public.availability_blocks TO anon;
GRANT ALL ON public.availability_blocks TO service_role;
ALTER TABLE public.availability_blocks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Blocks public read" ON public.availability_blocks FOR SELECT USING (true);
CREATE POLICY "Owners manage blocks" ON public.availability_blocks FOR ALL USING (EXISTS (SELECT 1 FROM public.items i WHERE i.id = item_id AND i.owner_id = auth.uid())) WITH CHECK (EXISTS (SELECT 1 FROM public.items i WHERE i.id = item_id AND i.owner_id = auth.uid()));

-- Bookings
CREATE TABLE public.bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id UUID NOT NULL REFERENCES public.items(id) ON DELETE CASCADE,
  renter_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  total_days INT NOT NULL,
  total_cost NUMERIC(10,2) NOT NULL,
  deposit NUMERIC(10,2) NOT NULL DEFAULT 0,
  status public.booking_status NOT NULL DEFAULT 'pending',
  payment_method public.payment_method NOT NULL DEFAULT 'cash',
  payment_status public.payment_status NOT NULL DEFAULT 'unpaid',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (end_date >= start_date),
  CHECK (renter_id <> owner_id)
);
CREATE INDEX ON public.bookings(item_id);
CREATE INDEX ON public.bookings(renter_id);
CREATE INDEX ON public.bookings(owner_id);
CREATE INDEX ON public.bookings(status);
GRANT SELECT, INSERT, UPDATE ON public.bookings TO authenticated;
GRANT ALL ON public.bookings TO service_role;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Booking parties view" ON public.bookings FOR SELECT USING (auth.uid()=renter_id OR auth.uid()=owner_id OR public.has_role(auth.uid(),'admin'));
CREATE POLICY "Verified renters create" ON public.bookings FOR INSERT WITH CHECK (auth.uid()=renter_id AND public.is_verified(auth.uid()));
CREATE POLICY "Parties update bookings" ON public.bookings FOR UPDATE USING (auth.uid()=renter_id OR auth.uid()=owner_id OR public.has_role(auth.uid(),'admin'));

-- Conflict prevention trigger
CREATE OR REPLACE FUNCTION public.check_booking_conflict()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.status IN ('approved','active') THEN
    IF EXISTS (
      SELECT 1 FROM public.bookings b
      WHERE b.item_id = NEW.item_id
        AND b.id <> NEW.id
        AND b.status IN ('approved','active')
        AND b.start_date <= NEW.end_date
        AND b.end_date >= NEW.start_date
    ) THEN
      RAISE EXCEPTION 'Booking conflict: item already booked for selected dates';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER bookings_conflict BEFORE INSERT OR UPDATE ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.check_booking_conflict();

-- Reviews
CREATE TABLE public.reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
  reviewer_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  reviewee_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  item_id UUID REFERENCES public.items(id) ON DELETE CASCADE,
  direction public.review_direction NOT NULL,
  rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (booking_id, reviewer_id)
);
CREATE INDEX ON public.reviews(reviewee_id);
CREATE INDEX ON public.reviews(item_id);
GRANT SELECT, INSERT ON public.reviews TO authenticated;
GRANT SELECT ON public.reviews TO anon;
GRANT ALL ON public.reviews TO service_role;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Reviews public read" ON public.reviews FOR SELECT USING (true);
CREATE POLICY "Parties create reviews" ON public.reviews FOR INSERT WITH CHECK (
  auth.uid() = reviewer_id AND
  EXISTS (SELECT 1 FROM public.bookings b WHERE b.id = booking_id AND b.status='completed' AND (b.renter_id=auth.uid() OR b.owner_id=auth.uid()))
);

-- Update item rating on review
CREATE OR REPLACE FUNCTION public.update_item_rating()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NEW.item_id IS NOT NULL THEN
    UPDATE public.items SET
      avg_rating = COALESCE((SELECT AVG(rating)::numeric(3,2) FROM public.reviews WHERE item_id = NEW.item_id),0),
      review_count = (SELECT COUNT(*) FROM public.reviews WHERE item_id = NEW.item_id)
    WHERE id = NEW.item_id;
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER reviews_update_rating AFTER INSERT ON public.reviews
  FOR EACH ROW EXECUTE FUNCTION public.update_item_rating();

-- Damage reports
CREATE TABLE public.damage_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  description TEXT NOT NULL,
  amount_deducted NUMERIC(10,2) NOT NULL DEFAULT 0,
  photo_urls TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.damage_reports(booking_id);
GRANT SELECT, INSERT ON public.damage_reports TO authenticated;
GRANT ALL ON public.damage_reports TO service_role;
ALTER TABLE public.damage_reports ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Parties view damage" ON public.damage_reports FOR SELECT USING (
  EXISTS (SELECT 1 FROM public.bookings b WHERE b.id=booking_id AND (b.renter_id=auth.uid() OR b.owner_id=auth.uid())) OR public.has_role(auth.uid(),'admin')
);
CREATE POLICY "Owners create damage" ON public.damage_reports FOR INSERT WITH CHECK (auth.uid() = owner_id);

-- Notifications
CREATE TABLE public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT,
  link TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON public.notifications(user_id, is_read);
GRANT SELECT, INSERT, UPDATE ON public.notifications TO authenticated;
GRANT ALL ON public.notifications TO service_role;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users view own notifications" ON public.notifications FOR SELECT USING (auth.uid()=user_id);
CREATE POLICY "Users update own notifications" ON public.notifications FOR UPDATE USING (auth.uid()=user_id);
CREATE POLICY "System inserts notifications" ON public.notifications FOR INSERT WITH CHECK (true);

-- updated_at trigger generic
CREATE OR REPLACE FUNCTION public.touch_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END $$;
CREATE TRIGGER trg_profiles_updated BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER trg_items_updated BEFORE UPDATE ON public.items FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER trg_bookings_updated BEFORE UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

-- Seed categories
INSERT INTO public.categories (id, parent_id, name_en, name_ar, slug) VALUES
  ('11111111-1111-1111-1111-111111111111', NULL, 'Electronics', 'إلكترونيات', 'electronics'),
  ('22222222-2222-2222-2222-222222222222', NULL, 'Sports', 'رياضة', 'sports'),
  ('33333333-3333-3333-3333-333333333333', NULL, 'Tools', 'أدوات', 'tools'),
  ('44444444-4444-4444-4444-444444444444', NULL, 'Outdoors', 'تخييم', 'outdoors'),
  ('55555555-5555-5555-5555-555555555555', NULL, 'Gaming', 'ألعاب', 'gaming');
INSERT INTO public.categories (parent_id, name_en, name_ar, slug) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Cameras', 'كاميرات', 'cameras'),
  ('11111111-1111-1111-1111-111111111111', 'Laptops', 'لابتوبات', 'laptops'),
  ('11111111-1111-1111-1111-111111111111', 'Phones', 'هواتف', 'phones'),
  ('22222222-2222-2222-2222-222222222222', 'Football', 'كرة قدم', 'football'),
  ('22222222-2222-2222-2222-222222222222', 'Gym Equipment', 'معدات رياضية', 'gym'),
  ('33333333-3333-3333-3333-333333333333', 'Power Tools', 'أدوات كهربائية', 'power-tools'),
  ('44444444-4444-4444-4444-444444444444', 'Tents', 'خيام', 'tents'),
  ('55555555-5555-5555-5555-555555555555', 'Consoles', 'أجهزة ألعاب', 'consoles');
