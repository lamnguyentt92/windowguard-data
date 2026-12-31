-- =============================================================================
-- 0003_reports.sql — Các hàm tổng hợp cho trang báo cáo.
--
-- Gom nhóm ngay trong Postgres thay vì kéo toàn bộ giao dịch về rồi cộng ở
-- tầng ứng dụng: một tháng có thể có hàng chục nghìn dòng.
--
-- Mọi mốc ngày đều hiểu theo giờ Việt Nam (xem 0002_rpc.sql).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Thu/chi theo từng ngày trong khoảng [p_from, p_to].
-- Ngày không phát sinh giao dịch vẫn trả về dòng có giá trị 0, để biểu đồ
-- không bị đứt quãng.
-- -----------------------------------------------------------------------------
create or replace function report_daily_flow(p_from date, p_to date)
returns table (
  day         date,
  deposits    bigint,
  withdrawals bigint,
  purchases   bigint,
  adjustments bigint,
  net         bigint
)
language sql
stable
security definer
set search_path = public
as $$
  with agg as (
    select (t.created_at at time zone 'Asia/Ho_Chi_Minh')::date as d,
           sum(case when t.type = 'deposit'    then t.amount  else 0 end)::bigint as deposits,
           sum(case when t.type = 'withdrawal' then -t.amount else 0 end)::bigint as withdrawals,
           sum(case when t.type = 'purchase'   then -t.amount else 0 end)::bigint as purchases,
           sum(case when t.type = 'adjustment' then t.amount  else 0 end)::bigint as adjustments,
           sum(t.amount)::bigint as net
    from transactions t
    where t.created_at >= (p_from::timestamp at time zone 'Asia/Ho_Chi_Minh')
      and t.created_at <  ((p_to + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh')
    group by 1
  )
  select g.day::date,
         coalesce(a.deposits, 0),
         coalesce(a.withdrawals, 0),
         coalesce(a.purchases, 0),
         coalesce(a.adjustments, 0),
         coalesce(a.net, 0)
  from generate_series(p_from::timestamp, p_to::timestamp, interval '1 day') as g(day)
  left join agg a on a.d = g.day::date
  order by g.day;
$$;

-- -----------------------------------------------------------------------------
-- Thu/chi theo tháng, `p_months` tháng gần nhất tính cả tháng hiện tại.
-- -----------------------------------------------------------------------------
create or replace function report_monthly_flow(p_months int default 6)
returns table (
  month       text,
  deposits    bigint,
  withdrawals bigint,
  purchases   bigint,
  net         bigint
)
language sql
stable
security definer
set search_path = public
as $$
  with span as (
    select (date_trunc('month', vn_today()) - ((p_months - 1) || ' months')::interval)::date as first_month
  ),
  agg as (
    select to_char(date_trunc('month', t.created_at at time zone 'Asia/Ho_Chi_Minh'), 'YYYY-MM') as m,
           sum(case when t.type = 'deposit'    then t.amount  else 0 end)::bigint as deposits,
           sum(case when t.type = 'withdrawal' then -t.amount else 0 end)::bigint as withdrawals,
           sum(case when t.type = 'purchase'   then -t.amount else 0 end)::bigint as purchases,
           sum(t.amount)::bigint as net
    from transactions t, span s
    where t.created_at >= (s.first_month::timestamp at time zone 'Asia/Ho_Chi_Minh')
    group by 1
  ),
  months as (
    select to_char(g.m, 'YYYY-MM') as m
    from span s,
         generate_series(s.first_month::timestamp, date_trunc('month', vn_today()), interval '1 month') as g(m)
  )
  select mo.m,
         coalesce(a.deposits, 0),
         coalesce(a.withdrawals, 0),
         coalesce(a.purchases, 0),
         coalesce(a.net, 0)
  from months mo
  left join agg a on a.m = mo.m
  order by mo.m;
$$;

-- -----------------------------------------------------------------------------
-- Hàng bán chạy trong khoảng ngày.
-- -----------------------------------------------------------------------------
create or replace function report_top_products(p_from date, p_to date, p_limit int default 10)
returns table (
  product_name text,
  unit         text,
  quantity     bigint,
  revenue      bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select oi.product_name,
         oi.unit,
         sum(oi.quantity)::bigint,
         sum(oi.line_total)::bigint
  from order_items oi
  join orders o on o.id = oi.order_id
  where o.created_at >= (p_from::timestamp at time zone 'Asia/Ho_Chi_Minh')
    and o.created_at <  ((p_to + 1)::timestamp at time zone 'Asia/Ho_Chi_Minh')
  group by oi.product_name, oi.unit
  order by 4 desc
  limit p_limit;
$$;

-- -----------------------------------------------------------------------------
-- Phạm nhân chi tiêu nhiều nhất trong tháng.
-- -----------------------------------------------------------------------------
create or replace function report_top_spenders(p_month date, p_limit int default 10)
returns table (
  prisoner_id  uuid,
  code         text,
  full_name    text,
  cell_block   text,
  spent        bigint,
  limit_amount bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select p.id,
         p.code,
         p.full_name,
         p.cell_block,
         sum(-t.amount)::bigint,
         coalesce(p.monthly_limit, nullif(setting_text('default_monthly_limit'), '')::bigint)
  from prisoners p
  join transactions t
    on t.prisoner_id = p.id
   and t.type = 'purchase'
   and t.created_at >= (date_trunc('month', p_month)::timestamp at time zone 'Asia/Ho_Chi_Minh')
   and t.created_at <  ((date_trunc('month', p_month) + interval '1 month')::timestamp at time zone 'Asia/Ho_Chi_Minh')
  group by p.id, p.code, p.full_name, p.cell_block, p.monthly_limit
  order by 5 desc
  limit p_limit;
$$;

-- -----------------------------------------------------------------------------
-- Danh sách đã chạm hoặc vượt hạn mức tháng (mặc định từ 80% trở lên).
-- -----------------------------------------------------------------------------
create or replace function report_near_limit(p_ratio numeric default 0.8)
returns table (
  prisoner_id  uuid,
  code         text,
  full_name    text,
  cell_block   text,
  spent        bigint,
  limit_amount bigint
)
language sql
stable
security definer
set search_path = public
as $$
  with limits as (
    select p.id,
           p.code,
           p.full_name,
           p.cell_block,
           coalesce(p.monthly_limit, nullif(setting_text('default_monthly_limit'), '')::bigint) as limit_amount
    from prisoners p
    where p.status = 'active'
  ),
  spend as (
    select t.prisoner_id, sum(-t.amount)::bigint as spent
    from transactions t
    where t.type = 'purchase'
      and t.created_at >= vn_month_start()
    group by 1
  )
  select l.id, l.code, l.full_name, l.cell_block,
         coalesce(s.spent, 0),
         l.limit_amount
  from limits l
  left join spend s on s.prisoner_id = l.id
  where l.limit_amount is not null
    and l.limit_amount > 0
    and coalesce(s.spent, 0) >= l.limit_amount * p_ratio
  order by (coalesce(s.spent, 0)::numeric / l.limit_amount) desc;
$$;

-- -----------------------------------------------------------------------------
-- Quyền
-- -----------------------------------------------------------------------------
revoke all on function report_daily_flow(date, date) from public;
revoke all on function report_monthly_flow(int) from public;
revoke all on function report_top_products(date, date, int) from public;
revoke all on function report_top_spenders(date, int) from public;
revoke all on function report_near_limit(numeric) from public;

grant execute on function report_daily_flow(date, date) to service_role;
grant execute on function report_monthly_flow(int) to service_role;
grant execute on function report_top_products(date, date, int) to service_role;
grant execute on function report_top_spenders(date, int) to service_role;
grant execute on function report_near_limit(numeric) to service_role;
