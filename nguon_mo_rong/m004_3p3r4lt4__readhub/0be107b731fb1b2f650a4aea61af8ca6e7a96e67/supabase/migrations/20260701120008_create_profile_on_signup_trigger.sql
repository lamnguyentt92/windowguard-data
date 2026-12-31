-- Crea automáticamente la fila en public.profiles cuando Supabase Auth inserta
-- un nuevo usuario en auth.users. Es necesaria porque profiles no tiene (ni debe
-- tener, según supabase/policies.sql) una política RLS de INSERT: un usuario
-- recién registrado no podría crear su propia fila de perfil desde el cliente.
-- El rol siempre se fija en 'reader', ignorando cualquier metadata enviada por
-- el cliente, para impedir que alguien se autoasigne 'writer'/'admin' al registrarse.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, birth_date, phone, role)
  values (
    new.id,
    nullif(new.raw_user_meta_data ->> 'birth_date', '')::date,
    new.raw_user_meta_data ->> 'phone',
    'reader'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

revoke execute on function public.handle_new_user() from anon, authenticated, public;
