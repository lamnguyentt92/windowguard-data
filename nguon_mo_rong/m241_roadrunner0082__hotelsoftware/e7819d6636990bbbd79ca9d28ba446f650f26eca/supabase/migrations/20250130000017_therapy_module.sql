-- Migration: Therapy/Treatment Module
-- Comprehensive system for managing therapy plans, scheduling, and documentation

-- ============================================================================
-- ENUMS
-- ============================================================================

CREATE TYPE public.therapy_billing_type AS ENUM ('insurance', 'guest', 'both');
CREATE TYPE public.therapy_assignment_status AS ENUM ('active', 'completed', 'cancelled');
CREATE TYPE public.therapy_plan_status AS ENUM ('planned', 'in_progress', 'completed', 'cancelled');
CREATE TYPE public.therapy_session_status AS ENUM ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled', 'no_show');
CREATE TYPE public.attendance_status AS ENUM ('registered', 'attended', 'cancelled', 'no_show');

-- ============================================================================
-- TABLES
-- ============================================================================

-- Therapy Categories (e.g., Massage, Bewegung, Bäder)
CREATE TABLE public.therapy_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description TEXT,
    color TEXT DEFAULT '#6366f1', -- Hex color for UI
    sort_order INTEGER DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(hotel_id, name)
);

CREATE INDEX idx_therapy_categories_hotel ON public.therapy_categories(hotel_id);

COMMENT ON TABLE public.therapy_categories IS 'Categories for grouping therapy types (e.g., Massage, Bewegung, Bäder)';

-- Therapy Types (e.g., Klassische Massage, Lymphdrainage)
CREATE TABLE public.therapy_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    category_id UUID REFERENCES public.therapy_categories(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    description TEXT,
    duration_minutes INTEGER NOT NULL DEFAULT 30,
    is_group_therapy BOOLEAN NOT NULL DEFAULT false,
    max_participants INTEGER, -- NULL for individual therapy
    min_participants INTEGER DEFAULT 1,
    requires_equipment TEXT[], -- Optional: required equipment
    session_documentation_schema JSONB DEFAULT '[]'::jsonb, -- Form builder config for per-session docs
    completion_documentation_schema JSONB DEFAULT '[]'::jsonb, -- Form builder config for completion docs
    default_billing_type public.therapy_billing_type DEFAULT 'insurance',
    price DECIMAL(10, 2), -- For guest billing
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(hotel_id, name)
);

CREATE INDEX idx_therapy_types_hotel ON public.therapy_types(hotel_id);
CREATE INDEX idx_therapy_types_category ON public.therapy_types(category_id);

COMMENT ON TABLE public.therapy_types IS 'Types of therapies offered (e.g., Klassische Massage, Lymphdrainage)';
COMMENT ON COLUMN public.therapy_types.session_documentation_schema IS 'JSON schema for form builder - defines fields for per-session documentation';
COMMENT ON COLUMN public.therapy_types.completion_documentation_schema IS 'JSON schema for form builder - defines fields for therapy completion documentation';

-- Therapists (internal and external)
CREATE TABLE public.therapists (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    profile_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL, -- NULL for external therapists
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    title TEXT, -- e.g., "PT", "MT"
    email TEXT,
    phone TEXT,
    is_internal BOOLEAN NOT NULL DEFAULT true,
    is_active BOOLEAN NOT NULL DEFAULT true,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_therapists_hotel ON public.therapists(hotel_id);
CREATE INDEX idx_therapists_profile ON public.therapists(profile_id);

COMMENT ON TABLE public.therapists IS 'Therapists who provide treatments (both internal employees and external contractors)';

-- Therapist Qualifications (which therapies a therapist can perform)
CREATE TABLE public.therapist_qualifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    therapist_id UUID NOT NULL REFERENCES public.therapists(id) ON DELETE CASCADE,
    therapy_type_id UUID NOT NULL REFERENCES public.therapy_types(id) ON DELETE CASCADE,
    certified_at DATE,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(therapist_id, therapy_type_id)
);

CREATE INDEX idx_therapist_qualifications_therapist ON public.therapist_qualifications(therapist_id);
CREATE INDEX idx_therapist_qualifications_therapy ON public.therapist_qualifications(therapy_type_id);

