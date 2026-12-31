ALTER PUBLICATION supabase_realtime ADD TABLE public.markets;
ALTER PUBLICATION supabase_realtime ADD TABLE public.trades;
ALTER TABLE public.markets REPLICA IDENTITY FULL;
ALTER TABLE public.trades REPLICA IDENTITY FULL;