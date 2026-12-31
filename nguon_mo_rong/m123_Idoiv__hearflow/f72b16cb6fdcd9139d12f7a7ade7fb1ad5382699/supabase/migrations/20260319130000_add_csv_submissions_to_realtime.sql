-- Add csv_submissions to Supabase Realtime publication
-- Required for dashboard realtime "sources analyzed" counter to update
-- when CSV rows are processed.
ALTER PUBLICATION supabase_realtime ADD TABLE csv_submissions;
