-- Fix search_path for all security definer functions
CREATE OR REPLACE FUNCTION public.log_kyc_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.kyc_audit_log (
      kyc_request_id,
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

CREATE OR REPLACE FUNCTION public.log_match_resolution()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF OLD.winner_player_id IS DISTINCT FROM NEW.winner_player_id 
     OR OLD.status IS DISTINCT FROM NEW.status THEN
    INSERT INTO public.match_resolution_log (
      match_id,
      action,
      performed_by,
      old_winner,
      new_winner,
      old_status,
      new_status,
      notes
    ) VALUES (
      NEW.id,
      'manual_resolution',
      NEW.resolved_by,
      OLD.winner_player_id,
      NEW.winner_player_id,
      OLD.status,
      NEW.status,
      NEW.manual_resolution_reason
    );
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;