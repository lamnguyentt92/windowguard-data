-- Add proper INSERT/UPDATE policies for contracts and incidents

-- contracts: Allow super admins and admins to insert
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'contracts' AND policyname = 'Admins can insert contracts') THEN
    CREATE POLICY "Admins can insert contracts" 
    ON public.contracts FOR INSERT 
    TO authenticated 
    WITH CHECK (
      has_role(auth.uid(), 'super_admin'::app_role) OR 
      (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
    );
  END IF;
END $$;

-- contracts: Allow super admins and admins to update
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'contracts' AND policyname = 'Admins can update contracts') THEN
    CREATE POLICY "Admins can update contracts" 
    ON public.contracts FOR UPDATE 
    TO authenticated 
    USING (
      has_role(auth.uid(), 'super_admin'::app_role) OR 
      (has_role(auth.uid(), 'admin'::app_role) AND has_publisher_access(auth.uid(), publisher_id))
    );
  END IF;
END $$;

-- incidents: Allow admins to insert
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'incidents' AND policyname = 'Admins can insert incidents') THEN
    CREATE POLICY "Admins can insert incidents" 
    ON public.incidents FOR INSERT 
    TO authenticated 
    WITH CHECK (
      has_role(auth.uid(), 'super_admin'::app_role) OR 
      has_role(auth.uid(), 'admin'::app_role)
    );
  END IF;
END $$;

-- incidents: Allow admins to update
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'incidents' AND policyname = 'Admins can update incidents') THEN
    CREATE POLICY "Admins can update incidents" 
    ON public.incidents FOR UPDATE 
    TO authenticated 
    USING (
      has_role(auth.uid(), 'super_admin'::app_role) OR 
      has_role(auth.uid(), 'admin'::app_role)
    );
  END IF;
END $$;