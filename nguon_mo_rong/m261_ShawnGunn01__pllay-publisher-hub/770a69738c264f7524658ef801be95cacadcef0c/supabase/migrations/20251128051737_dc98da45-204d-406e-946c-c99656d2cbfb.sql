-- Fix search_path for log_withdrawal_status_change function
CREATE OR REPLACE FUNCTION public.log_withdrawal_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.withdrawal_audit_log (
      withdrawal_request_id,
      action,
      performed_by,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      'status_change',
      NEW.reviewer_id,
      OLD.status,
      NEW.status,
      NEW.review_notes
    );
  END IF;
  RETURN NEW;
END;
$$;