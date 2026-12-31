-- Igual que con los artículos: `profiles` no tiene columna de nombre, solo
-- auth.users.raw_user_meta_data tiene 'full_name'. comments_select_all ya
-- permite lectura pública de comentarios (using (true)); esta función no
-- amplía ningún acceso, solo añade el nombre del autor a esa misma lectura
-- ya pública, evitando exponer auth.users directamente vía PostgREST.
create or replace function public.get_article_comments(p_article_id uuid)
returns table (
  id uuid,
  article_id uuid,
  user_id uuid,
  author_name text,
  comment text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select
    c.id,
    c.article_id,
    c.user_id,
    coalesce(u.raw_user_meta_data ->> 'full_name', 'Usuario') as author_name,
    c.comment,
    c.created_at
  from public.comments c
  join auth.users u on u.id = c.user_id
  where c.article_id = p_article_id
  order by c.created_at asc;
$$;

grant execute on function public.get_article_comments(uuid) to anon, authenticated;
