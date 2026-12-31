-- How often each anonymous RevenueCat ID used the AI this month, and how many
-- free uses were given out each day. Only the edge function can read these.
create table public.ai_usage (
  user_id text not null,
  month date not null,
  used int not null,
  primary key (user_id, month)
);
create table public.ai_free_days (
  day date primary key,
  used int not null
);
alter table public.ai_usage enable row level security;
alter table public.ai_free_days enable row level security;
revoke all on public.ai_usage, public.ai_free_days from anon, authenticated;

-- Counts one use before it happens, so that parallel requests can't slip past
-- the limit. p_free_daily is null for subscribers.
create function public.take_ai_use(p_user text, p_limit int, p_free_daily int)
returns text
language plpgsql
set search_path = ''
as $$
declare
  this_month date := date_trunc('month', now() at time zone 'utc');
  today date := (now() at time zone 'utc')::date;
begin
  if p_limit < 1 then return 'limit'; end if;
  delete from public.ai_usage where month < this_month;
  delete from public.ai_free_days where day < today;

  insert into public.ai_usage as u values (p_user, this_month, 1)
  on conflict (user_id, month) do update set used = u.used + 1
    where u.used < p_limit;
  if not found then return 'limit'; end if;

  if p_free_daily is not null then
    insert into public.ai_free_days as d values (today, 1)
    on conflict (day) do update set used = d.used + 1
      where d.used < p_free_daily;
    if not found then
      perform public.give_back_ai_use(p_user);
      return 'busy';
    end if;
  end if;
  return 'ok';
end;
$$;

-- A use that failed on our side doesn't count.
create function public.give_back_ai_use(p_user text)
returns void
language sql
set search_path = ''
as $$
  update public.ai_usage set used = greatest(used - 1, 0)
  where user_id = p_user
    and month = date_trunc('month', now() at time zone 'utc')::date;
$$;

revoke all on function public.take_ai_use(text, int, int) from public, anon, authenticated;
revoke all on function public.give_back_ai_use(text) from public, anon, authenticated;
grant execute on function public.take_ai_use(text, int, int) to service_role;
grant execute on function public.give_back_ai_use(text) to service_role;
grant select, insert, update, delete on public.ai_usage, public.ai_free_days to service_role;
