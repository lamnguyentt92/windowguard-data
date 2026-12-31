-- 0024: la tienda pública muestra TODOS los productos disponibles del comercio (no solo los de un catálogo
-- publicado), agrupados por categoría, y el cliente puede pedir desde ahí.
--   * get_public_storefront: además de los catálogos (colecciones), devuelve las categorías, los productos
--     disponibles, si tiene logo y si está abierto ahora. Mismos campos seguros: nada de datos personales.
--   * get_public_product_image: la foto de cualquier producto DISPONIBLE de un comercio activo y con suscripción
--     vigente (antes solo de productos dentro de un catálogo publicado; ahora toda la tienda es pública).
--   * get_public_logo: el logo del comercio para la cabecera de la tienda (misma regla).
--   * create_web_order_link: p_publication puede ser null = enlace para pedir de toda la tienda.
--   * submit_web_order: con enlace de toda la tienda, cada producto debe ser del comercio, estar disponible y tener
--     precio visible (con enlace de un catálogo sigue exigiendo que esté en ese catálogo).

create or replace function public.get_public_storefront(p_slug text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t public.tenants;
begin
  select * into t from public.tenants where slug = lower(coalesce(p_slug, ''))::extensions.citext;
  if not found or t.status <> 'active' then return null; end if;
  if not public.tenant_is_billable(t.id) then
    return jsonb_build_object('available', false,
      'business', (select jsonb_build_object('name', b.display_name) from public.tenant_branding b where b.tenant_id = t.id));
  end if;
  return jsonb_build_object('available', true,
    'business', (select jsonb_build_object('name', b.display_name, 'accent_color', b.accent_color,
        'currency', s.currency, 'has_logo', b.logo_path is not null, 'is_open', public.tenant_is_open_now(t.id),
        'accepts_delivery', s.accepts_delivery, 'accepts_pickup', s.accepts_pickup,
        'whatsapp', (select regexp_replace(w.display_phone, '\D', '', 'g') from public.tenant_whatsapp_accounts w
                      where w.tenant_id = t.id and w.status = 'connected'))
      from public.tenant_branding b join public.tenant_settings s on s.tenant_id = b.tenant_id where b.tenant_id = t.id),
    'publications', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'description', p.description,
        'has_cover', p.cover_path is not null,
        'item_count', (select count(*) from public.catalog_publication_items i where i.publication_id = p.id))
        order by p.published_at desc)
      from public.catalog_publications p where p.tenant_id = t.id and p.status = 'published'), '[]'::jsonb),
    'categories', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name) order by c.sort_order, c.name)
      from public.categories c
      where c.tenant_id = t.id and exists (select 1 from public.products pr where pr.category_id = c.id and pr.is_available)), '[]'::jsonb),
    'products', coalesce((select jsonb_agg(jsonb_build_object('id', pr.id, 'name', pr.name, 'description', pr.description,
        'price', case when pr.price_visible then pr.price end, 'price_visible', pr.price_visible,
        'has_image', pr.image_path is not null, 'category_id', pr.category_id) order by pr.sort_order, pr.name)
      from public.products pr where pr.tenant_id = t.id and pr.is_available), '[]'::jsonb));
end;
$$;

create or replace function public.get_public_product_image(p_product uuid) returns text
language sql stable security definer set search_path = '' as $$
  select pr.image_path from public.products pr
    join public.tenants t on t.id = pr.tenant_id
   where pr.id = p_product and pr.image_path is not null and pr.is_available
     and t.status = 'active' and public.tenant_is_billable(pr.tenant_id);
$$;

create function public.get_public_logo(p_slug text) returns text
language sql stable security definer set search_path = '' as $$
  select b.logo_path from public.tenants t join public.tenant_branding b on b.tenant_id = t.id
   where t.slug = lower(coalesce(p_slug, ''))::extensions.citext and t.status = 'active'
     and b.logo_path is not null and public.tenant_is_billable(t.id);
$$;

