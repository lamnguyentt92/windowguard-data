/*
  # Create Date Nights Table

  1. New Tables
    - `date_nights`
      - `id` (uuid, primary key)
      - `title` (text, not null)
      - `description` (text)
      - `date` (date, not null)
      - `time` (time, not null)
      - `location` (text)
      - `status` (text, check constraint)
      - `created_by` (uuid, references profiles)
      - `scenes` (text array for scene IDs)
      - `toys` (text array for toy IDs)
      - `notes` (text)
      - `is_private` (boolean, default false)
      - `rating` (integer, 1-5)
      - `created_at` (timestamp)
      - `updated_at` (timestamp)

  2. Security
    - Enable RLS on date_nights table
    - Add policies for users to access their own and partner's date nights
*/

-- Create date_nights table
CREATE TABLE IF NOT EXISTS date_nights (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  date date NOT NULL,
  time time NOT NULL,
  location text,
  status text DEFAULT 'upcoming' CHECK (status IN ('upcoming', 'completed', 'cancelled')),
  created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  scenes text[] DEFAULT '{}',
  toys text[] DEFAULT '{}',
  notes text,
  is_private boolean DEFAULT false,
  rating integer CHECK (rating >= 1 AND rating <= 5),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Enable RLS
ALTER TABLE date_nights ENABLE ROW LEVEL SECURITY;

-- RLS Policies for date_nights table

-- SELECT: Users can read their own date nights and their partner's date nights
CREATE POLICY "DateNights: Read own and partner date nights"
  ON date_nights
  FOR SELECT
  TO authenticated
  USING (
    created_by = auth.uid() OR 
    created_by IN (
      SELECT partner_id 
      FROM profiles 
      WHERE id = auth.uid() AND partner_id IS NOT NULL
    )
  );

-- INSERT: Users can create date nights for themselves
CREATE POLICY "DateNights: Create own date nights"
  ON date_nights
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

-- UPDATE: Users can update their own date nights
CREATE POLICY "DateNights: Update own date nights"
  ON date_nights
  FOR UPDATE
  TO authenticated
  USING (created_by = auth.uid())
  WITH CHECK (created_by = auth.uid());

-- DELETE: Users can delete their own date nights
CREATE POLICY "DateNights: Delete own date nights"
  ON date_nights
  FOR DELETE
  TO authenticated
  USING (created_by = auth.uid());

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_date_nights_created_by ON date_nights(created_by);
CREATE INDEX IF NOT EXISTS idx_date_nights_date ON date_nights(date);
CREATE INDEX IF NOT EXISTS idx_date_nights_status ON date_nights(status);

-- Create trigger for updated_at
CREATE TRIGGER update_date_nights_updated_at BEFORE UPDATE ON date_nights
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();