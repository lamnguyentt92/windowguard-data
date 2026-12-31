-- Enable realtime for matches table to track dispute status changes
ALTER TABLE public.matches REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE public.matches;

-- Enable realtime for match_resolution_log table to track resolution actions
ALTER TABLE public.match_resolution_log REPLICA IDENTITY FULL;
ALTER PUBLICATION supabase_realtime ADD TABLE public.match_resolution_log;