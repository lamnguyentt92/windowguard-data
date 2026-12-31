create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null unique references public.matches(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.conversations enable row level security;

create policy "conversations_select_participant" on public.conversations
  for select to authenticated using (
    exists (
      select 1 from public.matches m
      where m.id = conversations.match_id
        and (m.user_a_id = auth.uid() or m.user_b_id = auth.uid())
    )
  );

create policy "conversations_insert_participant" on public.conversations
  for insert to authenticated with check (
    exists (
      select 1 from public.matches m
      where m.id = conversations.match_id
        and (m.user_a_id = auth.uid() or m.user_b_id = auth.uid())
    )
  );

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

alter table public.messages enable row level security;

create policy "messages_select_participant" on public.messages
  for select to authenticated using (
    exists (
      select 1 from public.verification_status v
      where v.user_id = auth.uid() and v.id_status = 'passed'
    )
    and exists (
      select 1 from public.conversations c
      join public.matches m on m.id = c.match_id
      where c.id = messages.conversation_id
        and (m.user_a_id = auth.uid() or m.user_b_id = auth.uid())
    )
  );

-- This policy is the actual enforcement of "govt ID verification required before chat" (spec §4).
create policy "messages_insert_verified_participant" on public.messages
  for insert to authenticated with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.verification_status v
      where v.user_id = auth.uid() and v.id_status = 'passed'
    )
    and exists (
      select 1 from public.conversations c
      join public.matches m on m.id = c.match_id
      where c.id = messages.conversation_id
        and (m.user_a_id = auth.uid() or m.user_b_id = auth.uid())
    )
  );
