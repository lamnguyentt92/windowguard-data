-- Funciones de solo lectura para exponer artículos públicos con el nombre del
-- autor y los conteos agregados de vistas/likes. Son necesarias porque, por
-- diseño (ver supabase/policies.sql): la tabla `likes` no tiene ninguna
-- política de SELECT, y `views` solo permite SELECT al admin o al autor del
-- artículo. Sin esta función no habría forma de mostrar "vistas" ni "me gusta"
-- en el listado/detalle sin modificar las políticas RLS existentes, algo que
-- el laboratorio prohíbe expresamente. Se ejecutan con privilegios elevados
-- únicamente para agregar conteos públicos de artículos ya públicos
-- (is_public = true); no exponen filas individuales de likes/views ni datos
-- de artículos privados.

create or replace function public.get_public_articles()
returns table (
  id uuid,
  title text,
  summary text,
  document_path text,
  image_path text,
  author_id uuid,
  author_name text,
  created_at timestamptz,
  views_count bigint,
  likes_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    a.id,
    a.title,
    a.summary,
    a.document_path,
    a.image_path,
    a.author_id,
    coalesce(u.raw_user_meta_data ->> 'full_name', 'Autor desconocido') as author_name,
    a.created_at,
    coalesce(v.views_count, 0) as views_count,
    coalesce(l.likes_count, 0) as likes_count
  from public.articles a
  join auth.users u on u.id = a.author_id
  left join (
    select article_id, count(*) as views_count from public.views group by article_id
  ) v on v.article_id = a.id
  left join (
    select article_id, count(*) as likes_count from public.likes group by article_id
  ) l on l.article_id = a.id
  where a.is_public = true
  order by a.created_at desc;
$$;

grant execute on function public.get_public_articles() to anon, authenticated;

create or replace function public.get_public_article(p_article_id uuid)
returns table (
  id uuid,
  title text,
  summary text,
  document_path text,
  image_path text,
  author_id uuid,
  author_name text,
  created_at timestamptz,
  views_count bigint,
  likes_count bigint,
  liked_by_me boolean
)
language sql
stable
security definer
set search_path = public
as $$
  select
    a.id,
    a.title,
    a.summary,
    a.document_path,
    a.image_path,
    a.author_id,
    coalesce(u.raw_user_meta_data ->> 'full_name', 'Autor desconocido') as author_name,
    a.created_at,
    coalesce(v.views_count, 0) as views_count,
    coalesce(l.likes_count, 0) as likes_count,
    exists (
      select 1 from public.likes lm
      where lm.article_id = a.id and lm.user_id = auth.uid()
    ) as liked_by_me
  from public.articles a
  join auth.users u on u.id = a.author_id
  left join (
    select article_id, count(*) as views_count from public.views group by article_id
  ) v on v.article_id = a.id
  left join (
    select article_id, count(*) as likes_count from public.likes group by article_id
  ) l on l.article_id = a.id
  where a.id = p_article_id and a.is_public = true;
$$;

grant execute on function public.get_public_article(uuid) to anon, authenticated;
