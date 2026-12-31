CREATE OR REPLACE FUNCTION public.acquire_telegram_lock(_instance_id text, _stale_threshold timestamptz)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  rows_updated int;
BEGIN
  UPDATE telegram_bot_state
  SET locked_at = now(), locked_by = _instance_id
  WHERE id = 1
    AND (locked_at IS NULL OR locked_at < _stale_threshold);

  GET DIAGNOSTICS rows_updated = ROW_COUNT;
  RETURN rows_updated > 0;
END;
$$;