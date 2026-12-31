-- Migration: Update reservations for proper availability checking
-- - Add use_as_single field for single occupancy of double rooms
-- - Fix room availability check to allow same-day turnover

-- Add use_as_single field
ALTER TABLE public.reservations
ADD COLUMN use_as_single BOOLEAN DEFAULT false;

COMMENT ON COLUMN public.reservations.use_as_single IS 'Use a multi-person room as single occupancy';

-- Update room availability check function
-- Allows same-day turnover: departure day can equal arrival day of another reservation
-- because checkout is before noon and check-in is in the afternoon
CREATE OR REPLACE FUNCTION public.check_room_availability(
    p_room_id UUID,
    p_check_in DATE,
    p_check_out DATE,
    p_exclude_reservation_id UUID DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
    -- A room is NOT available if there's an overlapping reservation
    -- Overlap occurs when: existing.check_in < new.check_out AND existing.check_out > new.check_in
    --
    -- For same-day turnover, we use < and > (not <= and >=) so that:
    -- - Reservation A: Jan 1-5 (checkout Jan 5)
    -- - Reservation B: Jan 5-8 (checkin Jan 5)
    -- These do NOT overlap because: 5 < 8 (true) AND 5 > 5 (false) = false
    RETURN NOT EXISTS (
        SELECT 1 FROM public.reservations
        WHERE room_id = p_room_id
        AND status NOT IN ('cancelled', 'no_show', 'checked_out')
        AND (p_exclude_reservation_id IS NULL OR id != p_exclude_reservation_id)
        AND check_in_date < p_check_out  -- existing starts before new ends
        AND check_out_date > p_check_in  -- existing ends after new starts
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get conflicting reservations for a room in a date range
CREATE OR REPLACE FUNCTION public.get_room_conflicts(
    p_room_id UUID,
    p_check_in DATE,
    p_check_out DATE,
    p_exclude_reservation_id UUID DEFAULT NULL
)
RETURNS TABLE (
    reservation_id UUID,
    reservation_number TEXT,
    guest_name TEXT,
    check_in_date DATE,
    check_out_date DATE,
    status public.reservation_status
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        r.id,
        r.reservation_number,
        g.first_name || ' ' || g.last_name,
        r.check_in_date,
        r.check_out_date,
        r.status
    FROM public.reservations r
    JOIN public.guests g ON g.id = r.guest_id
    WHERE r.room_id = p_room_id
    AND r.status NOT IN ('cancelled', 'no_show', 'checked_out')
    AND (p_exclude_reservation_id IS NULL OR r.id != p_exclude_reservation_id)
    AND r.check_in_date < p_check_out
    AND r.check_out_date > p_check_in
    ORDER BY r.check_in_date;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Add constraint trigger to prevent double-booking
CREATE OR REPLACE FUNCTION public.validate_reservation_availability()
RETURNS TRIGGER AS $$
BEGIN
    -- Only check if room is assigned
    IF NEW.room_id IS NOT NULL THEN
        -- Skip check for cancelled/no_show reservations
        IF NEW.status NOT IN ('cancelled', 'no_show', 'checked_out') THEN
            IF NOT public.check_room_availability(
                NEW.room_id,
                NEW.check_in_date,
                NEW.check_out_date,
                NEW.id  -- Exclude current reservation when updating
            ) THEN
                RAISE EXCEPTION 'Room is not available for the selected dates. Another reservation exists.';
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for insert and update
DROP TRIGGER IF EXISTS trigger_validate_reservation_availability ON public.reservations;
CREATE TRIGGER trigger_validate_reservation_availability
    BEFORE INSERT OR UPDATE ON public.reservations
    FOR EACH ROW
    EXECUTE FUNCTION public.validate_reservation_availability();
