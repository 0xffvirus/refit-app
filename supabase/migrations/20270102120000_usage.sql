-- How often the parts of the app are used, by people who said yes to it.
-- `person` is the hash of a random key that is used for nothing else, so it
-- can't be matched to a coach, a purchase or a name.
create table public.usage_days (
  person text not null check (length(person) = 64),
  day date not null,
  counts jsonb not null,
  version text not null,
  language text not null check (language in ('ar', 'en')),
  primary key (person, day)
);
create index on public.usage_days (day);

alter table public.usage_days enable row level security;
revoke all on public.usage_days from anon, authenticated;
grant select, insert, update, delete on public.usage_days to service_role;

-- The phone sends the whole day each time, so sending twice changes nothing.
create function public.count_usage(
  p_person text, p_day date, p_counts jsonb, p_version text, p_language text
)
returns void
language sql
set search_path = ''
as $$
  -- As long as the privacy policy says.
  delete from public.usage_days where day < current_date - interval '12 months';
  insert into public.usage_days values
    (p_person, p_day, p_counts, p_version, p_language)
  on conflict (person, day) do update set
    counts = excluded.counts,
    version = excluded.version,
    language = excluded.language;
$$;
revoke all on function public.count_usage from public, anon, authenticated;
grant execute on function public.count_usage to service_role;

-- To look at in the dashboard: how many people used what on a day.
create view public.usage_by_day with (security_invoker = true) as
select u.day, c.key as part, count(*) as people, sum(c.value::int) as times
from public.usage_days u, jsonb_each_text(u.counts) c
group by u.day, c.key
order by u.day desc, people desc;
revoke all on public.usage_by_day from anon, authenticated;
grant select on public.usage_by_day to service_role;
