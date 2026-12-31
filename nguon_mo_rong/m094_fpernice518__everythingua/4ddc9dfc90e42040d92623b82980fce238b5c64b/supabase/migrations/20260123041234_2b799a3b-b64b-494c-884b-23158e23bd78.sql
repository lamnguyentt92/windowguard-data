-- Add fcm_token column to notification_settings table for Firebase Cloud Messaging
ALTER TABLE public.notification_settings 
ADD COLUMN IF NOT EXISTS fcm_token TEXT;

-- Add comment for documentation
COMMENT ON COLUMN public.notification_settings.fcm_token IS 'Firebase Cloud Messaging token for push notifications';