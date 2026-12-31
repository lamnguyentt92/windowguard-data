-- 0008_newsletter.sql
-- Footer email capture. Public may subscribe (insert their own row); nobody
-- can read the list back through the API — export happens via the dashboard
-- or a service-role script, never a client-exposed select.

create table newsletter_subscribers (
  id uuid primary key default gen_random_uuid(),
  email text unique not null,
  created_at timestamptz default now()
);

alter table newsletter_subscribers enable row level security;

create policy "newsletter_public_subscribe"
  on newsletter_subscribers
  for insert
  with check (true);
