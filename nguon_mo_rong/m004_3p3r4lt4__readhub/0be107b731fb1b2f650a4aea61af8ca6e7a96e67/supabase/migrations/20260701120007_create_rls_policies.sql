-- RLS POLICIES
-- Políticas de seguridad a nivel de fila para todas las tablas del esquema.
-- RLS ya fue habilitado (enable row level security) en las migraciones de creación de tablas.

-- Helper: determina si el usuario autenticado tiene rol 'admin' en profiles.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- PROFILES
-- Cada usuario únicamente puede ver y modificar su perfil.
create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- ARTICLES
-- SELECT: todos pueden leer artículos públicos.
create policy "articles_select_public"
  on public.articles for select
  to public
  using (is_public = true);

-- INSERT: solo usuarios autenticados, y únicamente como autor propio.
create policy "articles_insert_authenticated"
  on public.articles for insert
  to authenticated
  with check (author_id = auth.uid());

-- UPDATE: solo el autor.
create policy "articles_update_author"
  on public.articles for update
  to authenticated
  using (author_id = auth.uid())
  with check (author_id = auth.uid());

-- DELETE: solo el autor.
create policy "articles_delete_author"
  on public.articles for delete
  to authenticated
  using (author_id = auth.uid());

-- COMMENTS
-- SELECT: leer todos.
create policy "comments_select_all"
  on public.comments for select
  to public
  using (true);

-- INSERT: crear autenticado.
create policy "comments_insert_authenticated"
  on public.comments for insert
  to authenticated
  with check (user_id = auth.uid());

-- UPDATE: editar solo autor.
create policy "comments_update_author"
  on public.comments for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- DELETE: eliminar autor o admin.
create policy "comments_delete_author_or_admin"
  on public.comments for delete
  to authenticated
  using (user_id = auth.uid() or public.is_admin());

-- LIKES
-- INSERT: solo autenticado.
create policy "likes_insert_authenticated"
  on public.likes for insert
  to authenticated
  with check (user_id = auth.uid());

-- DELETE: solo propietario.
create policy "likes_delete_owner"
  on public.likes for delete
  to authenticated
  using (user_id = auth.uid());

-- VIEWS
-- INSERT: usuarios autenticados.
create policy "views_insert_authenticated"
  on public.views for insert
  to authenticated
  with check (user_id = auth.uid());

-- SELECT: solo administradores o el autor del artículo.
create policy "views_select_admin_or_article_author"
  on public.views for select
  to authenticated
  using (
    public.is_admin()
    or exists (
      select 1 from public.articles a
      where a.id = views.article_id and a.author_id = auth.uid()
    )
  );

-- FAVORITES
-- SELECT: solo el propietario.
create policy "favorites_select_owner"
  on public.favorites for select
  to authenticated
  using (user_id = auth.uid());

-- INSERT: solo el propietario.
create policy "favorites_insert_owner"
  on public.favorites for insert
  to authenticated
  with check (user_id = auth.uid());

-- DELETE: solo el propietario.
create policy "favorites_delete_owner"
  on public.favorites for delete
  to authenticated
  using (user_id = auth.uid());
