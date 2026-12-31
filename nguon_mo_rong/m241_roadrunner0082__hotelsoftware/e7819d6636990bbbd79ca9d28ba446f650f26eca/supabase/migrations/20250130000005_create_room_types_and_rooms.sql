-- Migration: Create room_types and rooms tables
-- Room management for hotel operations

-- Create room status enum
CREATE TYPE public.room_status AS ENUM (
    'available',    -- Ready for check-in
    'occupied',     -- Currently has guest
    'dirty',        -- Needs cleaning
    'cleaning',     -- Being cleaned
    'maintenance',  -- Out of order
    'blocked'       -- Blocked for other reasons
);

-- Create room_types table
CREATE TABLE public.room_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description TEXT,
    capacity_adults INTEGER NOT NULL DEFAULT 2,
    capacity_children INTEGER NOT NULL DEFAULT 0,
    base_price_per_night DECIMAL(10, 2) NOT NULL,
    amenities JSONB DEFAULT '[]',
    is_active BOOLEAN DEFAULT true,
    sort_order INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),

    -- Unique name per hotel
    UNIQUE(hotel_id, name)
);

-- Add comment
COMMENT ON TABLE public.room_types IS 'Room categories/types per hotel (e.g., Single, Double, Suite)';

-- Create index
CREATE INDEX idx_room_types_hotel ON public.room_types(hotel_id);
CREATE INDEX idx_room_types_active ON public.room_types(hotel_id, is_active) WHERE is_active = true;

-- Enable RLS
ALTER TABLE public.room_types ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER set_room_types_updated_at
    BEFORE UPDATE ON public.room_types
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- Create rooms table
CREATE TABLE public.rooms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
    room_type_id UUID NOT NULL REFERENCES public.room_types(id) ON DELETE RESTRICT,
    room_number TEXT NOT NULL,
    floor INTEGER,
    status public.room_status NOT NULL DEFAULT 'available',
    notes TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),

    -- Unique room number per hotel
    UNIQUE(hotel_id, room_number)
);

-- Add comment
COMMENT ON TABLE public.rooms IS 'Individual rooms in each hotel';

-- Create indexes
CREATE INDEX idx_rooms_hotel ON public.rooms(hotel_id);
CREATE INDEX idx_rooms_type ON public.rooms(room_type_id);
CREATE INDEX idx_rooms_status ON public.rooms(hotel_id, status);
CREATE INDEX idx_rooms_active ON public.rooms(hotel_id, is_active) WHERE is_active = true;

-- Enable RLS
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;

-- Add updated_at trigger
CREATE TRIGGER set_rooms_updated_at
    BEFORE UPDATE ON public.rooms
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- ============================================
-- RLS POLICIES FOR ROOM_TYPES
-- ============================================

-- Users can view room types in their hotels
CREATE POLICY "Users can view hotel room types"
    ON public.room_types
    FOR SELECT
    USING (hotel_id IN (SELECT public.get_user_hotels(auth.uid())));

-- Admins and managers can manage room types
CREATE POLICY "Admins can manage room types"
    ON public.room_types
    FOR ALL
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['admin', 'manager']::public.user_role[])
    );

-- ============================================
-- RLS POLICIES FOR ROOMS
-- ============================================

-- Users can view rooms in their hotels
CREATE POLICY "Users can view hotel rooms"
    ON public.rooms
    FOR SELECT
    USING (hotel_id IN (SELECT public.get_user_hotels(auth.uid())));

-- Admins and managers can manage rooms
CREATE POLICY "Admins can manage rooms"
    ON public.rooms
    FOR ALL
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['admin', 'manager']::public.user_role[])
    );

-- Reception and housekeeping can update room status
CREATE POLICY "Staff can update room status"
    ON public.rooms
    FOR UPDATE
    USING (
        public.user_has_role(auth.uid(), hotel_id, ARRAY['reception', 'housekeeper']::public.user_role[])
    );
