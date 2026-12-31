-- Finalize name polls atomically and prevent direct votes on closed/owned polls.

create or replace function public.apply_name_poll_winner(p_poll_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  poll_row public.name_polls%rowtype;
  winning_name text;
  linked_stray_id uuid;
  total_votes integer;
  votes_a integer;
  votes_b integer;
  locked_at timestamptz := now();
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  select *
  into poll_row
  from public.name_polls
  where id = p_poll_id
  for update;

  if not found then
    raise exception 'Poll not found';
  end if;

  if poll_row.closed_at is not null then
    select nickname into winning_name
    from public.captures
    where id = poll_row.capture_id;
    return winning_name;
  end if;

  select
    count(*)::integer,
    count(*) filter (where choice = 'a')::integer,
    count(*) filter (where choice = 'b')::integer
  into total_votes, votes_a, votes_b
  from public.name_poll_votes
  where poll_id = p_poll_id;

  if auth.uid() <> poll_row.user_id and total_votes < 5 then
    raise exception 'Only the poll owner can close this poll before five votes';
  end if;

  winning_name := case
    when votes_a >= votes_b then poll_row.option_a
    else poll_row.option_b
  end;

  update public.captures
  set nickname = winning_name,
      name_locked_at = locked_at
  where id = poll_row.capture_id
    and user_id = poll_row.user_id
  returning stray_cat_id into linked_stray_id;

  if not found then
    raise exception 'Poll capture not found';
  end if;

  if linked_stray_id is not null then
    update public.stray_cats
    set canonical_name = winning_name,
        name_locked_at = locked_at
    where id = linked_stray_id;
  end if;

  update public.name_polls
  set closed_at = locked_at
  where id = p_poll_id;

  return winning_name;
end;
$$;

revoke all on function public.apply_name_poll_winner(uuid) from public;
grant execute on function public.apply_name_poll_winner(uuid) to authenticated;

drop policy if exists "Users insert own votes" on public.name_poll_votes;
create policy "Users vote once on open polls"
  on public.name_poll_votes for insert
  to authenticated
  with check (
    auth.uid() = user_id
    and exists (
      select 1
      from public.name_polls poll
      where poll.id = name_poll_votes.poll_id
        and poll.closed_at is null
        and poll.user_id <> auth.uid()
    )
  );
