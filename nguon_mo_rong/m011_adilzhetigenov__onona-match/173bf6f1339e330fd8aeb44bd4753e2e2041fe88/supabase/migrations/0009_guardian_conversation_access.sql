-- Without this, an active guardian's queries against `matches` for their primary user
-- return nothing — matches_select_own only covers the two match participants themselves.
create policy "matches_select_guardian" on public.matches
  for select to authenticated using (
    exists (
      select 1 from public.guardian_links gl
      where gl.guardian_user_id = auth.uid()
        and gl.status = 'active'
        and (gl.primary_user_id = matches.user_a_id or gl.primary_user_id = matches.user_b_id)
    )
  );

create policy "conversations_select_guardian" on public.conversations
  for select to authenticated using (
    exists (
      select 1 from public.guardian_links gl
      join public.matches m on (m.user_a_id = gl.primary_user_id or m.user_b_id = gl.primary_user_id)
      where gl.guardian_user_id = auth.uid()
        and gl.status = 'active'
        and m.id = conversations.match_id
    )
  );

create policy "messages_select_guardian" on public.messages
  for select to authenticated using (
    exists (
      select 1 from public.guardian_links gl
      join public.conversations c on c.id = messages.conversation_id
      join public.matches m on m.id = c.match_id
      where gl.guardian_user_id = auth.uid()
        and gl.status = 'active'
        and (m.user_a_id = gl.primary_user_id or m.user_b_id = gl.primary_user_id)
    )
  );
