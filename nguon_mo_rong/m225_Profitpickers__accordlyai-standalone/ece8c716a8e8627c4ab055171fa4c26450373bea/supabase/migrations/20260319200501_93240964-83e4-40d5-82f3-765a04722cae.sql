
-- Function to auto-calculate commissions when order is confirmed
CREATE OR REPLACE FUNCTION public.calculate_order_commissions()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  rule RECORD;
  calc_amount numeric;
BEGIN
  -- Only fire when status changes TO 'confermato'
  IF NEW.status = 'confermato' AND (OLD.status IS DISTINCT FROM 'confermato') THEN
    -- Delete any existing pending commissions for this order (recalculation)
    DELETE FROM public.commissions 
    WHERE order_id = NEW.id AND status = 'pending';

    -- Loop through active rules for this user
    FOR rule IN
      SELECT * FROM public.commission_rules
      WHERE user_id = NEW.user_id
        AND is_active = true
        AND (min_amount IS NULL OR min_amount <= NEW.total_amount)
        AND (max_amount IS NULL OR max_amount >= NEW.total_amount)
      ORDER BY percentage DESC
      LIMIT 1  -- Apply best matching rule
    LOOP
      calc_amount := ROUND((NEW.total_amount * rule.percentage / 100), 2);

      INSERT INTO public.commissions (
        user_id, order_id, rule_id, order_amount,
        commission_pct, commission_amount, month, year, status
      ) VALUES (
        NEW.user_id, NEW.id, rule.id, NEW.total_amount,
        rule.percentage, calc_amount,
        EXTRACT(MONTH FROM NOW())::int,
        EXTRACT(YEAR FROM NOW())::int,
        'pending'
      );
    END LOOP;
  END IF;

  RETURN NEW;
END;
$$;

-- Trigger on orders table
CREATE TRIGGER trg_calculate_commissions
  AFTER UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.calculate_order_commissions();
