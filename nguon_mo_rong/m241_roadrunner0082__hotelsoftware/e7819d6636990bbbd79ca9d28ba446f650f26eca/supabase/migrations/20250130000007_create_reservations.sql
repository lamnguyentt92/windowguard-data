-- Migration: Create reservations table
-- Booking and stay management

-- Create reservation status enum
CREATE TYPE public.reservation_status AS ENUM (
    'pending',      -- Reservation created, not confirmed
    'confirmed',    -- Confirmed reservation
    'checked_in',   -- Guest has arrived
    'checked_out',  -- Guest has departed
    'cancelled',    -- Reservation cancelled
    'no_show'       -- Guest did not arrive
);

-- Create payment status enum
CREATE TYPE public.payment_status AS ENUM (
    'pending',      -- No payment yet
    'partial',      -- Partial payment received
    'paid',         -- Fully paid
    'refunded'      -- Payment refunded
);

-- Create reservations table
CREATE TABLE public.reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE RESTRICT,
    room_id UUID REFERENCES public.rooms(id) ON DELETE SET NULL,

    -- Booking details
    reservation_number TEXT NOT NULL,
    check_in_date DATE NOT NULL,
    check_out_date DATE NOT NULL,
    actual_check_in TIMESTAMPTZ,
    actual_check_out TIMESTAMPTZ,

    -- Guest count
    adults INTEGER NOT NULL DEFAULT 1,
    children INTEGER NOT NULL DEFAULT 0,

    -- Status
    status public.reservation_status NOT NULL DEFAULT 'pending',
    payment_status public.payment_status NOT NULL DEFAULT 'pending',

    -- Pricing
    rate_per_night DECIMAL(10, 2) NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL,
    paid_amount DECIMAL(10, 2) DEFAULT 0,

    -- Source and notes
    source TEXT,  -- 'direct', 'phone', 'insurance', 'online'
    notes TEXT,
    special_requests TEXT,

    -- Audit
    created_by UUID REFERENCES public.profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),

    -- Constraints
    CONSTRAINT check_dates CHECK (check_out_date > check_in_date),
    CONSTRAINT check_guests CHECK (adults > 0)
);

-- Add comment
COMMENT ON TABLE public.reservations IS 'Room reservations and bookings';

-- Create unique reservation number per hotel
CREATE UNIQUE INDEX idx_reservations_number ON public.reservations(hotel_id, reservation_number);

-- Create indexes
CREATE INDEX idx_reservations_hotel ON public.reservations(hotel_id);
CREATE INDEX idx_reservations_guest ON public.reservations(guest_id);
CREATE INDEX idx_reservations_room ON public.reservations(room_id);
CREATE INDEX idx_reservations_dates ON public.reservations(hotel_id, check_in_date, check_out_date);
CREATE INDEX idx_reservations_status ON public.reservations(hotel_id, status);
CREATE INDEX idx_reservations_checkin ON public.reservations(hotel_id, check_in_date, status)
    WHERE status IN ('confirmed', 'pending');
CREATE INDEX idx_reservations_checkout ON public.reservations(hotel_id, check_out_date, status)
    WHERE status = 'checked_in';

-- Enable RLS
ALTER TABLE public.reservations ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER set_reservations_updated_at
    BEFORE UPDATE ON public.reservations
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- Function to generate reservation number
CREATE OR REPLACE FUNCTION public.generate_reservation_number(p_hotel_id UUID)
RETURNS TEXT AS $$
DECLARE
    v_year TEXT;
    v_count INTEGER;
    v_number TEXT;
BEGIN
    v_year := TO_CHAR(CURRENT_DATE, 'YY');

    SELECT COUNT(*) + 1 INTO v_count
    FROM public.reservations
    WHERE hotel_id = p_hotel_id
    AND created_at >= DATE_TRUNC('year', CURRENT_DATE);

    v_number := 'R' || v_year || '-' || LPAD(v_count::TEXT, 5, '0');

    RETURN v_number;
END;
$$ LANGUAGE plpgsql;

-- Trigger to auto-generate reservation number
CREATE OR REPLACE FUNCTION public.set_reservation_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.reservation_number IS NULL OR NEW.reservation_number = '' THEN
        NEW.reservation_number := public.generate_reservation_number(NEW.hotel_id);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_reservation_number
    BEFORE INSERT ON public.reservations
    FOR EACH ROW
    EXECUTE FUNCTION public.set_reservation_number();

-- Function to check room availability
CREATE OR REPLACE FUNCTION public.check_room_availability(
    p_room_id UUID,
    p_check_in DATE,
    p_check_out DATE,
    p_exclude_reservation_id UUID DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN NOT EXISTS (
        SELECT 1 FROM public.reservations
        WHERE room_id = p_room_id
        AND status NOT IN ('cancelled', 'no_show', 'checked_out')
        AND (p_exclude_reservation_id IS NULL OR id != p_exclude_reservation_id)
        AND check_in_date < p_check_out
        AND check_out_date > p_check_in
    );
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- RLS POLICIES FOR RESERVATIONS
-- ============================================

-- Staff can view reservations in their hotels
CREATE POLICY "Staff can view hotel reservations"
    ON public.reservations
    FOR SELECT
    USING (hotel_id IN (SELECT public.get_user_hotels(auth.uid())));

-- Reception, managers, and admins can manage reservations
CREATE POLICY "Reception can manage reservations"
    ON public.reservations
    FOR ALL
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['admin', 'manager', 'reception']::public.user_role[])
    );
