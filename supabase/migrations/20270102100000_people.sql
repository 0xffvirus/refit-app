-- Coaches and recipes for everyone. Only the edge function dibs-people can
-- touch any of this.

-- Someone is a key their phone made up, kept here only as a hash, and a name.
create table public.people (
  id uuid primary key default gen_random_uuid(),
  key_hash text not null unique,
  name text not null,
  banned boolean not null default false,
  made_at timestamptz not null default now()
);

-- What someone did today, for the limits. An empty person is everyone.
create table public.people_uses (
  person text not null,
  what text not null,
  day date not null,
  used int not null,
  primary key (person, what, day)
);

-- A coach gives one of these to somebody. It works once.
create table public.coach_codes (
  code text primary key,
  coach uuid not null references public.people on delete cascade,
  ends_at timestamptz not null
);
create index on public.coach_codes (coach);

-- Somebody and their coach. `days` is only the last week, written over every
-- time, and holds nothing that is not in `sees`.
create table public.coach_links (
  id uuid primary key default gen_random_uuid(),
  person uuid not null unique references public.people on delete cascade,
  coach uuid not null references public.people on delete cascade,
  sees text[] not null,
  days jsonb not null default '[]',
  days_at timestamptz,
  looked_at timestamptz,
  made_at timestamptz not null default now(),
  check (person <> coach)
);
create index on public.coach_links (coach);

create table public.coach_notes (
  id uuid primary key default gen_random_uuid(),
  link uuid not null references public.coach_links on delete cascade,
  from_coach boolean not null,
  kind text not null check (kind in ('note', 'goal', 'program')),
  body jsonb not null,
  state text check (state in ('yes', 'no')),
  seen boolean not null default false,
  made_at timestamptz not null default now()
);
create index on public.coach_notes (link, made_at desc);

-- A recipe is `waiting` until someone has looked at it, then `up` or `down`.
create table public.public_recipes (
  id uuid primary key default gen_random_uuid(),
  author uuid not null references public.people on delete cascade,
  source text not null, -- its ID on the author's phone
  name text not null,
  recipe jsonb not null,
  photo text, -- its path in the bucket `recipes`
  status text not null default 'waiting'
    check (status in ('waiting', 'up', 'down')),
  made_at timestamptz not null default now(),
  unique (author, source)
);
create index on public.public_recipes (status, made_at desc);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter uuid not null references public.people on delete cascade,
  about uuid not null references public.people on delete cascade,
  recipe uuid references public.public_recipes on delete cascade,
  why text not null,
  said jsonb, -- the coach's last words, because the link ends with a report
  made_at timestamptz not null default now()
);
create unique index on public.reports (reporter, recipe);
create index on public.reports (about);
create index on public.reports (recipe);

create table public.blocks (
  person uuid not null references public.people on delete cascade,
  blocked uuid not null references public.people on delete cascade,
  primary key (person, blocked)
);
create index on public.blocks (blocked);

alter table public.people enable row level security;
alter table public.people_uses enable row level security;
alter table public.coach_codes enable row level security;
alter table public.coach_links enable row level security;
alter table public.coach_notes enable row level security;
alter table public.public_recipes enable row level security;
alter table public.reports enable row level security;
alter table public.blocks enable row level security;
revoke all on public.people, public.people_uses, public.coach_codes,
  public.coach_links, public.coach_notes, public.public_recipes,
  public.reports, public.blocks from anon, authenticated;
grant select, insert, update, delete on public.people, public.people_uses,
  public.coach_codes, public.coach_links, public.coach_notes,
  public.public_recipes, public.reports, public.blocks to service_role;

-- Counts one use before it happens, so that requests at the same time can't
-- slip past a limit.
create function public.take_people_use(p_person text, p_what text, p_limit int)
returns boolean
language plpgsql
set search_path = ''
as $$
declare
  today date := (now() at time zone 'utc')::date;
begin
  delete from public.people_uses where day < today;
  insert into public.people_uses as u values (p_person, p_what, today, 1)
  on conflict (person, what, day) do update set used = u.used + 1
    where u.used < p_limit;
  return found;
end;
$$;

-- Uses a code up. Null when it is no good; the code then stays as it is.
create function public.connect_coach(p_person uuid, p_code text, p_sees text[])
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  the_coach uuid;
  made uuid;
begin
  select c.coach into the_coach
  from public.coach_codes c join public.people p on p.id = c.coach
  where c.code = p_code and c.ends_at > now() and not p.banned
    and c.coach <> p_person
    and not exists (
      select 1 from public.blocks b
      where (b.person = p_person and b.blocked = c.coach)
         or (b.person = c.coach and b.blocked = p_person))
  for update of c;
  if the_coach is null then return null; end if;
  if (select count(*) from public.coach_links where coach = the_coach) >= 30
  then return null; end if;
  insert into public.coach_links (person, coach, sees)
    values (p_person, the_coach, p_sees)
    on conflict (person) do nothing returning id into made;
  if made is not null then
    delete from public.coach_codes where code = p_code;
  end if;
  return made;
end;
$$;

-- Recipes that are up, the newest first, without the ones of people this
-- person blocked. p_search matches the name.
create function public.browse_recipes(
  p_person uuid, p_language text, p_search text, p_before timestamptz
)
returns table (
  id uuid, author uuid, by_name text, recipe jsonb, photo text,
  made_at timestamptz
)
language sql
stable
set search_path = ''
as $$
  select r.id, r.author, p.name, r.recipe, r.photo, r.made_at
  from public.public_recipes r join public.people p on p.id = r.author
  where r.status = 'up' and not p.banned
    and (r.recipe ->> 'language') = p_language
    and (p_before is null or r.made_at < p_before)
    and (p_search = '' or position(lower(p_search) in lower(r.name)) > 0)
    and not exists (
      select 1 from public.blocks b
      where b.person = p_person and b.blocked = r.author)
  order by r.made_at desc
  limit 20;
$$;

-- A recipe three people reported waits to be looked at again.
create function public.report_recipe(
  p_reporter uuid, p_recipe uuid, p_why text
)
returns void
language plpgsql
set search_path = ''
as $$
begin
  insert into public.reports (reporter, about, recipe, why)
    select p_reporter, r.author, r.id, p_why
    from public.public_recipes r
    where r.id = p_recipe and r.status = 'up' and r.author <> p_reporter
    on conflict (reporter, recipe) do nothing;
  update public.public_recipes set status = 'waiting'
  where id = p_recipe and status = 'up'
    and (select count(*) from public.reports
         where recipe = p_recipe
           and public.reports.made_at > public.public_recipes.made_at) >= 3;
end;
$$;

revoke all on function public.take_people_use(text, text, int) from public, anon, authenticated;
revoke all on function public.connect_coach(uuid, text, text[]) from public, anon, authenticated;
revoke all on function public.browse_recipes(uuid, text, text, timestamptz) from public, anon, authenticated;
revoke all on function public.report_recipe(uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.take_people_use(text, text, int) to service_role;
grant execute on function public.connect_coach(uuid, text, text[]) to service_role;
grant execute on function public.browse_recipes(uuid, text, text, timestamptz) to service_role;
grant execute on function public.report_recipe(uuid, uuid, text) to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('recipes', 'recipes', false, 2000000, array['image/png'])
on conflict (id) do nothing;
