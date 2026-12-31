-- Migration: Create RLS policies for multi-tenant security
-- All policies use the user_hotel_roles to determine access

-- ============================================
-- PROFILES POLICIES
-- ============================================

-- Users can view their own profile
CREATE POLICY "Users can view own profile"
    ON public.profiles
    FOR SELECT
    USING (auth.uid() = id);

-- Users can update their own profile
CREATE POLICY "Users can update own profile"
    ON public.profiles
    FOR UPDATE
    USING (auth.uid() = id);

-- Admins and managers can view profiles of users in their hotels
CREATE POLICY "Admins can view hotel user profiles"
    ON public.profiles
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.user_hotel_roles uhr1
            JOIN public.user_hotel_roles uhr2 ON uhr1.hotel_id = uhr2.hotel_id
            WHERE uhr1.user_id = auth.uid()
            AND uhr1.role IN ('admin', 'manager')
            AND uhr2.user_id = profiles.id
            AND uhr1.is_active = true
            AND uhr2.is_active = true
        )
    );

-- ============================================
-- HOTELS POLICIES
-- ============================================

-- Users can view hotels they have access to
CREATE POLICY "Users can view their hotels"
    ON public.hotels
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.user_hotel_roles
            WHERE user_hotel_roles.hotel_id = hotels.id
            AND user_hotel_roles.user_id = auth.uid()
            AND user_hotel_roles.is_active = true
        )
    );

-- Only admins can insert hotels
CREATE POLICY "Admins can create hotels"
    ON public.hotels
    FOR INSERT
    WITH CHECK (public.user_is_admin(auth.uid()));

-- Only admins can update hotels
CREATE POLICY "Admins can update hotels"
    ON public.hotels
    FOR UPDATE
    USING (public.user_is_admin(auth.uid()));

-- ============================================
-- USER_HOTEL_ROLES POLICIES
-- ============================================

-- Users can see their own role assignments
CREATE POLICY "Users can view own roles"
    ON public.user_hotel_roles
    FOR SELECT
    USING (user_id = auth.uid());

-- Note: "Admins can view hotel roles" policy removed due to recursive RLS issue
-- Admins/managers can view their own roles via "Users can view own roles" policy

-- Only admins can insert role assignments
CREATE POLICY "Admins can create roles"
    ON public.user_hotel_roles
    FOR INSERT
    WITH CHECK (
        public.user_is_admin(auth.uid())
        OR public.user_has_role(auth.uid(), hotel_id, ARRAY['manager']::public.user_role[])
    );

-- Only admins can update role assignments
CREATE POLICY "Admins can update roles"
    ON public.user_hotel_roles
    FOR UPDATE
    USING (
        public.user_is_admin(auth.uid())
        OR public.user_has_role(auth.uid(), hotel_id, ARRAY['manager']::public.user_role[])
    );

-- Only admins can delete role assignments
CREATE POLICY "Admins can delete roles"
    ON public.user_hotel_roles
    FOR DELETE
    USING (public.user_is_admin(auth.uid()));
