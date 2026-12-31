-- Migration: Add phone and Telegram chat ID to notification_recipients
-- Enables WhatsApp (via Twilio) and Telegram notifications per recipient.

ALTER TABLE public.notification_recipients
  ADD COLUMN IF NOT EXISTS phone TEXT DEFAULT '',
  ADD COLUMN IF NOT EXISTS telegram_chat_id TEXT DEFAULT '';

COMMENT ON COLUMN public.notification_recipients.phone IS 'Phone number in international format (e.g. +39XXXXXXXXXX) for WhatsApp/SMS via Twilio';
COMMENT ON COLUMN public.notification_recipients.telegram_chat_id IS 'Telegram chat_id to send notifications via Telegram bot';
