-- Migration: Create guests table
-- Guest/patient management for hotel and therapy

-- Create salutation enum
CREATE TYPE public.salutation AS ENUM ('herr', 'frau', 'divers');

-- Create guests table
CREATE TABLE public.guests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,

    -- Personal information
    salutation public.salutation,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    date_of_birth DATE,
    nationality TEXT DEFAULT 'AT',

    -- Contact information
    email TEXT,
    phone TEXT,
    mobile TEXT,

    -- Address
    street TEXT,
    postal_code TEXT,
    city TEXT,
    country TEXT DEFAULT 'AT',

    -- Insurance information (for therapy billing)
    insurance_provider TEXT,  -- ÖGK, SVS, etc.
    insurance_number TEXT,

    -- Preferences and notes
    dietary_requirements TEXT,
    allergies TEXT,
    notes TEXT,
    vip BOOLEAN DEFAULT false,

    -- Status
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Add comment
COMMENT ON TABLE public.guests IS 'Hotel guests and therapy patients';

-- Create indexes
CREATE INDEX idx_guests_hotel ON public.guests(hotel_id);
CREATE INDEX idx_guests_name ON public.guests(hotel_id, last_name, first_name);
CREATE INDEX idx_guests_email ON public.guests(email) WHERE email IS NOT NULL;
CREATE INDEX idx_guests_insurance ON public.guests(insurance_number) WHERE insurance_number IS NOT NULL;
CREATE INDEX idx_guests_active ON public.guests(hotel_id, is_active) WHERE is_active = true;

-- Enable RLS
ALTER TABLE public.guests ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER set_guests_updated_at
    BEFORE UPDATE ON public.guests
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- ============================================
-- RLS POLICIES FOR GUESTS
-- ============================================

-- Staff can view guests in their hotels
CREATE POLICY "Staff can view hotel guests"
    ON public.guests
    FOR SELECT
    USING (hotel_id IN (SELECT public.get_user_hotels(auth.uid())));

-- Reception, managers, and admins can manage guests
CREATE POLICY "Reception can manage guests"
    ON public.guests
    FOR ALL
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['admin', 'manager', 'reception']::public.user_role[])
    );

-- Therapists can view and update guests (for medical notes)
CREATE POLICY "Therapists can update guests"
    ON public.guests
    FOR UPDATE
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['therapist']::public.user_role[])
    );
