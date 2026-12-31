
-- Add 'sospeso' to order_status enum
ALTER TYPE public.order_status ADD VALUE IF NOT EXISTS 'sospeso';

-- Add contestation_days to producers table (configurable per producer)
ALTER TABLE public.producers ADD COLUMN IF NOT EXISTS contestation_days integer DEFAULT 14;

-- Add delivered_at to orders to track delivery date for contestation period
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS delivered_at timestamptz;
