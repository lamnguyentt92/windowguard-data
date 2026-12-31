
-- Allow admins to view all producers
CREATE POLICY "Admins can view all producers"
ON public.producers FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to manage all producers
CREATE POLICY "Admins can update all producers"
ON public.producers FOR UPDATE
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

CREATE POLICY "Admins can delete all producers"
ON public.producers FOR DELETE
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all price_lists
CREATE POLICY "Admins can view all price_lists"
ON public.price_lists FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to manage all price_lists
CREATE POLICY "Admins can update all price_lists"
ON public.price_lists FOR UPDATE
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

CREATE POLICY "Admins can delete all price_lists"
ON public.price_lists FOR DELETE
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all suppliers
CREATE POLICY "Admins can view all suppliers"
ON public.suppliers FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));
