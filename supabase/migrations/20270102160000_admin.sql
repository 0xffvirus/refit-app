-- What the admin panel keeps. Only the edge function dibs-admin touches it.

-- Anyone with one of these gets Plus for `days`, on a page outside the app.
create table public.promo_codes (
  code text primary key,
  note text not null,
  days int not null check (days between 1 and 36500),
  max_uses int not null check (max_uses between 1 and 10000),
  paused boolean not null default false,
  made_at timestamptz not null default now()
);

-- Who got Plus for free, and until when. RevenueCat is what the app and the AI
-- ask; this is only the list of it.
create table public.plus_gifts (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  code text references public.promo_codes, -- null when given by hand
  note text not null default '',
  ends_at timestamptz not null,
  made_at timestamptz not null default now(),
  unique (code, user_id)
);
create index on public.plus_gifts (made_at desc);

-- Limits that were changed in the panel. Without a row the one of refit-ai
-- counts.
create table public.ai_limits (
  name text primary key
    check (name in ('plus_daily', 'free_monthly', 'free_daily_total')),
  value int not null check (value between 0 and 100000)
);

alter table public.promo_codes enable row level security;
alter table public.plus_gifts enable row level security;
alter table public.ai_limits enable row level security;
revoke all on public.promo_codes, public.plus_gifts, public.ai_limits
  from anon, authenticated;
grant select, insert, update, delete
  on public.promo_codes, public.plus_gifts, public.ai_limits to service_role;

-- Uses a code up. The row of the code is locked, so two people at once can't
-- both have the last use.
create function public.take_promo(p_code text, p_user text)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  promo public.promo_codes;
  gift uuid;
begin
  select * into promo from public.promo_codes where code = p_code for update;
  if promo.code is null or promo.paused then
    return '{"error": "gone"}';
  end if;
  if exists (select 1 from public.plus_gifts
             where code = p_code and user_id = p_user) then
    return '{"error": "used"}';
  end if;
  if (select count(*) from public.plus_gifts where code = p_code)
     >= promo.max_uses then
    return '{"error": "full"}';
  end if;
  insert into public.plus_gifts (user_id, code, ends_at)
    values (p_user, p_code, now() + make_interval(days => promo.days))
    returning id into gift;
  return jsonb_build_object('gift', gift, 'days', promo.days);
end;
$$;

-- As before, with the limits of the panel.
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

-- The first page of the panel. Who uses what comes only from people who said
-- yes to being counted.
create function public.admin_numbers()
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'free_today', (select coalesce(sum(used), 0) from public.ai_free_days
      where day = (now() at time zone 'utc')::date),
    'plus_today', (select coalesce(sum(used), 0) from public.ai_plus_days
      where day = (now() at time zone 'utc')::date),
    'free_month', (select coalesce(sum(used), 0) from public.ai_usage
      where month = date_trunc('month', now() at time zone 'utc')::date),
    'gifts', (select count(distinct user_id) from public.plus_gifts
      where ends_at > now()),
    'coached', (select count(*) from public.coach_links),
    'counted', (select count(distinct person) from public.usage_days
      where day > current_date - 7),
    'parts', (select coalesce(jsonb_agg(p order by p.people desc, p.times desc), '[]')
      from (
        select c.key as part, count(distinct u.person) as people,
          sum(c.value::int) as times
        from public.usage_days u, jsonb_each_text(u.counts) c
        where u.day > current_date - 7
        group by c.key
      ) p)
  );
$$;

revoke all on function public.take_promo(text, text) from public, anon, authenticated;
revoke all on function public.admin_numbers() from public, anon, authenticated;
grant execute on function public.take_promo(text, text) to service_role;
grant execute on function public.admin_numbers() to service_role;
