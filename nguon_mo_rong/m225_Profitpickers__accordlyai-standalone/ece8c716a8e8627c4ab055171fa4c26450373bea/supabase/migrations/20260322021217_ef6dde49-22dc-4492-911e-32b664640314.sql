ALTER TABLE public.aira_settings ADD COLUMN notify_call_summary boolean NOT NULL DEFAULT false;
ALTER TABLE public.aira_settings ADD COLUMN notify_summary_channel text NOT NULL DEFAULT 'sms';