create or replace function public.create_web_order_link(p_session uuid, p_publication uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare v_s public.conversation_sessions; v_token text;
begin
  select * into v_s from public.conversation_sessions where id = p_session and closed_at is null;
  if not found then raise exception 'SESSION_CLOSED'; end if;
  -- null = toda la tienda; si se indica un catálogo, debe estar publicado y ser del mismo comercio.
  if p_publication is not null and not exists (select 1 from public.catalog_publications
                 where id = p_publication and tenant_id = v_s.tenant_id and status = 'published') then
    raise exception 'PUBLICATION_NOT_FOUND';
  end if;
  update public.web_order_links set expires_at = now()
   where session_id = p_session and submitted_at is null and expires_at > now();
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  insert into public.web_order_links (tenant_id, session_id, publication_id, token_hash, expires_at)
  values (v_s.tenant_id, p_session, p_publication, encode(extensions.digest(v_token, 'sha256'), 'hex'),
          now() + interval '24 hours');
  return v_token;
end;
$$;

create or replace function public.submit_web_order(p_token text, p_items jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_link public.web_order_links;
  v_s public.conversation_sessions;
  v_set public.tenant_settings;
  v_cart uuid;
  v_n integer;
  v_found integer;
  v_total integer;
  v_subtotal numeric(14,2);
begin
  select * into v_link from public.web_order_links
   where token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex') for update;
  if not found or v_link.submitted_at is not null or v_link.expires_at <= now() then
    raise exception 'LINK_INVALID';
  end if;
  if not public.tenant_is_billable(v_link.tenant_id) then raise exception 'TENANT_NOT_BILLABLE'; end if;
  select * into v_set from public.tenant_settings where tenant_id = v_link.tenant_id;
  if not v_set.bot_enabled then raise exception 'BOT_DISABLED'; end if;

  select * into v_s from public.conversation_sessions where id = v_link.session_id for update;
  if v_s.closed_at is not null then raise exception 'SESSION_CLOSED'; end if;
  if v_s.mode = 'human' then raise exception 'SESSION_WITH_AGENT'; end if;

  if jsonb_typeof(p_items) <> 'array' then raise exception 'ITEMS_INVALID'; end if;
  v_n := jsonb_array_length(p_items);
  if v_n < 1 or v_n > 60 then raise exception 'ITEMS_INVALID'; end if;

  if exists (with items as (select sum((i ->> 'quantity')::integer) as q from jsonb_array_elements(p_items) i
                              group by i ->> 'product_id')
             select 1 from items where q < 1 or q > 999) then
    raise exception 'ITEMS_INVALID';
  end if;
  select count(*) into v_total from (select 1 from jsonb_array_elements(p_items) i group by i ->> 'product_id') x;
  -- Cada producto: del comercio, disponible, con precio visible y (si el enlace es de un catálogo) dentro de él.
  with items as (select (i ->> 'product_id')::uuid as pid from jsonb_array_elements(p_items) i group by 1)
  select count(*) into v_found from items w
    join public.products p on p.id = w.pid and p.tenant_id = v_link.tenant_id
   where p.is_available and p.price_visible
     and (v_link.publication_id is null
          or exists (select 1 from public.catalog_publication_items pi where pi.product_id = w.pid and pi.publication_id = v_link.publication_id));
  if v_found <> v_total then raise exception 'PRODUCT_UNAVAILABLE'; end if;

  select id into v_cart from public.carts where session_id = v_s.id for update;
  if v_cart is null then
    insert into public.carts (tenant_id, session_id) values (v_s.tenant_id, v_s.id) returning id into v_cart;
  elsif (select status from public.carts where id = v_cart) = 'converted' then
    raise exception 'SESSION_COMPLETED';
  else
    update public.carts set status = 'active' where id = v_cart;
    delete from public.cart_items where cart_id = v_cart;
  end if;
  with items as (select (i ->> 'product_id')::uuid as pid, sum((i ->> 'quantity')::integer) as q
                   from jsonb_array_elements(p_items) i group by 1)
  insert into public.cart_items (tenant_id, cart_id, product_id, quantity, unit_price_snapshot)
  select v_s.tenant_id, v_cart, w.pid, w.q, p.price from items w join public.products p on p.id = w.pid;

  update public.conversation_sessions set state = 'browsing_menu' where id = v_s.id;
  update public.conversation_sessions set state = 'building_cart' where id = v_s.id;
  update public.conversation_sessions set state = 'awaiting_cart_confirmation' where id = v_s.id;
  update public.web_order_links set submitted_at = now() where id = v_link.id;

  select coalesce(sum(ci.quantity * ci.unit_price_snapshot), 0) into v_subtotal from public.cart_items ci where ci.cart_id = v_cart;
  return jsonb_build_object('tenant_id', v_s.tenant_id, 'session_id', v_s.id, 'cart_id', v_cart,
    'currency', v_set.currency, 'subtotal', v_subtotal,
    'items', (select jsonb_agg(jsonb_build_object('name', p.name, 'quantity', ci.quantity,
                'unit_price', ci.unit_price_snapshot, 'line_total', ci.quantity * ci.unit_price_snapshot) order by p.name)
                from public.cart_items ci join public.products p on p.id = ci.product_id where ci.cart_id = v_cart));
end;
$$;

revoke execute on function public.get_public_storefront(text) from public;
grant execute on function public.get_public_storefront(text) to anon, authenticated, service_role;
revoke execute on function public.get_public_product_image(uuid), public.get_public_logo(text),
  public.create_web_order_link(uuid, uuid), public.submit_web_order(text, jsonb) from public, anon, authenticated;
grant execute on function public.get_public_product_image(uuid), public.get_public_logo(text),
  public.create_web_order_link(uuid, uuid), public.submit_web_order(text, jsonb) to service_role;
