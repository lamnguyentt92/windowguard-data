-- Separate Gedung and Ruangan from Master Data into a Sarana sidebar collapse.

insert into public.menus (key, label, href, icon, parent_key, sort_order, roles, is_active)
values (
  'sarana',
  'Sarana',
  '/dashboard/sarana',
  'Building2',
  null,
  25,
  ARRAY['Admin', 'Prodi', 'Staff'],
  true
)
on conflict (key) do update set
  label = excluded.label,
  href = excluded.href,
  icon = excluded.icon,
  parent_key = excluded.parent_key,
  sort_order = excluded.sort_order,
  roles = excluded.roles,
  is_active = excluded.is_active,
  deleted_at = null,
  updated_at = now();

update public.menus
set parent_key = 'sarana',
    href = case key
      when 'master-data.gedung' then '/dashboard/gedung'
      when 'master-data.ruangan' then '/dashboard/ruangan'
      else href
    end,
    sort_order = case key
      when 'master-data.gedung' then 10
      when 'master-data.ruangan' then 20
      else sort_order
    end,
    is_active = true,
    deleted_at = null,
    updated_at = now()
where key in ('master-data.gedung', 'master-data.ruangan');
