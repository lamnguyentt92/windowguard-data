-- Migration: Move mock data to existing Kur-Hotel Alpenblick
-- Deletes the mock hotel and adds guests/relationships to the existing hotel

DO $$
DECLARE
    v_old_hotel_id UUID := '00000000-0000-0000-0000-000000000001';
    v_hotel_id UUID;
    v_guest_mueller_hans UUID;
    v_guest_mueller_anna UUID;
    v_guest_mueller_max UUID;
    v_guest_mueller_lisa UUID;
    v_guest_schmidt_peter UUID;
    v_guest_schmidt_maria UUID;
    v_guest_weber_thomas UUID;
    v_guest_fischer_julia UUID;
    v_guest_bauer_michael UUID;
    v_guest_wagner_sabine UUID;
BEGIN
    -- Get the existing Kur-Hotel Alpenblick
    SELECT id INTO v_hotel_id FROM public.hotels WHERE name = 'Kur-Hotel Alpenblick' LIMIT 1;

    IF v_hotel_id IS NULL THEN
        RAISE EXCEPTION 'Hotel Kur-Hotel Alpenblick not found';
    END IF;

    -- Delete all mock data from the old fake hotel
    DELETE FROM public.guest_relationships WHERE hotel_id = v_old_hotel_id;
    DELETE FROM public.guests WHERE hotel_id = v_old_hotel_id;
    DELETE FROM public.rooms WHERE hotel_id = v_old_hotel_id;
    DELETE FROM public.room_types WHERE hotel_id = v_old_hotel_id;
    DELETE FROM public.hotels WHERE id = v_old_hotel_id;

    RAISE NOTICE 'Deleted old mock hotel data';

    -- Generate guest UUIDs
    v_guest_mueller_hans := gen_random_uuid();
    v_guest_mueller_anna := gen_random_uuid();
    v_guest_mueller_max := gen_random_uuid();
    v_guest_mueller_lisa := gen_random_uuid();
    v_guest_schmidt_peter := gen_random_uuid();
    v_guest_schmidt_maria := gen_random_uuid();
    v_guest_weber_thomas := gen_random_uuid();
    v_guest_fischer_julia := gen_random_uuid();
    v_guest_bauer_michael := gen_random_uuid();
    v_guest_wagner_sabine := gen_random_uuid();

    -- Create guests for Kur-Hotel Alpenblick
    -- Familie Müller (Vater, Mutter, 2 Kinder)
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, mobile, street, postal_code, city, country, is_child, vip)
    VALUES
        (v_guest_mueller_hans, v_hotel_id, 'herr', 'Hans', 'Müller', '1975-03-15', 'hans.mueller@email.de', '+49 89 123456', '+49 170 1234567', 'Hauptstraße 10', '80331', 'München', 'Deutschland', false, true),
        (v_guest_mueller_anna, v_hotel_id, 'frau', 'Anna', 'Müller', '1978-07-22', 'anna.mueller@email.de', '+49 89 123456', '+49 170 7654321', 'Hauptstraße 10', '80331', 'München', 'Deutschland', false, false),
        (v_guest_mueller_max, v_hotel_id, 'herr', 'Max', 'Müller', '2012-05-10', NULL, NULL, NULL, 'Hauptstraße 10', '80331', 'München', 'Deutschland', true, false),
        (v_guest_mueller_lisa, v_hotel_id, 'frau', 'Lisa', 'Müller', '2015-11-03', NULL, NULL, NULL, 'Hauptstraße 10', '80331', 'München', 'Deutschland', true, false);

    -- Familie Schmidt (Ehepaar)
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, street, postal_code, city, country, is_child, vip, dietary_requirements)
    VALUES
        (v_guest_schmidt_peter, v_hotel_id, 'herr', 'Peter', 'Schmidt', '1968-09-28', 'p.schmidt@firma.de', '+49 30 987654', 'Berliner Allee 25', '10115', 'Berlin', 'Deutschland', false, false, 'Vegetarisch'),
        (v_guest_schmidt_maria, v_hotel_id, 'frau', 'Maria', 'Schmidt', '1970-12-05', 'm.schmidt@email.de', '+49 30 987654', 'Berliner Allee 25', '10115', 'Berlin', 'Deutschland', false, false, NULL);

    -- Einzelgäste
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, mobile, street, postal_code, city, country, is_child, vip, notes, allergies)
    VALUES
        (v_guest_weber_thomas, v_hotel_id, 'herr', 'Thomas', 'Weber', '1985-01-20', 'thomas.weber@business.com', '+49 711 555666', '+49 151 12345678', 'Königstraße 5', '70173', 'Stuttgart', 'Deutschland', false, false, 'Geschäftsreisender, bevorzugt ruhige Zimmer', NULL),
        (v_guest_fischer_julia, v_hotel_id, 'frau', 'Julia', 'Fischer', '1990-06-14', 'julia.fischer@gmail.com', NULL, '+49 176 98765432', 'Marktplatz 3', '50667', 'Köln', 'Deutschland', false, false, NULL, 'Laktoseintoleranz'),
        (v_guest_bauer_michael, v_hotel_id, 'herr', 'Michael', 'Bauer', '1982-04-08', 'michael.bauer@yahoo.de', '+49 40 112233', NULL, 'Hafenstraße 17', '20095', 'Hamburg', 'Deutschland', false, true, 'Stammgast seit 2019', NULL),
        (v_guest_wagner_sabine, v_hotel_id, 'frau', 'Sabine', 'Wagner', '1995-08-30', 'sabine.w@outlook.de', NULL, '+49 152 11223344', 'Schlossweg 8', '01067', 'Dresden', 'Deutschland', false, false, NULL, NULL);

    -- Create family relationships
    -- Familie Müller
    INSERT INTO public.guest_relationships (hotel_id, guest_id, related_guest_id, relationship_type)
    VALUES
        -- Hans & Anna are spouses
        (v_hotel_id, v_guest_mueller_hans, v_guest_mueller_anna, 'spouse'),
        -- Hans is parent of Max and Lisa
        (v_hotel_id, v_guest_mueller_hans, v_guest_mueller_max, 'child'),
        (v_hotel_id, v_guest_mueller_hans, v_guest_mueller_lisa, 'child'),
        -- Anna is parent of Max and Lisa
        (v_hotel_id, v_guest_mueller_anna, v_guest_mueller_max, 'child'),
        (v_hotel_id, v_guest_mueller_anna, v_guest_mueller_lisa, 'child'),
        -- Max and Lisa are siblings
        (v_hotel_id, v_guest_mueller_max, v_guest_mueller_lisa, 'sibling');

    -- Familie Schmidt
    INSERT INTO public.guest_relationships (hotel_id, guest_id, related_guest_id, relationship_type)
    VALUES
        (v_hotel_id, v_guest_schmidt_peter, v_guest_schmidt_maria, 'spouse');

    RAISE NOTICE 'Mock guests and relationships added to Kur-Hotel Alpenblick (ID: %)', v_hotel_id;
END $$;