COMMENT ON TABLE public.therapist_qualifications IS 'Links therapists to therapy types they are qualified to perform';

-- Therapist Availability (working hours and exceptions)
CREATE TABLE public.therapist_availability (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    therapist_id UUID NOT NULL REFERENCES public.therapists(id) ON DELETE CASCADE,
    day_of_week INTEGER, -- 0=Sunday, 1=Monday, ..., 6=Saturday. NULL for specific date
    specific_date DATE, -- NULL for recurring weekly schedule
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    is_available BOOLEAN NOT NULL DEFAULT true, -- false = blocked/unavailable
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Either recurring (day_of_week) or specific date, not both
    CHECK ((day_of_week IS NOT NULL AND specific_date IS NULL) OR (day_of_week IS NULL AND specific_date IS NOT NULL))
);

CREATE INDEX idx_therapist_availability_therapist ON public.therapist_availability(therapist_id);
CREATE INDEX idx_therapist_availability_day ON public.therapist_availability(day_of_week);
CREATE INDEX idx_therapist_availability_date ON public.therapist_availability(specific_date);

COMMENT ON TABLE public.therapist_availability IS 'Working hours (recurring weekly or specific dates) and blocked times for therapists';

-- Therapy Assignments (Zuweisungen from insurance)
CREATE TABLE public.therapy_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE CASCADE,
    reservation_id UUID REFERENCES public.reservations(id) ON DELETE SET NULL,
    assignment_number TEXT NOT NULL, -- Zuweisung number
    insurance_provider TEXT,
    therapy_goal TEXT NOT NULL, -- Therapieziel
    diagnosis TEXT,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status public.therapy_assignment_status NOT NULL DEFAULT 'active',
    notes TEXT,
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(hotel_id, assignment_number)
);

CREATE INDEX idx_therapy_assignments_hotel ON public.therapy_assignments(hotel_id);
CREATE INDEX idx_therapy_assignments_guest ON public.therapy_assignments(guest_id);
CREATE INDEX idx_therapy_assignments_reservation ON public.therapy_assignments(reservation_id);
CREATE INDEX idx_therapy_assignments_status ON public.therapy_assignments(status);
CREATE INDEX idx_therapy_assignments_dates ON public.therapy_assignments(start_date, end_date);

COMMENT ON TABLE public.therapy_assignments IS 'Insurance assignments (Zuweisungen) that authorize therapy treatments for guests';

-- Therapy Plans (prescribed therapies within an assignment)
CREATE TABLE public.therapy_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    assignment_id UUID NOT NULL REFERENCES public.therapy_assignments(id) ON DELETE CASCADE,
    therapy_type_id UUID NOT NULL REFERENCES public.therapy_types(id) ON DELETE RESTRICT,
    prescribed_sessions INTEGER NOT NULL, -- Number of sessions prescribed
    completed_sessions INTEGER NOT NULL DEFAULT 0,
    frequency_per_week INTEGER, -- Recommended frequency
    priority INTEGER DEFAULT 0, -- Order in plan
    notes TEXT,
    completion_documentation JSONB, -- Filled completion form
    status public.therapy_plan_status NOT NULL DEFAULT 'planned',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_therapy_plans_assignment ON public.therapy_plans(assignment_id);
CREATE INDEX idx_therapy_plans_therapy_type ON public.therapy_plans(therapy_type_id);
CREATE INDEX idx_therapy_plans_status ON public.therapy_plans(status);

COMMENT ON TABLE public.therapy_plans IS 'Individual therapy prescriptions within an assignment (e.g., 10x Massage)';

