-- File uploads + private storage alignment pass.
-- Keeps existing public.file_uploads table as source-of-truth while exposing file_assets compatibility view.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'propflow-private-files',
  'propflow-private-files',
  false,
  52428800,
  array[
    'image/jpeg','image/png','image/webp','application/pdf','text/csv',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'video/mp4','video/quicktime'
  ]::text[]
)
on conflict (id) do update
set public = false,
    file_size_limit = 52428800,
    allowed_mime_types = excluded.allowed_mime_types;

alter table public.file_uploads
  add column if not exists original_file_name text,
  add column if not exists deleted_at timestamptz,
  add column if not exists is_deleted boolean not null default false,
  add column if not exists document_type text,
  add column if not exists photo_type text,
  add column if not exists description text,
  add column if not exists bucket_id text generated always as (coalesce(bucket_name, 'workspace-files')) stored,
  add column if not exists storage_path text generated always as (file_path) stored,
  add column if not exists updated_at timestamptz not null default now();

create or replace view public.file_assets as
select
  id,
  workspace_id,
  coalesce(bucket_name, 'workspace-files') as bucket_id,
  file_path as storage_path,
  coalesce(file_name, original_file_name, split_part(file_path, '/', array_length(string_to_array(file_path, '/'), 1))) as file_name,
  original_file_name,
  mime_type,
  file_size,
  file_category,
  entity_type,
  entity_id,
  property_id,
  uploaded_by,
  coalesce(description, notes) as description,
  photo_type,
  document_type,
  'workspace_private'::text as visibility,
  coalesce(status, case when archived_at is not null then 'archived' else 'active' end) as status,
  coalesce(is_deleted, archived_at is not null) as is_deleted,
  coalesce(deleted_at, archived_at) as deleted_at,
  created_at,
  updated_at
from public.file_uploads;
