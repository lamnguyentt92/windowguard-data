-- 0005_needs_maintainer.sql

alter table tools add column is_seeking_maintainer boolean default false;
