-- Plus has no monthly limit any more, only a daily one against misuse. Free
-- uses are still counted by the month.
create table public.ai_plus_days (
  user_id text not null,
  day date not null,
  used int not null,
  primary key (user_id, day)
);
alter table public.ai_plus_days enable row level security;
revoke all on public.ai_plus_days from anon, authenticated;
grant select, insert, update, delete on public.ai_plus_days to service_role;

drop function public.take_ai_use(text, int, int);
drop function public.give_back_ai_use(text);

-- Counts one use before it happens, so that parallel requests can't slip past
-- a limit. p_free_daily is the ceiling of all free uses together.
create function public.take_ai_use(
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
  if p_limit < 1 then return 'limit'; end if;
  delete from public.ai_usage where month < this_month;
  delete from public.ai_free_days where day < today;
  delete from public.ai_plus_days where day < today;

  if p_plus then
    insert into public.ai_plus_days as u values (p_user, today, 1)
    on conflict (user_id, day) do update set used = u.used + 1
      where u.used < p_limit;
    return case when found then 'ok' else 'limit' end;
  end if;

  insert into public.ai_usage as u values (p_user, this_month, 1)
  on conflict (user_id, month) do update set used = u.used + 1
    where u.used < p_limit;
  if not found then return 'limit'; end if;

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

-- A use that failed on our side doesn't count.
create function public.give_back_ai_use(p_user text, p_plus boolean)
returns void
language sql
set search_path = ''
as $$
  update public.ai_plus_days set used = greatest(used - 1, 0)
  where p_plus and user_id = p_user
    and day = (now() at time zone 'utc')::date;
  update public.ai_usage set used = greatest(used - 1, 0)
  where not p_plus and user_id = p_user
    and month = date_trunc('month', now() at time zone 'utc')::date;
$$;

revoke all on function public.take_ai_use(text, boolean, int, int) from public, anon, authenticated;
revoke all on function public.give_back_ai_use(text, boolean) from public, anon, authenticated;
grant execute on function public.take_ai_use(text, boolean, int, int) to service_role;
grant execute on function public.give_back_ai_use(text, boolean) to service_role;
