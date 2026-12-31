-- Auth + workspace signup/join alignment (additive only)
alter table if exists public.workspaces add column if not exists number_of_properties integer;
alter table if exists public.workspaces add column if not exists subscription_plan text;

alter table if exists public.workspace_members add column if not exists email text;
alter table if exists public.workspace_members add column if not exists joined_at timestamptz;

alter table if exists public.workspace_invites add column if not exists invite_code text;
alter table if exists public.workspace_invites add column if not exists invite_token text;

alter table if exists public.profiles add column if not exists phone text;
alter table if exists public.profiles add column if not exists avatar_url text;
alter table if exists public.profiles add column if not exists account_status text not null default 'active';

update public.workspace_invites set invite_token = token where invite_token is null and token is not null;
update public.workspace_invites set invite_code = workspace_code where invite_code is null and workspace_code is not null;
update public.workspace_members member set email = lower(profile.email) from public.profiles profile where member.user_id = profile.id and member.email is null;

create unique index if not exists workspace_invites_invite_token_key on public.workspace_invites (invite_token) where invite_token is not null;
create index if not exists workspace_invites_invite_code_idx on public.workspace_invites (invite_code);
create index if not exists workspace_members_email_idx on public.workspace_members (lower(email));

-- tighten invite acceptance to matching email
create or replace function public.invite_email_matches_auth(invite_email text)
returns boolean
language sql
stable
as $$
  select lower(coalesce(invite_email,'')) = lower(coalesce((select auth.email()),''));
$$;

drop policy if exists workspace_invites_update_owner_or_accepting_user on public.workspace_invites;
create policy workspace_invites_update_owner_or_accepting_user
on public.workspace_invites
for update
using (
  public.has_workspace_role(workspace_id, array['workspace_owner','company_admin'])
  or public.invite_email_matches_auth(email)
)
with check (
  (public.has_workspace_role(workspace_id, array['workspace_owner','company_admin']))
  or (
    public.invite_email_matches_auth(email)
    and status in ('pending','accepted','expired','revoked')
  )
);
