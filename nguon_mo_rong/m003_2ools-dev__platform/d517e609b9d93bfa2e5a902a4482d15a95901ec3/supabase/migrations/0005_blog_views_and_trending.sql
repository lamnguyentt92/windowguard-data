-- 0005_blog_views_and_trending.sql

alter table blog_posts add column views int default 0;

create or replace function compute_trending_posts()
returns void
language plpgsql
security definer
as $$
begin
  truncate table trending_posts;
  
  insert into trending_posts (blog_post_id, rank, score, computed_at)
  select 
    p.id,
    row_number() over (order by (
      (p.views + (count(r.id) * 3)) / 
      power(extract(epoch from (now() - p.published_at))/3600.0 + 2.0, 1.5)
    ) desc),
    (p.views + (count(r.id) * 3)) / power(extract(epoch from (now() - p.published_at))/3600.0 + 2.0, 1.5),
    now()
  from blog_posts p
  left join reblogs r on p.id = r.blog_post_id
  where p.status = 'published'
  and p.published_at > now() - interval '7 days'
  group by p.id, p.views, p.published_at
  order by 3 desc
  limit 10;
end;
$$;
