-- 0025: desvincular el número de WhatsApp de un comercio.
-- disconnect_whatsapp_account (solo service role: la llama la Server Action del dueño, que ya comprobó sesión y
-- rol): apaga el bot, borra el token cifrado de Supabase Vault y elimina la conexión. Los chats, clientes y
-- pedidos anteriores NO se tocan. Devuelve true si había una conexión. Sin conexión, el webhook ya no encuentra
-- el número y los mensajes nuevos no se procesan.
create function public.disconnect_whatsapp_account(p_tenant uuid) returns boolean
language plpgsql security definer set search_path = '' as $$
declare v_acc public.tenant_whatsapp_accounts;
begin
  select * into v_acc from public.tenant_whatsapp_accounts where tenant_id = p_tenant for update;
  if not found then return false; end if;
  update public.tenant_settings set bot_enabled = false where tenant_id = p_tenant;
  delete from public.tenant_whatsapp_accounts where id = v_acc.id;
  if v_acc.access_token_secret_id is not null then
    delete from vault.secrets where id = v_acc.access_token_secret_id;
  end if;
  return true;
end;
$$;
revoke execute on function public.disconnect_whatsapp_account(uuid) from public, anon, authenticated;
grant execute on function public.disconnect_whatsapp_account(uuid) to service_role;
