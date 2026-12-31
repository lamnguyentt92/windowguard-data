-- Migration: Add functions for occupancy calendar and reservation workflow
-- Functions:
-- 1. get_occupancy_data: Returns all rooms with reservations for a date range
-- 2. get_available_rooms: Returns rooms available for a specific date range
-- 3. get_guest_reservations: Returns all reservations for a guest

-- Function to get occupancy data for the calendar view
-- Returns all rooms with their reservations in the specified date range
CREATE OR REPLACE FUNCTION public.get_occupancy_data(
    p_hotel_id UUID,
    p_start_date DATE,
    p_end_date DATE
)
RETURNS TABLE (
    room_id UUID,
    room_number TEXT,
    room_type_name TEXT,
    floor INTEGER,
    reservation_id UUID,
    reservation_number TEXT,
    guest_id UUID,
    guest_name TEXT,
    check_in_date DATE,
    check_out_date DATE,
    status public.reservation_status
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        rm.id AS room_id,
        rm.room_number,
        rt.name AS room_type_name,
        rm.floor,
        res.id AS reservation_id,
        res.reservation_number,
        res.guest_id,
        g.first_name || ' ' || g.last_name AS guest_name,
        res.check_in_date,
        res.check_out_date,
        res.status
    FROM public.rooms rm
    JOIN public.room_types rt ON rt.id = rm.room_type_id
    LEFT JOIN public.reservations res ON res.room_id = rm.id
        AND res.status NOT IN ('cancelled', 'no_show')
        AND res.check_in_date < p_end_date
        AND res.check_out_date > p_start_date
    LEFT JOIN public.guests g ON g.id = res.guest_id
    WHERE rm.hotel_id = p_hotel_id
    AND rm.is_active = true
    ORDER BY rm.room_number, res.check_in_date;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION public.get_occupancy_data IS 'Returns all rooms with their reservations for a date range, used for the occupancy calendar';

-- Function to get available rooms for a date range
-- Returns rooms that have no overlapping reservations
CREATE OR REPLACE FUNCTION public.get_available_rooms(
    p_hotel_id UUID,
    p_check_in DATE,
    p_check_out DATE
)
RETURNS TABLE (
    room_id UUID,
    room_number TEXT,
    room_type_id UUID,
    room_type_name TEXT,
    floor INTEGER,
    capacity_adults INTEGER,
    capacity_children INTEGER,
    base_price_per_night NUMERIC,
    amenities JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        rm.id AS room_id,
        rm.room_number,
        rt.id AS room_type_id,
        rt.name AS room_type_name,
        rm.floor,
        rt.capacity_adults,
        rt.capacity_children,
        rt.base_price_per_night,
        rt.amenities
    FROM public.rooms rm
    JOIN public.room_types rt ON rt.id = rm.room_type_id
    WHERE rm.hotel_id = p_hotel_id
    AND rm.is_active = true
    AND rt.is_active = true
    AND rm.status NOT IN ('maintenance', 'blocked')
    AND NOT EXISTS (
        SELECT 1 FROM public.reservations res
        WHERE res.room_id = rm.id
        AND res.status NOT IN ('cancelled', 'no_show', 'checked_out')
        AND res.check_in_date < p_check_out
        AND res.check_out_date > p_check_in
    )
    ORDER BY rt.sort_order, rm.room_number;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION public.get_available_rooms IS 'Returns all available rooms for a specific date range';

-- Function to get all reservations for a guest
-- Returns both past and future reservations
CREATE OR REPLACE FUNCTION public.get_guest_reservations(
    p_guest_id UUID
)
RETURNS TABLE (
    reservation_id UUID,
    reservation_number TEXT,
    room_id UUID,
    room_number TEXT,
    room_type_name TEXT,
    check_in_date DATE,
    check_out_date DATE,
    actual_check_in TIMESTAMPTZ,
    actual_check_out TIMESTAMPTZ,
    status public.reservation_status,
    payment_status public.payment_status,
    total_amount NUMERIC,
    paid_amount NUMERIC,
    created_at TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        res.id AS reservation_id,
        res.reservation_number,
        rm.id AS room_id,
        rm.room_number,
        rt.name AS room_type_name,
        res.check_in_date,
        res.check_out_date,
        res.actual_check_in,
        res.actual_check_out,
        res.status,
        res.payment_status,
        res.total_amount,
        res.paid_amount,
        res.created_at
    FROM public.reservations res
    LEFT JOIN public.rooms rm ON rm.id = res.room_id
    LEFT JOIN public.room_types rt ON rt.id = rm.room_type_id
    WHERE res.guest_id = p_guest_id
    ORDER BY res.check_in_date DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION public.get_guest_reservations IS 'Returns all reservations (past and future) for a specific guest';
