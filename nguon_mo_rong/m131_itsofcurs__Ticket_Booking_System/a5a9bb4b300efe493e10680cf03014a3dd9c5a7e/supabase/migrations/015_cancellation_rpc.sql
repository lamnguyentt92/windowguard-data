-- ============================================================
-- Migration 015: process_cancellation RPC
-- ============================================================

CREATE OR REPLACE FUNCTION process_cancellation(p_booking_id UUID, p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_booking RECORD;
    v_seat RECORD;
    v_waitlist_entry RECORD;
    v_offer_token TEXT;
    v_offers_created JSONB := '[]'::JSONB;
    v_offer_ttl_minutes INT;
BEGIN
    -- 1. Verify booking exists and user_id=p_user_id (ownership)
    SELECT * INTO v_booking
    FROM bookings
    WHERE id = p_booking_id AND user_id = p_user_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'BOOKING_NOT_FOUND');
    END IF;

    -- 2. Verify status=CONFIRMED (not already cancelled)
    IF v_booking.status != 'CONFIRMED' THEN
        RETURN jsonb_build_object('success', false, 'error', 'BOOKING_NOT_CONFIRMED');
    END IF;

    -- Get offer TTL from env or default to 30
    BEGIN
        v_offer_ttl_minutes := current_setting('app.settings.offer_ttl_minutes')::INT;
    EXCEPTION WHEN OTHERS THEN
        v_offer_ttl_minutes := 30;
    END;

    -- 3. UPDATE bookings SET status=CANCELLED, cancelled_at=now()
    UPDATE bookings
    SET status = 'CANCELLED', updated_at = now()
    WHERE id = p_booking_id;

    -- 4. For each seat in booking_seats:
    FOR v_seat IN
        SELECT bs.show_seat_id, ss.show_id, ss.venue_category_id
        FROM booking_seats bs
        JOIN show_seats ss ON bs.show_seat_id = ss.id
        WHERE bs.booking_id = p_booking_id
        FOR UPDATE OF ss
    LOOP
        -- Check waitlist_entries WHERE show_id=X, category_id=Y, status=WAITING ORDER BY created_at ASC LIMIT 1 FOR UPDATE
        SELECT * INTO v_waitlist_entry
        FROM waitlist_entries
        WHERE show_id = v_seat.show_id 
          AND category_id = v_seat.venue_category_id 
          AND status = 'WAITING'
        ORDER BY created_at ASC
        LIMIT 1
        FOR UPDATE SKIP LOCKED;

        IF FOUND THEN
            -- Generate a new waitlist_offers entry
            v_offer_token := encode(gen_random_bytes(32), 'hex');
            
            INSERT INTO waitlist_offers (entry_id, show_seat_id, offer_token, expires_at)
            VALUES (v_waitlist_entry.id, v_seat.show_seat_id, v_offer_token, now() + (v_offer_ttl_minutes * interval '1 minute'));
            
            -- UPDATE waitlist_entries status=OFFERED
            UPDATE waitlist_entries
            SET status = 'OFFERED', updated_at = now()
            WHERE id = v_waitlist_entry.id;
            
            -- UPDATE show_seats status=OFFERED
            UPDATE show_seats
            SET status = 'OFFERED', updated_at = now()
            WHERE id = v_seat.show_seat_id;

            -- Append to offers list
            v_offers_created := v_offers_created || jsonb_build_object(
                'entry_id', v_waitlist_entry.id,
                'offer_token', v_offer_token
            );
        ELSE
            -- If not found: UPDATE show_seats status=AVAILABLE
            UPDATE show_seats
            SET status = 'AVAILABLE', updated_at = now()
            WHERE id = v_seat.show_seat_id;
        END IF;
    END LOOP;

    -- Return success
    RETURN jsonb_build_object(
        'success', true, 
        'cancelled', true, 
        'offers_created', v_offers_created
    );
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$$;