-- Therapy Sessions (scheduled appointments)
CREATE TABLE public.therapy_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    therapy_plan_id UUID REFERENCES public.therapy_plans(id) ON DELETE CASCADE, -- NULL for standalone group sessions
    therapist_id UUID NOT NULL REFERENCES public.therapists(id) ON DELETE RESTRICT,
    scheduled_date DATE NOT NULL,
    scheduled_time TIME NOT NULL,
    duration_minutes INTEGER NOT NULL,
    location TEXT, -- Room/location
    is_group_session BOOLEAN NOT NULL DEFAULT false,
    max_participants INTEGER, -- For group sessions
    status public.therapy_session_status NOT NULL DEFAULT 'scheduled',
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_therapy_sessions_plan ON public.therapy_sessions(therapy_plan_id);
CREATE INDEX idx_therapy_sessions_therapist ON public.therapy_sessions(therapist_id);
CREATE INDEX idx_therapy_sessions_date ON public.therapy_sessions(scheduled_date);
CREATE INDEX idx_therapy_sessions_status ON public.therapy_sessions(status);
CREATE INDEX idx_therapy_sessions_datetime ON public.therapy_sessions(scheduled_date, scheduled_time);

COMMENT ON TABLE public.therapy_sessions IS 'Scheduled therapy appointments (individual or group)';

-- Therapy Session Participants (for group sessions and documentation)
CREATE TABLE public.therapy_session_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES public.therapy_sessions(id) ON DELETE CASCADE,
    therapy_plan_id UUID NOT NULL REFERENCES public.therapy_plans(id) ON DELETE CASCADE,
    attendance_status public.attendance_status NOT NULL DEFAULT 'registered',
    documentation JSONB, -- Filled session documentation form
    documented_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    documented_at TIMESTAMPTZ,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(session_id, therapy_plan_id)
);

CREATE INDEX idx_session_participants_session ON public.therapy_session_participants(session_id);
CREATE INDEX idx_session_participants_plan ON public.therapy_session_participants(therapy_plan_id);
CREATE INDEX idx_session_participants_attendance ON public.therapy_session_participants(attendance_status);

COMMENT ON TABLE public.therapy_session_participants IS 'Participants in therapy sessions with attendance and documentation';

-- Guest Therapy PINs (for guest self-service access)
CREATE TABLE public.guest_therapy_pins (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE CASCADE,
    pin_hash TEXT NOT NULL, -- Hashed PIN
    valid_until TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(guest_id)
);

CREATE INDEX idx_guest_therapy_pins_guest ON public.guest_therapy_pins(guest_id);

COMMENT ON TABLE public.guest_therapy_pins IS 'PIN codes for guest self-service therapy plan access';

-- ============================================================================
-- RLS POLICIES
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.therapy_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapy_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapist_qualifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapist_availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapy_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapy_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapy_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.therapy_session_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.guest_therapy_pins ENABLE ROW LEVEL SECURITY;

