-- Allow the capture save flow to clean up a newly-created stray when the
-- subsequent capture insert fails. Only genuinely unreferenced rows can be removed.

create or replace function public.cleanup_orphan_stray(p_stray_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.stray_cats stray
  where stray.id = p_stray_id
    and auth.uid() is not null
    and not exists (
      select 1
      from public.captures capture
      where capture.stray_cat_id = stray.id
    );
$$;

revoke all on function public.cleanup_orphan_stray(uuid) from public;
grant execute on function public.cleanup_orphan_stray(uuid) to authenticated;
