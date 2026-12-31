-- Continue fixing remaining tables

-- 3. packages table: Restrict to authenticated users (pricing data)
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view packages" ON public.packages;
DROP POLICY IF EXISTS "Public can view packages" ON public.packages;
DROP POLICY IF EXISTS "Authenticated users can view packages" ON public.packages;
DROP POLICY IF EXISTS "Super admins can manage packages" ON public.packages;

CREATE POLICY "Authenticated users can view packages" 
ON public.packages FOR SELECT 
TO authenticated 
USING (true);

CREATE POLICY "Super admins can manage packages" 
ON public.packages FOR ALL 
TO authenticated 
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));

-- 4. addons table: Restrict to authenticated users
ALTER TABLE public.addons ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can view addons" ON public.addons;
DROP POLICY IF EXISTS "Public can view addons" ON public.addons;
DROP POLICY IF EXISTS "Authenticated users can view addons" ON public.addons;
DROP POLICY IF EXISTS "Super admins can manage addons" ON public.addons;

CREATE POLICY "Authenticated users can view addons" 
ON public.addons FOR SELECT 
TO authenticated 
USING (true);

CREATE POLICY "Super admins can manage addons" 
ON public.addons FOR ALL 
TO authenticated 
USING (has_role(auth.uid(), 'super_admin'::app_role))
WITH CHECK (has_role(auth.uid(), 'super_admin'::app_role));