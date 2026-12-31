-- ============================================================
-- Atomic per-user monthly usage counters.
-- Uses INSERT ... ON CONFLICT DO UPDATE for race-free increments.
-- Called from server-side workers (service-role bypasses RLS).
-- ============================================================

create or replace function public.increment_usage(
  p_user_id uuid,
  p_month date,
  p_documents int default 0,
  p_audio_minutes int default 0,
  p_tokens_in bigint default 0,
  p_tokens_out bigint default 0
)
returns public.usage_meter
language plpgsql
security definer
as $$
declare
  result public.usage_meter;
begin
  insert into public.usage_meter (
    user_id, month, documents, audio_minutes, ai_tokens_in, ai_tokens_out
  )
  values (
    p_user_id, p_month, p_documents, p_audio_minutes, p_tokens_in, p_tokens_out
  )
  on conflict (user_id, month) do update
  set
    documents     = usage_meter.documents     + EXCLUDED.documents,
    audio_minutes = usage_meter.audio_minutes + EXCLUDED.audio_minutes,
    ai_tokens_in  = usage_meter.ai_tokens_in  + EXCLUDED.ai_tokens_in,
    ai_tokens_out = usage_meter.ai_tokens_out + EXCLUDED.ai_tokens_out
  returning * into result;
  return result;
end;
$$;

-- Service role calls this; clients never need to.
revoke execute on function public.increment_usage(uuid, date, int, int, bigint, bigint) from public;
grant   execute on function public.increment_usage(uuid, date, int, int, bigint, bigint) to service_role;
