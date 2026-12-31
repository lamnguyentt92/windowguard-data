-- Migration: Add ID document fields to guests table
-- Required for Austrian guest registration form (Meldeschein)

-- Create enum for document types
CREATE TYPE public.id_document_type AS ENUM ('passport', 'id_card', 'driving_license', 'other');

-- Add ID document fields to guests table
ALTER TABLE public.guests
    ADD COLUMN id_document_type public.id_document_type,
    ADD COLUMN id_document_number TEXT,
    ADD COLUMN id_document_authority TEXT,
    ADD COLUMN id_document_issue_date DATE,
    ADD COLUMN id_document_expiry_date DATE;

-- Add comments
COMMENT ON COLUMN public.guests.id_document_type IS 'Type of ID document (passport, id_card, driving_license, other)';
COMMENT ON COLUMN public.guests.id_document_number IS 'ID document number';
COMMENT ON COLUMN public.guests.id_document_authority IS 'Authority that issued the document';
COMMENT ON COLUMN public.guests.id_document_issue_date IS 'Date when document was issued';
COMMENT ON COLUMN public.guests.id_document_expiry_date IS 'Date when document expires';

-- Create index for document lookup
CREATE INDEX idx_guests_document ON public.guests(id_document_number) WHERE id_document_number IS NOT NULL;
