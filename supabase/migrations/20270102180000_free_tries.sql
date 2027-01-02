-- The free uses of the AI are there to try it: they are given once, no longer
-- every month. They are still kept by the month, and for a year.

-- The admin panel brings this table. Without the panel it is empty, and the
-- limits of refit-ai count.
create table if not exists public.ai_limits (
  name text primary key
    check (name in ('plus_daily', 'free_monthly', 'free_daily_total')),
  value int not null check (value between 0 and 100000)
);
alter table public.ai_limits enable row level security;
revoke all on public.ai_limits from anon, authenticated;
grant select, insert, update, delete on public.ai_limits to service_role;

-- `free_monthly` keeps its name, and is now all there is.
create or replace function public.take_ai_use(
  p_user text,
  p_plus boolean,
  p_limit int,
  p_free_daily int
)
returns text
language plpgsql
set search_path = ''
as $$
declare
  today date := (now() at time zone 'utc')::date;
  this_month date := date_trunc('month', today)::date;
begin
  p_limit := coalesce((
    select value from public.ai_limits
    where name = case when p_plus then 'plus_daily' else 'free_monthly' end
  ), p_limit);
  p_free_daily := coalesce((
    select value from public.ai_limits where name = 'free_daily_total'
  ), p_free_daily);

  if p_limit < 1 then return 'limit'; end if;
  if not p_plus and p_free_daily < 1 then return 'busy'; end if;
  delete from public.ai_usage where month < this_month - interval '1 year';
  delete from public.ai_free_days where day < today;
  delete from public.ai_plus_days where day < today;

  if p_plus then
    insert into public.ai_plus_days as u values (p_user, today, 1)
    on conflict (user_id, day) do update set used = u.used + 1
      where u.used < p_limit;
    return case when found then 'ok' else 'limit' end;
  end if;

  -- One at a time for each person, or two at once could both have the last.
  perform pg_advisory_xact_lock(hashtextextended(p_user, 0));
  if (select coalesce(sum(used), 0) from public.ai_usage
      where user_id = p_user) >= p_limit then
    return 'limit';
  end if;
  insert into public.ai_usage as u values (p_user, this_month, 1)
  on conflict (user_id, month) do update set used = u.used + 1;

  insert into public.ai_free_days as d values (today, 1)
  on conflict (day) do update set used = d.used + 1
    where d.used < p_free_daily;
  if not found then
    perform public.give_back_ai_use(p_user, false);
    return 'busy';
  end if;
  return 'ok';
end;
$$;
