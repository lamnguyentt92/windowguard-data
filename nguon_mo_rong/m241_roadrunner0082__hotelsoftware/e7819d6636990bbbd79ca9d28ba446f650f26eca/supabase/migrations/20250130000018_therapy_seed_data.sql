-- Migration: Seed data for Therapy Module
-- Standard categories and therapy types for a typical Kurhotel

-- Note: This uses the hotel from mock data. In production, this would be hotel-specific.
-- The seed data will be inserted for the first hotel found.

DO $$
DECLARE
    v_hotel_id UUID;
    v_cat_massage UUID;
    v_cat_bewegung UUID;
    v_cat_hydro UUID;
    v_cat_elektro UUID;
    v_cat_waerme UUID;
    v_cat_atem UUID;
BEGIN
    -- Get the first hotel (from mock data)
    SELECT id INTO v_hotel_id FROM public.hotels LIMIT 1;

    IF v_hotel_id IS NULL THEN
        RAISE NOTICE 'No hotel found, skipping seed data';
        RETURN;
    END IF;

    -- ========================================================================
    -- THERAPY CATEGORIES
    -- ========================================================================

    INSERT INTO public.therapy_categories (id, hotel_id, name, description, color, sort_order)
    VALUES
        (gen_random_uuid(), v_hotel_id, 'Massage', 'Manuelle Therapien und Massagetechniken', '#ef4444', 1),
        (gen_random_uuid(), v_hotel_id, 'Bewegungstherapie', 'Aktive und passive Bewegungsübungen', '#22c55e', 2),
        (gen_random_uuid(), v_hotel_id, 'Hydrotherapie', 'Wasseranwendungen und Bäder', '#3b82f6', 3),
        (gen_random_uuid(), v_hotel_id, 'Elektrotherapie', 'Elektrische Stimulationsbehandlungen', '#eab308', 4),
        (gen_random_uuid(), v_hotel_id, 'Wärmetherapie', 'Wärme- und Kälteanwendungen', '#f97316', 5),
        (gen_random_uuid(), v_hotel_id, 'Atemtherapie', 'Atemübungen und Inhalationen', '#8b5cf6', 6)
    ON CONFLICT (hotel_id, name) DO NOTHING
    RETURNING id INTO v_cat_massage;

    -- Get category IDs
    SELECT id INTO v_cat_massage FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Massage';
    SELECT id INTO v_cat_bewegung FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Bewegungstherapie';
    SELECT id INTO v_cat_hydro FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Hydrotherapie';
    SELECT id INTO v_cat_elektro FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Elektrotherapie';
    SELECT id INTO v_cat_waerme FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Wärmetherapie';
    SELECT id INTO v_cat_atem FROM public.therapy_categories WHERE hotel_id = v_hotel_id AND name = 'Atemtherapie';

    -- ========================================================================
    -- THERAPY TYPES
    -- ========================================================================

    -- Massage Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_massage, 'Klassische Massage', 'Klassische Ganzkörper- oder Teilmassage zur Muskelentspannung', 30, false, NULL, 'insurance', 45.00,
         '[{"id": "intensity", "type": "select", "label": "Intensität", "required": true, "options": ["leicht", "mittel", "stark"]},
           {"id": "areas", "type": "multiselect", "label": "Behandelte Bereiche", "required": true, "options": ["Rücken", "Nacken", "Schultern", "Beine", "Arme"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_massage, 'Lymphdrainage', 'Manuelle Lymphdrainage zur Entstauung', 45, false, NULL, 'insurance', 55.00,
         '[{"id": "affected_areas", "type": "multiselect", "label": "Betroffene Bereiche", "required": true, "options": ["Beine", "Arme", "Gesicht", "Rumpf"]},
           {"id": "swelling_reduction", "type": "select", "label": "Schwellungsreduktion", "required": true, "options": ["keine", "leicht", "deutlich", "stark"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_massage, 'Fußreflexzonenmassage', 'Reflexzonenmassage an den Füßen', 30, false, NULL, 'guest', 40.00,
         '[{"id": "zones", "type": "multiselect", "label": "Behandelte Zonen", "required": true, "options": ["Kopf/Sinus", "Wirbelsäule", "Verdauung", "Herz/Kreislauf", "Urogenital"]},
           {"id": "reactions", "type": "textarea", "label": "Reaktionen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_massage, 'Bindegewebsmassage', 'Tiefenmassage des Bindegewebes', 30, false, NULL, 'insurance', 50.00,
         '[{"id": "treatment_area", "type": "select", "label": "Behandlungsbereich", "required": true, "options": ["Rücken", "Beine", "Arme", "Bauch"]},
           {"id": "tissue_response", "type": "select", "label": "Gewebereaktion", "required": true, "options": ["normal", "hyperämisch", "hyporeaktiv"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    -- Bewegungstherapie Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, min_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_bewegung, 'Wassergymnastik', 'Gruppengymnastik im Therapiebecken', 30, true, 12, 3, 'insurance', 25.00,
         '[{"id": "participation", "type": "select", "label": "Teilnahme", "required": true, "options": ["aktiv", "eingeschränkt", "passiv"]},
           {"id": "exercises_completed", "type": "checkbox", "label": "Alle Übungen durchgeführt", "required": false},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_bewegung, 'Rückengymnastik', 'Gruppengymnastik zur Rückenstärkung', 45, true, 15, 3, 'insurance', 25.00,
         '[{"id": "participation", "type": "select", "label": "Teilnahme", "required": true, "options": ["aktiv", "eingeschränkt", "passiv"]},
           {"id": "pain_level", "type": "select", "label": "Schmerzniveau", "required": true, "options": ["0 - keine", "1-3 leicht", "4-6 mittel", "7-10 stark"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_bewegung, 'Einzelgymnastik', 'Individuelle Bewegungstherapie', 30, false, NULL, NULL, 'insurance', 45.00,
         '[{"id": "mobility_assessment", "type": "select", "label": "Beweglichkeit", "required": true, "options": ["stark eingeschränkt", "eingeschränkt", "leicht eingeschränkt", "normal"]},
           {"id": "exercises", "type": "multiselect", "label": "Durchgeführte Übungen", "required": true, "options": ["Dehnung", "Kräftigung", "Koordination", "Gleichgewicht", "Ausdauer"]},
           {"id": "home_exercises", "type": "checkbox", "label": "Heimübungen besprochen", "required": false},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_bewegung, 'Nordic Walking', 'Geführte Nordic Walking Gruppe', 60, true, 10, 2, 'guest', 20.00,
         '[{"id": "distance", "type": "select", "label": "Strecke", "required": true, "options": ["kurz (2km)", "mittel (4km)", "lang (6km)"]},
           {"id": "technique", "type": "select", "label": "Technik", "required": true, "options": ["Anfänger", "Fortgeschritten", "Gut"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    -- Hydrotherapie Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_hydro, 'Kohlensäurebad', 'Bad mit Kohlensäure-Zusatz', 20, false, NULL, 'insurance', 35.00,
         '[{"id": "temperature", "type": "select", "label": "Wassertemperatur", "required": true, "options": ["32°C", "34°C", "36°C", "38°C"]},
           {"id": "tolerance", "type": "select", "label": "Verträglichkeit", "required": true, "options": ["gut", "mäßig", "schlecht"]},
           {"id": "skin_reaction", "type": "select", "label": "Hautreaktion", "required": true, "options": ["normal", "Rötung", "starke Rötung"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_hydro, 'Unterwassermassage', 'Massage mit Wasserstrahl im Wannenbad', 20, false, NULL, 'insurance', 45.00,
         '[{"id": "pressure", "type": "select", "label": "Wasserdruck", "required": true, "options": ["leicht", "mittel", "stark"]},
           {"id": "areas", "type": "multiselect", "label": "Behandelte Bereiche", "required": true, "options": ["Rücken", "Beine", "Arme", "Bauch"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_hydro, 'Kneipp-Güsse', 'Wechselgüsse nach Kneipp', 15, false, NULL, 'insurance', 20.00,
         '[{"id": "type", "type": "select", "label": "Gussart", "required": true, "options": ["Knieguss", "Schenkelguss", "Armguss", "Rückenguss", "Vollguss"]},
           {"id": "temperature_contrast", "type": "select", "label": "Temperaturwechsel", "required": true, "options": ["mild", "normal", "intensiv"]},
           {"id": "circulation_response", "type": "select", "label": "Kreislaufreaktion", "required": true, "options": ["gut", "mäßig", "Vorsicht geboten"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_hydro, 'Thermalbad', 'Baden im Thermalwasser', 30, false, NULL, 'guest', 15.00,
         '[{"id": "duration", "type": "select", "label": "Tatsächliche Dauer", "required": true, "options": ["15 Min", "20 Min", "30 Min"]},
           {"id": "tolerance", "type": "select", "label": "Verträglichkeit", "required": true, "options": ["gut", "mäßig", "vorzeitig beendet"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    -- Elektrotherapie Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_elektro, 'TENS', 'Transkutane elektrische Nervenstimulation', 20, false, NULL, 'insurance', 25.00,
         '[{"id": "placement", "type": "text", "label": "Elektrodenplatzierung", "required": true},
           {"id": "intensity", "type": "select", "label": "Intensität (mA)", "required": true, "options": ["1-5", "6-10", "11-15", "16-20"]},
           {"id": "frequency", "type": "select", "label": "Frequenz", "required": true, "options": ["niedrig (2-10 Hz)", "mittel (50-100 Hz)", "hoch (100+ Hz)"]},
           {"id": "pain_relief", "type": "select", "label": "Schmerzlinderung", "required": true, "options": ["keine", "leicht", "deutlich", "stark"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_elektro, 'Ultraschall', 'Therapeutischer Ultraschall', 15, false, NULL, 'insurance', 30.00,
         '[{"id": "area", "type": "text", "label": "Behandlungsbereich", "required": true},
           {"id": "intensity", "type": "select", "label": "Intensität (W/cm²)", "required": true, "options": ["0.5", "1.0", "1.5", "2.0"]},
           {"id": "mode", "type": "select", "label": "Modus", "required": true, "options": ["kontinuierlich", "gepulst"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_elektro, 'Interferenzstrom', 'Mittelfrequente Elektrotherapie', 20, false, NULL, 'insurance', 25.00,
         '[{"id": "area", "type": "text", "label": "Behandlungsbereich", "required": true},
           {"id": "frequency", "type": "select", "label": "Frequenz", "required": true, "options": ["0-10 Hz", "10-50 Hz", "50-100 Hz", "90-100 Hz"]},
           {"id": "tolerance", "type": "select", "label": "Verträglichkeit", "required": true, "options": ["gut", "mäßig", "empfindlich"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    -- Wärmetherapie Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_waerme, 'Fango-Packung', 'Wärmepackung mit Naturmoor', 30, false, NULL, 'insurance', 35.00,
         '[{"id": "area", "type": "multiselect", "label": "Anwendungsbereich", "required": true, "options": ["Rücken", "Schultern", "Nacken", "Hüfte", "Knie"]},
           {"id": "temperature", "type": "select", "label": "Temperaturempfinden", "required": true, "options": ["angenehm warm", "warm", "sehr warm", "zu heiß"]},
           {"id": "relaxation", "type": "select", "label": "Entspannungseffekt", "required": true, "options": ["gering", "mittel", "gut", "sehr gut"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_waerme, 'Heißluft', 'Wärmebehandlung mit Rotlicht/Heißluft', 15, false, NULL, 'insurance', 15.00,
         '[{"id": "area", "type": "text", "label": "Behandlungsbereich", "required": true},
           {"id": "duration", "type": "select", "label": "Tatsächliche Dauer", "required": true, "options": ["10 Min", "15 Min", "20 Min"]},
           {"id": "tolerance", "type": "select", "label": "Verträglichkeit", "required": true, "options": ["gut", "mäßig", "abgebrochen"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_waerme, 'Kryotherapie', 'Kälteanwendung', 15, false, NULL, 'insurance', 25.00,
         '[{"id": "method", "type": "select", "label": "Methode", "required": true, "options": ["Eisbeutel", "Kältespray", "Kaltluft", "Eisabreibung"]},
           {"id": "area", "type": "text", "label": "Behandlungsbereich", "required": true},
           {"id": "duration", "type": "select", "label": "Anwendungsdauer", "required": true, "options": ["5 Min", "10 Min", "15 Min"]},
           {"id": "skin_reaction", "type": "select", "label": "Hautreaktion", "required": true, "options": ["normal", "Rötung", "Hypersensibilität"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    -- Atemtherapie Category
    INSERT INTO public.therapy_types (hotel_id, category_id, name, description, duration_minutes, is_group_therapy, max_participants, min_participants, default_billing_type, price, session_documentation_schema)
    VALUES
        (v_hotel_id, v_cat_atem, 'Atemgymnastik', 'Gruppenübungen zur Atemvertiefung', 30, true, 10, 3, 'insurance', 20.00,
         '[{"id": "participation", "type": "select", "label": "Teilnahme", "required": true, "options": ["aktiv", "eingeschränkt", "passiv"]},
           {"id": "breathing_quality", "type": "select", "label": "Atemqualität", "required": true, "options": ["oberflächlich", "normal", "vertieft"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_atem, 'Inhalation', 'Inhalationstherapie mit Heilmitteln', 15, false, NULL, NULL, 'insurance', 15.00,
         '[{"id": "substance", "type": "select", "label": "Inhalationsmittel", "required": true, "options": ["Kochsalz", "Kamille", "Eukalyptus", "Sole"]},
           {"id": "tolerance", "type": "select", "label": "Verträglichkeit", "required": true, "options": ["gut", "Husten", "Atemnot", "abgebrochen"]},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb),

        (v_hotel_id, v_cat_atem, 'Einzelatemtherapie', 'Individuelle Atemschulung', 30, false, NULL, NULL, 'insurance', 45.00,
         '[{"id": "technique", "type": "multiselect", "label": "Geübte Techniken", "required": true, "options": ["Bauchatmung", "Lippenbremse", "Flankenatmung", "Hustentechnik", "Entspannungsatmung"]},
           {"id": "progress", "type": "select", "label": "Fortschritt", "required": true, "options": ["gering", "mittel", "gut", "sehr gut"]},
           {"id": "home_exercises", "type": "checkbox", "label": "Heimübungen besprochen", "required": false},
           {"id": "notes", "type": "textarea", "label": "Bemerkungen", "required": false}]'::jsonb)

    ON CONFLICT (hotel_id, name) DO NOTHING;

    RAISE NOTICE 'Therapy seed data inserted for hotel %', v_hotel_id;
END $$;
