-- Add company_contexts to the Realtime publication so that
-- client-side subscriptions (e.g. GlobalMissingContextBanner)
-- receive postgres_changes events when context is created/updated.
ALTER PUBLICATION supabase_realtime ADD TABLE company_contexts;
