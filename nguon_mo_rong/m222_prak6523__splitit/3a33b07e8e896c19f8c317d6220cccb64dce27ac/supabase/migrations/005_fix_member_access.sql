-- Phase 7: Fix group membership access
-- Run in Supabase SQL Editor after 004_phase6_intelligence.sql
--
-- Problem: RLS only allowed owner_user_id to read groups and expenses.
-- Members added to the `members` JSONB array had no access.

-- ─── Add GIN index on members array for containment queries ─────────────────
create index if not exists idx_groups_members on public.groups using gin (members);

-- ─── Drop old owner-only policies ──────────────────────────────────────────

drop policy if exists "Users can read own groups" on public.groups;
drop policy if exists "Users can insert own groups" on public.groups;
drop policy if exists "Users can update own groups" on public.groups;
drop policy if exists "Group members can read expenses" on public.expenses;
drop policy if exists "Group owners can insert expenses" on public.expenses;

-- ─── New policies: owner OR member can access ────────────────────────────────

-- Groups: owner can read, or user's email is in members array
create policy "Owners and members can read groups"
  on public.groups for select
  using (
    auth.uid()::text = owner_user_id
    OR members @> to_jsonb(auth.jwt() ->> 'email')
  );

-- Groups: only owner can insert (creating)
create policy "Users can insert own groups"
  on public.groups for insert
  with check (auth.uid()::text = owner_user_id);

-- Groups: owner can update, or member can update (for invite join adding members)
create policy "Owners and members can update groups"
  on public.groups for update
  using (
    auth.uid()::text = owner_user_id
    OR members @> to_jsonb(auth.jwt() ->> 'email')
  );

-- Expenses: owner or member can read
create policy "Group members can read expenses"
  on public.expenses for select
  using (
    exists (
      select 1 from public.groups g
      where g.group_id = expenses.group_id
      and (
        g.owner_user_id = auth.uid()::text
        OR g.members @> to_jsonb(auth.jwt() ->> 'email')
      )
    )
  );

-- Expenses: owner or member can insert
create policy "Group members can insert expenses"
  on public.expenses for insert
  with check (
    exists (
      select 1 from public.groups g
      where g.group_id = expenses.group_id
      and (
        g.owner_user_id = auth.uid()::text
        OR g.members @> to_jsonb(auth.jwt() ->> 'email')
      )
    )
  );
