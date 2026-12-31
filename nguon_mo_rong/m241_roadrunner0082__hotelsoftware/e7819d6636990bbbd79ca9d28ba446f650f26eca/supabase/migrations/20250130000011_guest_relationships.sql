-- Migration: Add support for multiple guests per reservation and family relationships
-- 1. Add is_child flag to guests
-- 2. Create reservation_guests junction table
-- 3. Create guest_relationships table for persistent family links

-- Add is_child flag to guests
ALTER TABLE public.guests
ADD COLUMN is_child BOOLEAN NOT NULL DEFAULT false;

COMMENT ON COLUMN public.guests.is_child IS 'Whether this guest is a child (under 18)';

-- Create reservation_guests junction table
-- Allows multiple guests to be linked to a single reservation
CREATE TABLE public.reservation_guests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id UUID NOT NULL REFERENCES public.reservations(id) ON DELETE CASCADE,
    guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE CASCADE,
    role TEXT NOT NULL DEFAULT 'adult' CHECK (role IN ('main', 'adult', 'child')),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Each guest can only be added once per reservation
    UNIQUE(reservation_id, guest_id)
);

CREATE INDEX idx_reservation_guests_reservation ON public.reservation_guests(reservation_id);
CREATE INDEX idx_reservation_guests_guest ON public.reservation_guests(guest_id);

COMMENT ON TABLE public.reservation_guests IS 'Links multiple guests to a single reservation';
COMMENT ON COLUMN public.reservation_guests.role IS 'Role in reservation: main (primary contact), adult, or child';

-- RLS for reservation_guests
ALTER TABLE public.reservation_guests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view reservation_guests for their hotels"
    ON public.reservation_guests FOR SELECT
    USING (
        reservation_id IN (
            SELECT id FROM public.reservations
            WHERE hotel_id IN (
                SELECT hotel_id FROM public.user_hotel_roles
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "Users can manage reservation_guests for their hotels"
    ON public.reservation_guests FOR ALL
    USING (
        reservation_id IN (
            SELECT id FROM public.reservations
            WHERE hotel_id IN (
                SELECT hotel_id FROM public.user_hotel_roles
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

-- Create guest_relationships table for persistent family/couple links
CREATE TABLE public.guest_relationships (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE CASCADE,
    related_guest_id UUID NOT NULL REFERENCES public.guests(id) ON DELETE CASCADE,
    relationship_type TEXT NOT NULL CHECK (relationship_type IN ('spouse', 'partner', 'child', 'parent', 'sibling', 'other')),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Prevent duplicate relationships and self-references
    UNIQUE(guest_id, related_guest_id),
    CHECK(guest_id != related_guest_id)
);

CREATE INDEX idx_guest_relationships_guest ON public.guest_relationships(guest_id);
CREATE INDEX idx_guest_relationships_related ON public.guest_relationships(related_guest_id);
CREATE INDEX idx_guest_relationships_hotel ON public.guest_relationships(hotel_id);

COMMENT ON TABLE public.guest_relationships IS 'Persistent family/couple relationships between guests';
COMMENT ON COLUMN public.guest_relationships.relationship_type IS 'Type: spouse, partner, child, parent, sibling, other';

-- RLS for guest_relationships
ALTER TABLE public.guest_relationships ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view guest_relationships for their hotels"
    ON public.guest_relationships FOR SELECT
    USING (
        hotel_id IN (SELECT hotel_id FROM public.user_hotel_roles WHERE user_id = auth.uid() AND is_active = true)
    );

CREATE POLICY "Users can manage guest_relationships for their hotels"
    ON public.guest_relationships FOR ALL
    USING (
        hotel_id IN (SELECT hotel_id FROM public.user_hotel_roles WHERE user_id = auth.uid() AND is_active = true)
    );

-- Function to get family members of a guest (for auto-suggest)
CREATE OR REPLACE FUNCTION public.get_family_members(p_guest_id UUID)
RETURNS TABLE (
    guest_id UUID,
    first_name TEXT,
    last_name TEXT,
    relationship_type TEXT,
    is_child BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        g.id AS guest_id,
        g.first_name,
        g.last_name,
        gr.relationship_type,
        g.is_child
    FROM public.guest_relationships gr
    JOIN public.guests g ON g.id = gr.related_guest_id
    WHERE gr.guest_id = p_guest_id
    AND g.is_active = true

    UNION

    -- Also get reverse relationships (if A is spouse of B, B is also spouse of A)
    SELECT
        g.id AS guest_id,
        g.first_name,
        g.last_name,
        CASE
            WHEN gr.relationship_type = 'child' THEN 'parent'
            WHEN gr.relationship_type = 'parent' THEN 'child'
            ELSE gr.relationship_type
        END AS relationship_type,
        g.is_child
    FROM public.guest_relationships gr
    JOIN public.guests g ON g.id = gr.guest_id
    WHERE gr.related_guest_id = p_guest_id
    AND g.is_active = true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION public.get_family_members IS 'Returns all family members of a guest with their relationship type';
