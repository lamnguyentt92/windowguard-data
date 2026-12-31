-- Migration: Add mock reservations for testing the occupancy calendar
-- Uses rooms that don't have existing reservations

DO $$
DECLARE
    v_hotel_id UUID;
    v_guest_mueller_hans UUID;
    v_guest_schmidt_peter UUID;
    v_guest_weber_thomas UUID;
    v_guest_fischer_julia UUID;
    v_room_id UUID;
    v_existing_count INT;
BEGIN
    -- Get the hotel
    SELECT id INTO v_hotel_id FROM public.hotels WHERE name = 'Kur-Hotel Alpenblick' LIMIT 1;
    IF v_hotel_id IS NULL THEN
        RAISE NOTICE 'Hotel not found, skipping mock reservations';
        RETURN;
    END IF;

    -- Check if there are already reservations
    SELECT COUNT(*) INTO v_existing_count FROM public.reservations WHERE hotel_id = v_hotel_id;
    IF v_existing_count > 0 THEN
        RAISE NOTICE 'Reservations already exist (%), skipping mock data', v_existing_count;
        RETURN;
    END IF;

    -- Get some guests
    SELECT id INTO v_guest_mueller_hans FROM public.guests WHERE hotel_id = v_hotel_id AND last_name = 'Müller' AND first_name = 'Hans' LIMIT 1;
    SELECT id INTO v_guest_schmidt_peter FROM public.guests WHERE hotel_id = v_hotel_id AND last_name = 'Schmidt' AND first_name = 'Peter' LIMIT 1;
    SELECT id INTO v_guest_weber_thomas FROM public.guests WHERE hotel_id = v_hotel_id AND last_name = 'Weber' AND first_name = 'Thomas' LIMIT 1;
    SELECT id INTO v_guest_fischer_julia FROM public.guests WHERE hotel_id = v_hotel_id AND last_name = 'Fischer' AND first_name = 'Julia' LIMIT 1;

    IF v_guest_mueller_hans IS NULL THEN
        RAISE NOTICE 'Guests not found, skipping mock reservations';
        RETURN;
    END IF;

    -- Get an available room for each reservation
    -- Reservation 1: Hans Müller
    SELECT id INTO v_room_id FROM public.rooms WHERE hotel_id = v_hotel_id AND room_number LIKE '2%' LIMIT 1;
    IF v_room_id IS NOT NULL THEN
        INSERT INTO public.reservations (
            hotel_id, guest_id, room_id, check_in_date, check_out_date,
            adults, children, status, payment_status, rate_per_night, total_amount, source
        ) VALUES (
            v_hotel_id, v_guest_mueller_hans, v_room_id,
            CURRENT_DATE + 2, CURRENT_DATE + 7,
            2, 2, 'confirmed', 'pending', 120.00, 600.00, 'direct'
        );
    END IF;

    -- Reservation 2: Peter Schmidt (different room)
    IF v_guest_schmidt_peter IS NOT NULL THEN
        SELECT id INTO v_room_id FROM public.rooms
        WHERE hotel_id = v_hotel_id
        AND room_number LIKE '2%'
        AND id NOT IN (SELECT room_id FROM public.reservations WHERE room_id IS NOT NULL)
        LIMIT 1;

        IF v_room_id IS NOT NULL THEN
            INSERT INTO public.reservations (
                hotel_id, guest_id, room_id, check_in_date, check_out_date,
                adults, children, status, payment_status, rate_per_night, total_amount, source
            ) VALUES (
                v_hotel_id, v_guest_schmidt_peter, v_room_id,
                CURRENT_DATE + 5, CURRENT_DATE + 8,
                2, 0, 'confirmed', 'paid', 120.00, 360.00, 'direct'
            );
        END IF;
    END IF;

    -- Reservation 3: Thomas Weber (Einzelzimmer, already checked in)
    IF v_guest_weber_thomas IS NOT NULL THEN
        SELECT id INTO v_room_id FROM public.rooms
        WHERE hotel_id = v_hotel_id
        AND room_number LIKE '1%'
        AND id NOT IN (SELECT room_id FROM public.reservations WHERE room_id IS NOT NULL)
        LIMIT 1;

        IF v_room_id IS NOT NULL THEN
            INSERT INTO public.reservations (
                hotel_id, guest_id, room_id, check_in_date, check_out_date,
                adults, children, status, payment_status, rate_per_night, total_amount, source,
                actual_check_in
            ) VALUES (
                v_hotel_id, v_guest_weber_thomas, v_room_id,
                CURRENT_DATE - 1, CURRENT_DATE + 3,
                1, 0, 'checked_in', 'partial', 75.00, 300.00, 'booking.com',
                CURRENT_TIMESTAMP - INTERVAL '1 day'
            );
        END IF;
    END IF;

    -- Reservation 4: Julia Fischer (Suite)
    IF v_guest_fischer_julia IS NOT NULL THEN
        SELECT id INTO v_room_id FROM public.rooms
        WHERE hotel_id = v_hotel_id
        AND room_number LIKE '3%'
        AND id NOT IN (SELECT room_id FROM public.reservations WHERE room_id IS NOT NULL)
        LIMIT 1;

        IF v_room_id IS NOT NULL THEN
            INSERT INTO public.reservations (
                hotel_id, guest_id, room_id, check_in_date, check_out_date,
                adults, children, status, payment_status, rate_per_night, total_amount, source,
                special_requests
            ) VALUES (
                v_hotel_id, v_guest_fischer_julia, v_room_id,
                CURRENT_DATE + 10, CURRENT_DATE + 17,
                1, 0, 'pending', 'pending', 180.00, 1260.00, 'website',
                'Laktosefreie Milch bitte bereitstellen'
            );
        END IF;
    END IF;

    RAISE NOTICE 'Mock reservations created successfully';
END $$;
