ALTER TABLE public.subscription_plans 
ADD COLUMN stripe_price_monthly text DEFAULT NULL,
ADD COLUMN stripe_price_yearly text DEFAULT NULL,
ADD COLUMN stripe_product_id text DEFAULT NULL;