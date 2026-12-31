
-- Allow owners to read all profiles for admin dashboard
CREATE POLICY "Owners can view all profiles"
ON public.profiles FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow owners to read all orders
CREATE POLICY "Admins can view all orders"
ON public.orders FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all commissions
CREATE POLICY "Admins can view all commissions"
ON public.commissions FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to update all commissions (for approval/payment)
CREATE POLICY "Admins can update all commissions"
ON public.commissions FOR UPDATE
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all clients
CREATE POLICY "Admins can view all clients"
ON public.clients FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all products
CREATE POLICY "Admins can view all products"
ON public.products FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));

-- Allow admins to view all referrals
CREATE POLICY "Admins can view all referrals"
ON public.referrals FOR SELECT
TO authenticated
USING (public.is_admin_or_manager(auth.uid()));
