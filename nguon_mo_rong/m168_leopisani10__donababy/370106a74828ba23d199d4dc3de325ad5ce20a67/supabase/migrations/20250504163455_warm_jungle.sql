/*
  # Document Verification System

  1. New Tables
    - `documents`
      - Stores document information and verification status
      - Links to profiles table
      - Tracks document type, status, and verification history
    - `document_types`
      - Predefined document types required for verification
    - `verification_logs`
      - Audit trail for verification process
      - Records status changes and admin actions

  2. Security
    - Enable RLS on all tables
    - Strict access control for verification process
    - Document access limited to owners and admins
*/

-- Document Types
CREATE TABLE document_types (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  description text,
  required boolean DEFAULT false,
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Documents
CREATE TABLE documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
  document_type_id uuid REFERENCES document_types(id) ON DELETE RESTRICT,
  file_url text NOT NULL,
  file_name text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  rejection_reason text,
  verified_at timestamptz,
  verified_by uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT valid_status CHECK (status IN ('pending', 'verified', 'rejected'))
);

-- Verification Logs
CREATE TABLE verification_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id uuid REFERENCES documents(id) ON DELETE CASCADE,
  action text NOT NULL,
  status text NOT NULL,
  notes text,
  performed_by uuid REFERENCES profiles(id),
  created_at timestamptz DEFAULT now() NOT NULL
);

-- Enable RLS
ALTER TABLE document_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE verification_logs ENABLE ROW LEVEL SECURITY;

-- Document Types Policies
CREATE POLICY "Document types are viewable by everyone"
  ON document_types FOR SELECT
  USING (true);

-- Documents Policies
CREATE POLICY "Users can view their own documents"
  ON documents FOR SELECT
  USING (auth.uid() = profile_id);

CREATE POLICY "Users can upload their own documents"
  ON documents FOR INSERT
  WITH CHECK (auth.uid() = profile_id);

CREATE POLICY "Users can update their own pending documents"
  ON documents FOR UPDATE
  USING (auth.uid() = profile_id AND status = 'pending');

-- Verification Logs Policies
CREATE POLICY "Users can view logs for their own documents"
  ON verification_logs FOR SELECT
  USING (EXISTS (
    SELECT 1 FROM documents
    WHERE documents.id = verification_logs.document_id
    AND documents.profile_id = auth.uid()
  ));

-- Triggers
CREATE TRIGGER update_documents_updated_at
  BEFORE UPDATE ON documents
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at();

-- Insert required document types
INSERT INTO document_types (name, description, required) VALUES
  ('ID_FRONT', 'Frente do documento de identidade', true),
  ('ID_BACK', 'Verso do documento de identidade', true),
  ('CPF', 'CPF', true),
  ('ADDRESS_PROOF', 'Comprovante de residência', true),
  ('CRIMINAL_RECORD', 'Certidão de antecedentes criminais', true),
  ('PROFESSIONAL_CERTIFICATION', 'Certificação profissional', false),
  ('FIRST_AID_CERTIFICATION', 'Certificação de primeiros socorros', false);