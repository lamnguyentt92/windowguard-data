-- Migration: Create audit_log table for tracking all changes
-- Single table design for simplicity - all entity types in one place
-- guest_id column allows easy querying of "all changes related to a guest"

CREATE TABLE public.audit_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,

    -- What entity was changed
    entity_type TEXT NOT NULL,  -- 'guest', 'reservation', 'therapy', 'documentation', etc.
    entity_id UUID NOT NULL,    -- The ID of the changed record

    -- Link to guest for easy querying (NULL for non-guest-related changes)
    guest_id UUID REFERENCES public.guests(id) ON DELETE SET NULL,

    -- What happened
    action TEXT NOT NULL,       -- 'create', 'update', 'delete', 'check_in', 'check_out', etc.
    changes JSONB,              -- {field: {old: value, new: value}, ...} or full record for create/delete

    -- Who and when
    performed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    performed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Optional metadata
    notes TEXT                  -- Optional description of the change
);

-- Indexes for common query patterns
CREATE INDEX idx_audit_log_guest_id ON public.audit_log(guest_id) WHERE guest_id IS NOT NULL;
CREATE INDEX idx_audit_log_entity ON public.audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_log_hotel_time ON public.audit_log(hotel_id, performed_at DESC);
CREATE INDEX idx_audit_log_performed_by ON public.audit_log(performed_by) WHERE performed_by IS NOT NULL;

-- RLS policies
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;

-- Users can view audit logs for their hotels
CREATE POLICY "Users can view audit logs for their hotels"
    ON public.audit_log FOR SELECT
    USING (
        hotel_id IN (SELECT hotel_id FROM public.user_hotel_roles WHERE user_id = auth.uid() AND is_active = true)
    );

-- Users with appropriate roles can insert audit logs
CREATE POLICY "Users can insert audit logs for their hotels"
    ON public.audit_log FOR INSERT
    WITH CHECK (
        hotel_id IN (SELECT hotel_id FROM public.user_hotel_roles WHERE user_id = auth.uid() AND is_active = true)
    );

-- Comments
COMMENT ON TABLE public.audit_log IS 'Centralized audit trail for all entity changes';
COMMENT ON COLUMN public.audit_log.entity_type IS 'Type of entity: guest, reservation, therapy, documentation, etc.';
COMMENT ON COLUMN public.audit_log.entity_id IS 'UUID of the changed record';
COMMENT ON COLUMN public.audit_log.guest_id IS 'Link to guest for easy querying of all guest-related changes';
COMMENT ON COLUMN public.audit_log.action IS 'Action performed: create, update, delete, check_in, check_out, etc.';
COMMENT ON COLUMN public.audit_log.changes IS 'JSON object with changed fields: {field: {old: value, new: value}}';
