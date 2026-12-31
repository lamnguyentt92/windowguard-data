-- Shorten Sarana menu URLs from /dashboard/master-data/* to /dashboard/*.

update public.menus
set href = '/dashboard/gedung',
    parent_key = 'sarana',
    sort_order = 10,
    updated_at = now()
where key = 'master-data.gedung';

update public.menus
set href = '/dashboard/ruangan',
    parent_key = 'sarana',
    sort_order = 20,
    updated_at = now()
where key = 'master-data.ruangan';
