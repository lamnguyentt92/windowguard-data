-- MFA/TOTP is intentionally not part of the application login flow.
-- Keep this cleanup migration so databases that already applied migration 058
-- converge to the same password-only authentication schema.

drop function if exists public.consume_mfa_recovery_code(uuid, text);
drop function if exists public.replace_mfa_recovery_codes(uuid, text[]);
drop table if exists public.user_mfa_recovery_codes;

alter table if exists public.auth_sessions
  drop constraint if exists auth_sessions_assurance_level_check;

alter table if exists public.auth_sessions
  drop column if exists assurance_level,
  drop column if exists step_up_at;