-- Helper function to check hotel access
CREATE OR REPLACE FUNCTION public.user_has_hotel_access(check_hotel_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.user_hotel_roles
        WHERE user_id = auth.uid()
        AND hotel_id = check_hotel_id
        AND is_active = true
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Therapy Categories Policies
CREATE POLICY "Users can view therapy categories for their hotels"
    ON public.therapy_categories FOR SELECT
    USING (public.user_has_hotel_access(hotel_id));

CREATE POLICY "Users can manage therapy categories for their hotels"
    ON public.therapy_categories FOR ALL
    USING (public.user_has_hotel_access(hotel_id));

-- Therapy Types Policies
CREATE POLICY "Users can view therapy types for their hotels"
    ON public.therapy_types FOR SELECT
    USING (public.user_has_hotel_access(hotel_id));

CREATE POLICY "Users can manage therapy types for their hotels"
    ON public.therapy_types FOR ALL
    USING (public.user_has_hotel_access(hotel_id));

-- Therapists Policies
CREATE POLICY "Users can view therapists for their hotels"
    ON public.therapists FOR SELECT
    USING (public.user_has_hotel_access(hotel_id));

CREATE POLICY "Users can manage therapists for their hotels"
    ON public.therapists FOR ALL
    USING (public.user_has_hotel_access(hotel_id));

-- Therapist Qualifications Policies
CREATE POLICY "Users can view qualifications for their hotel therapists"
    ON public.therapist_qualifications FOR SELECT
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

CREATE POLICY "Users can manage qualifications for their hotel therapists"
    ON public.therapist_qualifications FOR ALL
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

-- Therapist Availability Policies
CREATE POLICY "Users can view availability for their hotel therapists"
    ON public.therapist_availability FOR SELECT
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

CREATE POLICY "Users can manage availability for their hotel therapists"
    ON public.therapist_availability FOR ALL
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

-- Therapy Assignments Policies
CREATE POLICY "Users can view therapy assignments for their hotels"
    ON public.therapy_assignments FOR SELECT
    USING (public.user_has_hotel_access(hotel_id));

CREATE POLICY "Users can manage therapy assignments for their hotels"
    ON public.therapy_assignments FOR ALL
    USING (public.user_has_hotel_access(hotel_id));

-- Therapy Plans Policies
CREATE POLICY "Users can view therapy plans for their hotels"
    ON public.therapy_plans FOR SELECT
    USING (
        assignment_id IN (
            SELECT id FROM public.therapy_assignments
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

CREATE POLICY "Users can manage therapy plans for their hotels"
    ON public.therapy_plans FOR ALL
    USING (
        assignment_id IN (
            SELECT id FROM public.therapy_assignments
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

-- Therapy Sessions Policies
CREATE POLICY "Users can view therapy sessions for their hotels"
    ON public.therapy_sessions FOR SELECT
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

CREATE POLICY "Users can manage therapy sessions for their hotels"
    ON public.therapy_sessions FOR ALL
    USING (
        therapist_id IN (
            SELECT id FROM public.therapists
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

-- Session Participants Policies
CREATE POLICY "Users can view session participants for their hotels"
    ON public.therapy_session_participants FOR SELECT
    USING (
        session_id IN (
            SELECT ts.id FROM public.therapy_sessions ts
            JOIN public.therapists t ON t.id = ts.therapist_id
            WHERE public.user_has_hotel_access(t.hotel_id)
        )
    );

CREATE POLICY "Users can manage session participants for their hotels"
    ON public.therapy_session_participants FOR ALL
    USING (
        session_id IN (
            SELECT ts.id FROM public.therapy_sessions ts
            JOIN public.therapists t ON t.id = ts.therapist_id
            WHERE public.user_has_hotel_access(t.hotel_id)
        )
    );

-- Guest Therapy PINs Policies
CREATE POLICY "Users can view therapy pins for their hotel guests"
    ON public.guest_therapy_pins FOR SELECT
    USING (
        guest_id IN (
            SELECT id FROM public.guests
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

CREATE POLICY "Users can manage therapy pins for their hotel guests"
    ON public.guest_therapy_pins FOR ALL
    USING (
        guest_id IN (
            SELECT id FROM public.guests
            WHERE public.user_has_hotel_access(hotel_id)
        )
    );

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

-- Function to generate assignment number
CREATE OR REPLACE FUNCTION public.generate_assignment_number(p_hotel_id UUID)
RETURNS TEXT AS $$
DECLARE
    v_year TEXT;
    v_count INTEGER;
BEGIN
    v_year := TO_CHAR(NOW(), 'YYYY');

    SELECT COUNT(*) + 1 INTO v_count
    FROM public.therapy_assignments
    WHERE hotel_id = p_hotel_id
    AND assignment_number LIKE 'ZW-' || v_year || '-%';

    RETURN 'ZW-' || v_year || '-' || LPAD(v_count::TEXT, 4, '0');
END;
$$ LANGUAGE plpgsql;

-- Function to get therapist availability for a date
CREATE OR REPLACE FUNCTION public.get_therapist_availability(
    p_therapist_id UUID,
    p_date DATE
)
RETURNS TABLE (
    start_time TIME,
    end_time TIME,
    is_available BOOLEAN,
    notes TEXT
) AS $$
BEGIN
    RETURN QUERY
    -- First check specific date overrides
    SELECT ta.start_time, ta.end_time, ta.is_available, ta.notes
    FROM public.therapist_availability ta
    WHERE ta.therapist_id = p_therapist_id
    AND ta.specific_date = p_date

    UNION ALL

    -- Then get recurring schedule (if no specific date override)
    SELECT ta.start_time, ta.end_time, ta.is_available, ta.notes
    FROM public.therapist_availability ta
    WHERE ta.therapist_id = p_therapist_id
    AND ta.day_of_week = EXTRACT(DOW FROM p_date)::INTEGER
    AND NOT EXISTS (
        SELECT 1 FROM public.therapist_availability ta2
        WHERE ta2.therapist_id = p_therapist_id
        AND ta2.specific_date = p_date
    )
    ORDER BY start_time;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if therapist is available for a time slot
CREATE OR REPLACE FUNCTION public.check_therapist_available(
    p_therapist_id UUID,
    p_date DATE,
    p_start_time TIME,
    p_end_time TIME,
    p_exclude_session_id UUID DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_has_availability BOOLEAN;
    v_has_conflict BOOLEAN;
BEGIN
    -- Check if therapist has availability during this time
    SELECT EXISTS (
        SELECT 1 FROM public.get_therapist_availability(p_therapist_id, p_date) a
        WHERE a.is_available = true
        AND a.start_time <= p_start_time
        AND a.end_time >= p_end_time
    ) INTO v_has_availability;

    IF NOT v_has_availability THEN
        RETURN false;
    END IF;

    -- Check for conflicting sessions
    SELECT EXISTS (
        SELECT 1 FROM public.therapy_sessions ts
        WHERE ts.therapist_id = p_therapist_id
        AND ts.scheduled_date = p_date
        AND ts.status NOT IN ('cancelled', 'no_show')
        AND (p_exclude_session_id IS NULL OR ts.id != p_exclude_session_id)
        AND (
            (ts.scheduled_time < p_end_time AND (ts.scheduled_time + (ts.duration_minutes || ' minutes')::INTERVAL)::TIME > p_start_time)
        )
    ) INTO v_has_conflict;

    RETURN NOT v_has_conflict;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get qualified therapists for a therapy type
CREATE OR REPLACE FUNCTION public.get_qualified_therapists(
    p_therapy_type_id UUID
)
RETURNS TABLE (
    therapist_id UUID,
    first_name TEXT,
    last_name TEXT,
    title TEXT,
    is_internal BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT t.id, t.first_name, t.last_name, t.title, t.is_internal
    FROM public.therapists t
    JOIN public.therapist_qualifications tq ON tq.therapist_id = t.id
    WHERE tq.therapy_type_id = p_therapy_type_id
    AND t.is_active = true
    ORDER BY t.last_name, t.first_name;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update completed sessions count
CREATE OR REPLACE FUNCTION public.update_completed_sessions()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.attendance_status = 'attended' AND (OLD IS NULL OR OLD.attendance_status != 'attended') THEN
        UPDATE public.therapy_plans
        SET completed_sessions = completed_sessions + 1,
            status = CASE
                WHEN completed_sessions + 1 >= prescribed_sessions THEN 'completed'::public.therapy_plan_status
                ELSE 'in_progress'::public.therapy_plan_status
            END,
            updated_at = NOW()
        WHERE id = NEW.therapy_plan_id;
    ELSIF OLD IS NOT NULL AND OLD.attendance_status = 'attended' AND NEW.attendance_status != 'attended' THEN
        UPDATE public.therapy_plans
        SET completed_sessions = GREATEST(0, completed_sessions - 1),
            status = CASE
                WHEN completed_sessions - 1 < prescribed_sessions THEN 'in_progress'::public.therapy_plan_status
                ELSE status
            END,
            updated_at = NOW()
        WHERE id = NEW.therapy_plan_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_completed_sessions
    AFTER INSERT OR UPDATE OF attendance_status ON public.therapy_session_participants
    FOR EACH ROW
    EXECUTE FUNCTION public.update_completed_sessions();

-- ============================================================================
-- UPDATED_AT TRIGGERS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_therapy_categories_updated_at
    BEFORE UPDATE ON public.therapy_categories
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_therapy_types_updated_at
    BEFORE UPDATE ON public.therapy_types
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_therapists_updated_at
    BEFORE UPDATE ON public.therapists
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_therapy_assignments_updated_at
    BEFORE UPDATE ON public.therapy_assignments
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_therapy_plans_updated_at
    BEFORE UPDATE ON public.therapy_plans
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_therapy_sessions_updated_at
    BEFORE UPDATE ON public.therapy_sessions
    FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
