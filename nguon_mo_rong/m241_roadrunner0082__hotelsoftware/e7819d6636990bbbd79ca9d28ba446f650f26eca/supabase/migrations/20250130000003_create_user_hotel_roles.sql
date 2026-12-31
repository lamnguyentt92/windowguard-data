-- Migration: Create user roles system
-- Role assignments per hotel for multi-tenant access control

-- Create role enum
CREATE TYPE public.user_role AS ENUM (
    'admin',       -- System-wide admin
    'manager',     -- Hotel manager
    'reception',   -- Front desk
    'therapist',   -- Therapy staff
    'accountant',  -- Finance/billing
    'housekeeper', -- Housekeeping staff
    'maintenance', -- Maintenance staff
    'waiter'       -- Restaurant service
);

-- Create user_hotel_roles table (junction table for user-hotel-role)
CREATE TABLE public.user_hotel_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    role public.user_role NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),

    -- A user can only have one role per hotel
    UNIQUE(user_id, hotel_id, role)
);

-- Add comment
COMMENT ON TABLE public.user_hotel_roles IS 'User role assignments per hotel for multi-tenant access control';

-- Create indexes
CREATE INDEX idx_user_hotel_roles_user ON public.user_hotel_roles(user_id);
CREATE INDEX idx_user_hotel_roles_hotel ON public.user_hotel_roles(hotel_id);
CREATE INDEX idx_user_hotel_roles_active ON public.user_hotel_roles(is_active) WHERE is_active = true;

-- Enable RLS
ALTER TABLE public.user_hotel_roles ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER set_user_hotel_roles_updated_at
    BEFORE UPDATE ON public.user_hotel_roles
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- Helper function: Check if user has role in hotel
CREATE OR REPLACE FUNCTION public.user_has_role(
    p_user_id UUID,
    p_hotel_id UUID,
    p_roles public.user_role[]
)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.user_hotel_roles
        WHERE user_id = p_user_id
        AND hotel_id = p_hotel_id
        AND role = ANY(p_roles)
        AND is_active = true
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function: Check if user is admin
CREATE OR REPLACE FUNCTION public.user_is_admin(p_user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.user_hotel_roles
        WHERE user_id = p_user_id
        AND role = 'admin'
        AND is_active = true
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function: Get user's hotels
CREATE OR REPLACE FUNCTION public.get_user_hotels(p_user_id UUID)
RETURNS SETOF UUID AS $$
BEGIN
    RETURN QUERY
    SELECT DISTINCT hotel_id
    FROM public.user_hotel_roles
    WHERE user_id = p_user_id
    AND is_active = true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
