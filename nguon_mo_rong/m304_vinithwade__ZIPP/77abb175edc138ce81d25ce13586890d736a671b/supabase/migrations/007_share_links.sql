-- ============================================================
-- Public, link-based sharing.
-- A share_link gives anyone with the URL token read access to a
-- single document or a single folder. Owners can create / revoke.
-- For invite-by-email-style sharing, the existing `shares` table stays.
-- ============================================================

create type share_link_perm as enum ('view', 'edit');

create table public.share_links (
  id          uuid primary key default uuid_generate_v4(),
  document_id uuid references public.documents(id) on delete cascade,
  folder_id   uuid references public.folders(id) on delete cascade,
  token       text not null unique,
  permission  share_link_perm not null default 'view',
  created_by  uuid not null references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  expires_at  timestamptz,
  -- Exactly one of document_id / folder_id must be set
  check ((document_id is not null) <> (folder_id is not null))
);

create index share_links_token_idx     on public.share_links (token);
create index share_links_doc_idx       on public.share_links (document_id);
create index share_links_folder_idx    on public.share_links (folder_id);
create index share_links_created_by_idx on public.share_links (created_by);

alter table public.share_links enable row level security;

-- Owners can fully manage their own links
create policy "share_links owner all" on public.share_links
  for all
  using  (auth.uid() = created_by)
  with check (auth.uid() = created_by);

-- Token resolution happens server-side using the service role
-- (so we don't need a permissive public select policy).
