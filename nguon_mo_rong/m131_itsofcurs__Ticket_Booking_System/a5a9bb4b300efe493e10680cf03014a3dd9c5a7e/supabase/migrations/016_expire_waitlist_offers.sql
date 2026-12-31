-- Migration 016: Expire Waitlist Offers RPC

CREATE OR REPLACE FUNCTION expire_waitlist_offers()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_offer RECORD;
    v_next_entry RECORD;
    v_new_offer_token TEXT;
BEGIN
    -- Cursor over expired offers
    FOR v_offer IN 
        SELECT wo.id as offer_id, wo.entry_id, wo.show_seat_id, we.show_id, we.category_id
        FROM waitlist_offers wo
        JOIN waitlist_entries we ON we.id = wo.entry_id
        WHERE wo.status = 'PENDING' AND wo.expires_at <= now()
        FOR UPDATE OF wo
    LOOP
        -- Mark old offer and entry as EXPIRED
        UPDATE waitlist_offers SET status = 'EXPIRED', updated_at = now() WHERE id = v_offer.offer_id;
        UPDATE waitlist_entries SET status = 'EXPIRED', updated_at = now() WHERE id = v_offer.entry_id;

        -- Find next person in queue
        SELECT * INTO v_next_entry
        FROM waitlist_entries
        WHERE show_id = v_offer.show_id 
          AND category_id = v_offer.category_id 
          AND status = 'WAITING'
        ORDER BY created_at ASC
        LIMIT 1
        FOR UPDATE;

        IF FOUND THEN
            -- Create offer for next person
            v_new_offer_token := encode(gen_random_bytes(32), 'hex');
            
            UPDATE waitlist_entries SET status = 'OFFERED', updated_at = now() WHERE id = v_next_entry.id;
            
            INSERT INTO waitlist_offers (
                entry_id,
                show_seat_id,
                offer_token,
                status,
                expires_at,
                email_sent
            ) VALUES (
                v_next_entry.id,
                v_offer.show_seat_id,
                v_new_offer_token,
                'PENDING',
                now() + interval '30 minutes',
                FALSE
            );
        ELSE
            -- No one waiting, release seat
            UPDATE show_seats 
            SET status = 'AVAILABLE', updated_at = now() 
            WHERE id = v_offer.show_seat_id;
        END IF;
    END LOOP;
END;
$$;

-- Note: The cron job itself is scheduled in 013_cron_jobs.sql.
