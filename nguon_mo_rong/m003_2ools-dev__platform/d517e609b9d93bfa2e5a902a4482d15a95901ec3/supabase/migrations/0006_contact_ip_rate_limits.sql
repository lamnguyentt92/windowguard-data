-- 0006_contact_ip_rate_limits.sql

alter table suggestions add column ip_address text;
alter table feedback add column ip_address text;

create index on suggestions (ip_address, created_at);
create index on feedback (ip_address, created_at);
