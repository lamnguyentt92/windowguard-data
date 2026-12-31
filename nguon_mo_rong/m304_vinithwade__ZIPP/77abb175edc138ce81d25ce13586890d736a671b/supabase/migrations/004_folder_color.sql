-- ============================================================
-- Folder color: lets users pick a swatch per folder so the
-- dashboard / folder lists are visually scannable.
--
-- Allowed values are the keys from the create-folder dialog.
-- ============================================================

alter table public.folders
  add column if not exists color text not null default 'violet'
  check (color in ('violet', 'orange', 'pink', 'green', 'red', 'rainbow'));
