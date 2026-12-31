-- Migration: Verify and fix reservation data
-- Ensures reservations have valid room_ids and are for the correct hotel

DO $$
DECLARE
    v_hotel_id UUID;
    v_orphan_count INT;
    v_res RECORD;
    v_new_room_id UUID;
BEGIN
    -- Get the hotel
    SELECT id INTO v_hotel_id FROM public.hotels WHERE name = 'Kur-Hotel Alpenblick' LIMIT 1;
    IF v_hotel_id IS NULL THEN
        RAISE NOTICE 'Hotel Kur-Hotel Alpenblick not found';
        RETURN;
    END IF;

    RAISE NOTICE 'Checking reservations for hotel %', v_hotel_id;

    -- Check for orphaned reservations (room_id doesn't exist or is for wrong hotel)
    SELECT COUNT(*) INTO v_orphan_count
    FROM public.reservations res
    WHERE res.hotel_id = v_hotel_id
    AND (
        res.room_id IS NULL
        OR NOT EXISTS (
            SELECT 1 FROM public.rooms rm
            WHERE rm.id = res.room_id AND rm.hotel_id = v_hotel_id
        )
    );

    RAISE NOTICE 'Found % reservations with invalid room references', v_orphan_count;

    -- Fix orphaned reservations by assigning available rooms
    FOR v_res IN
        SELECT res.id, res.reservation_number, res.check_in_date, res.check_out_date
        FROM public.reservations res
        WHERE res.hotel_id = v_hotel_id
        AND (
            res.room_id IS NULL
            OR NOT EXISTS (
                SELECT 1 FROM public.rooms rm
                WHERE rm.id = res.room_id AND rm.hotel_id = v_hotel_id
            )
        )
    LOOP
        -- Find an available room for this reservation's dates
        SELECT rm.id INTO v_new_room_id
        FROM public.rooms rm
        WHERE rm.hotel_id = v_hotel_id
        AND rm.is_active = true
        AND NOT EXISTS (
            SELECT 1 FROM public.reservations other_res
            WHERE other_res.room_id = rm.id
            AND other_res.id != v_res.id
            AND other_res.status NOT IN ('cancelled', 'no_show')
            AND other_res.check_in_date < v_res.check_out_date
            AND other_res.check_out_date > v_res.check_in_date
        )
        LIMIT 1;

        IF v_new_room_id IS NOT NULL THEN
            UPDATE public.reservations
            SET room_id = v_new_room_id
            WHERE id = v_res.id;

            RAISE NOTICE 'Fixed reservation % by assigning room %', v_res.reservation_number, v_new_room_id;
        ELSE
            RAISE NOTICE 'Could not find available room for reservation %', v_res.reservation_number;
        END IF;
    END LOOP;

    -- Log final state
    RAISE NOTICE 'Reservation fix completed';
END $$;
