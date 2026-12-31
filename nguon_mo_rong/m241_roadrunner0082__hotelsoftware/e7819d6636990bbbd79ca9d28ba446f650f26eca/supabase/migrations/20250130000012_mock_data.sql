-- Migration: Add mock data for testing
-- Creates sample hotel, room types, rooms, guests, and family relationships

-- Use a fixed UUID for the test hotel so we can reference it
DO $$
DECLARE
    v_hotel_id UUID := '00000000-0000-0000-0000-000000000001';
    v_room_type_ez UUID;
    v_room_type_dz UUID;
    v_room_type_suite UUID;
    v_room_type_family UUID;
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
    -- Insert test hotel (if not exists)
    INSERT INTO public.hotels (id, name, address, city, postal_code, country, phone, email, is_active)
    VALUES (
        v_hotel_id,
        'Hotel Bergblick',
        'Alpenstraße 42',
        'Bad Reichenhall',
        '83435',
        'Deutschland',
        '+49 8651 12345',
        'info@hotel-bergblick.de',
        true
    )
    ON CONFLICT (id) DO NOTHING;

    -- Create room types
    v_room_type_ez := gen_random_uuid();
    v_room_type_dz := gen_random_uuid();
    v_room_type_suite := gen_random_uuid();
    v_room_type_family := gen_random_uuid();

    INSERT INTO public.room_types (id, hotel_id, name, description, capacity_adults, capacity_children, base_price_per_night, amenities, sort_order)
    VALUES
        (v_room_type_ez, v_hotel_id, 'Einzelzimmer', 'Gemütliches Einzelzimmer mit Bergblick', 1, 0, 75.00, '["TV", "WLAN", "Dusche"]'::jsonb, 1),
        (v_room_type_dz, v_hotel_id, 'Doppelzimmer', 'Komfortables Doppelzimmer mit Balkon', 2, 1, 120.00, '["TV", "WLAN", "Badewanne", "Balkon", "Minibar"]'::jsonb, 2),
        (v_room_type_suite, v_hotel_id, 'Junior Suite', 'Geräumige Suite mit separatem Wohnbereich', 2, 2, 180.00, '["TV", "WLAN", "Badewanne", "Balkon", "Minibar", "Klimaanlage", "Safe"]'::jsonb, 3),
        (v_room_type_family, v_hotel_id, 'Familienzimmer', 'Großes Zimmer für die ganze Familie', 2, 3, 200.00, '["TV", "WLAN", "Badewanne", "Balkon", "Minibar", "Spielecke"]'::jsonb, 4)
    ON CONFLICT DO NOTHING;

    -- Create rooms
    -- Einzelzimmer (101-104)
    INSERT INTO public.rooms (hotel_id, room_type_id, room_number, floor, status)
    VALUES
        (v_hotel_id, v_room_type_ez, '101', 1, 'available'),
        (v_hotel_id, v_room_type_ez, '102', 1, 'available'),
        (v_hotel_id, v_room_type_ez, '103', 1, 'available'),
        (v_hotel_id, v_room_type_ez, '104', 1, 'available')
    ON CONFLICT DO NOTHING;

    -- Doppelzimmer (201-208)
    INSERT INTO public.rooms (hotel_id, room_type_id, room_number, floor, status)
    VALUES
        (v_hotel_id, v_room_type_dz, '201', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '202', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '203', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '204', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '205', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '206', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '207', 2, 'available'),
        (v_hotel_id, v_room_type_dz, '208', 2, 'available')
    ON CONFLICT DO NOTHING;

    -- Junior Suites (301-304)
    INSERT INTO public.rooms (hotel_id, room_type_id, room_number, floor, status)
    VALUES
        (v_hotel_id, v_room_type_suite, '301', 3, 'available'),
        (v_hotel_id, v_room_type_suite, '302', 3, 'available'),
        (v_hotel_id, v_room_type_suite, '303', 3, 'available'),
        (v_hotel_id, v_room_type_suite, '304', 3, 'available')
    ON CONFLICT DO NOTHING;

    -- Familienzimmer (401-403)
    INSERT INTO public.rooms (hotel_id, room_type_id, room_number, floor, status)
    VALUES
        (v_hotel_id, v_room_type_family, '401', 4, 'available'),
        (v_hotel_id, v_room_type_family, '402', 4, 'available'),
        (v_hotel_id, v_room_type_family, '403', 4, 'available')
    ON CONFLICT DO NOTHING;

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

    -- Create guests
    -- Familie Müller (Vater, Mutter, 2 Kinder)
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, mobile, street, postal_code, city, country, is_child, vip)
    VALUES
        (v_guest_mueller_hans, v_hotel_id, 'herr', 'Hans', 'Müller', '1975-03-15', 'hans.mueller@email.de', '+49 89 123456', '+49 170 1234567', 'Hauptstraße 10', '80331', 'München', 'Deutschland', false, true),
        (v_guest_mueller_anna, v_hotel_id, 'frau', 'Anna', 'Müller', '1978-07-22', 'anna.mueller@email.de', '+49 89 123456', '+49 170 7654321', 'Hauptstraße 10', '80331', 'München', 'Deutschland', false, false),
        (v_guest_mueller_max, v_hotel_id, 'herr', 'Max', 'Müller', '2012-05-10', NULL, NULL, NULL, 'Hauptstraße 10', '80331', 'München', 'Deutschland', true, false),
        (v_guest_mueller_lisa, v_hotel_id, 'frau', 'Lisa', 'Müller', '2015-11-03', NULL, NULL, NULL, 'Hauptstraße 10', '80331', 'München', 'Deutschland', true, false)
    ON CONFLICT DO NOTHING;

    -- Familie Schmidt (Ehepaar)
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, street, postal_code, city, country, is_child, vip, dietary_requirements)
    VALUES
        (v_guest_schmidt_peter, v_hotel_id, 'herr', 'Peter', 'Schmidt', '1968-09-28', 'p.schmidt@firma.de', '+49 30 987654', 'Berliner Allee 25', '10115', 'Berlin', 'Deutschland', false, false, 'Vegetarisch'),
        (v_guest_schmidt_maria, v_hotel_id, 'frau', 'Maria', 'Schmidt', '1970-12-05', 'm.schmidt@email.de', '+49 30 987654', 'Berliner Allee 25', '10115', 'Berlin', 'Deutschland', false, false, NULL)
    ON CONFLICT DO NOTHING;

    -- Einzelgäste
    INSERT INTO public.guests (id, hotel_id, salutation, first_name, last_name, date_of_birth, email, phone, mobile, street, postal_code, city, country, is_child, vip, notes, allergies)
    VALUES
        (v_guest_weber_thomas, v_hotel_id, 'herr', 'Thomas', 'Weber', '1985-01-20', 'thomas.weber@business.com', '+49 711 555666', '+49 151 12345678', 'Königstraße 5', '70173', 'Stuttgart', 'Deutschland', false, false, 'Geschäftsreisender, bevorzugt ruhige Zimmer', NULL),
        (v_guest_fischer_julia, v_hotel_id, 'frau', 'Julia', 'Fischer', '1990-06-14', 'julia.fischer@gmail.com', NULL, '+49 176 98765432', 'Marktplatz 3', '50667', 'Köln', 'Deutschland', false, false, NULL, 'Laktoseintoleranz'),
        (v_guest_bauer_michael, v_hotel_id, 'herr', 'Michael', 'Bauer', '1982-04-08', 'michael.bauer@yahoo.de', '+49 40 112233', NULL, 'Hafenstraße 17', '20095', 'Hamburg', 'Deutschland', false, true, 'Stammgast seit 2019', NULL),
        (v_guest_wagner_sabine, v_hotel_id, 'frau', 'Sabine', 'Wagner', '1995-08-30', 'sabine.w@outlook.de', NULL, '+49 152 11223344', 'Schlossweg 8', '01067', 'Dresden', 'Deutschland', false, false, NULL, NULL)
    ON CONFLICT DO NOTHING;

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
        (v_hotel_id, v_guest_mueller_max, v_guest_mueller_lisa, 'sibling')
    ON CONFLICT DO NOTHING;

    -- Familie Schmidt
    INSERT INTO public.guest_relationships (hotel_id, guest_id, related_guest_id, relationship_type)
    VALUES
        (v_hotel_id, v_guest_schmidt_peter, v_guest_schmidt_maria, 'spouse')
    ON CONFLICT DO NOTHING;

    RAISE NOTICE 'Mock data created successfully for Hotel Bergblick';
END $$;
