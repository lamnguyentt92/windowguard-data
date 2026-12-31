-- Direct booking public profile + settings + inquiry foundation (non-breaking).

create table if not exists public.property_public_profiles (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  public_slug text not null,
  is_published boolean not null default false,
  public_title text,
  public_description text,
  public_location_label text,
  public_property_type text,
  public_bedrooms numeric(6,2),
  public_bathrooms numeric(6,2),
  public_guest_capacity integer,
  public_amenities jsonb not null default '[]'::jsonb,
  public_rules jsonb not null default '[]'::jsonb,
  check_in_instructions_public text,
  check_out_instructions_public text,
  cancellation_policy_public text,
  created_by uuid references public.profiles(id) on delete set null,
  metadata jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (workspace_id, property_id),
  unique (public_slug)
);

create table if not exists public.direct_booking_settings (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  enabled boolean not null default false,
  booking_mode text not null default 'request_to_book' check (booking_mode in ('inquiry_only','request_to_book','instant_book_payment_required')),
  payment_mode text not null default 'none' check (payment_mode in ('none','full_payment','deposit')),
  currency text not null default 'USD',
  nightly_rate numeric(12,2),
  monthly_rate numeric(12,2),
  cleaning_fee numeric(12,2),
  taxes_fees_percentage numeric(6,3),
  minimum_nights integer,
  maximum_nights integer,
  require_manual_approval boolean not null default true,
  allow_inquiries boolean not null default true,
  allow_booking_requests boolean not null default true,
  stripe_payments_enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (workspace_id, property_id)
);

create table if not exists public.property_inquiries (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade,
  public_profile_id uuid references public.property_public_profiles(id) on delete set null,
  name text not null,
  email text not null,
  phone text,
  message text not null,
  preferred_dates text,
  status text not null default 'new' check (status in ('new','responded','archived','converted_to_request')),
  source text not null default 'direct_booking_public_page',
  metadata jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists property_public_profiles_workspace_idx on public.property_public_profiles(workspace_id);
create index if not exists property_public_profiles_property_idx on public.property_public_profiles(property_id);
create index if not exists property_public_profiles_published_idx on public.property_public_profiles(is_published);
create index if not exists property_inquiries_workspace_idx on public.property_inquiries(workspace_id);
create index if not exists property_inquiries_property_idx on public.property_inquiries(property_id);
create index if not exists property_inquiries_status_idx on public.property_inquiries(status);
create index if not exists property_inquiries_email_idx on public.property_inquiries(email);

alter table public.property_public_profiles enable row level security;
alter table public.direct_booking_settings enable row level security;
alter table public.property_inquiries enable row level security;

drop policy if exists property_public_profiles_public_read on public.property_public_profiles;
create policy property_public_profiles_public_read on public.property_public_profiles
for select to anon, authenticated using (is_published = true);

drop policy if exists property_public_profiles_workspace_manage on public.property_public_profiles;
create policy property_public_profiles_workspace_manage on public.property_public_profiles
for all to authenticated
using (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']))
with check (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']));

drop policy if exists direct_booking_settings_workspace_manage on public.direct_booking_settings;
create policy direct_booking_settings_workspace_manage on public.direct_booking_settings
for all to authenticated
using (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']))
with check (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']));

drop policy if exists property_inquiries_workspace_read on public.property_inquiries;
create policy property_inquiries_workspace_read on public.property_inquiries
for select to authenticated
using (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host','property_owner']));

drop policy if exists property_inquiries_workspace_update on public.property_inquiries;
create policy property_inquiries_workspace_update on public.property_inquiries
for update to authenticated
using (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']))
with check (public.has_workspace_role(workspace_id, array['workspace_owner','property_manager','host']));

create or replace function public.capture_property_inquiry_from_booking_request()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.inquiry_type = 'general_inquiry' then
    insert into public.property_inquiries (workspace_id, property_id, name, email, phone, message, preferred_dates, source, metadata)
    values (new.workspace_id, new.property_id, new.guest_name, new.guest_email, new.guest_phone, coalesce(new.message, ''),
      case when new.check_in is not null and new.check_out is not null then concat(new.check_in::text, ' to ', new.check_out::text) else null end,
      coalesce(new.source, 'direct_booking_public_page'),
      jsonb_build_object('direct_booking_request_id', new.id));
  end if;
  return new;
end;
$$;

drop trigger if exists trg_capture_property_inquiry_from_booking_request on public.direct_booking_requests;
create trigger trg_capture_property_inquiry_from_booking_request
after insert on public.direct_booking_requests
for each row execute function public.capture_property_inquiry_from_booking_request();
