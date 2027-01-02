-- Programs somebody gave a code to. `owner` is the hash of a random key that
-- is used for nothing else, so nobody can tell who shared one.
create table public.shared_programs (
  code text primary key,
  owner text not null check (length(owner) = 64),
  -- The program on that phone: given again it keeps its code.
  source text not null,
  program jsonb not null,
  ends_at timestamptz not null,
  -- Why it was reported. Nobody gets it after that.
  reported text,
  unique (owner, source)
);
create index on public.shared_programs (ends_at);

alter table public.shared_programs enable row level security;
revoke all on public.shared_programs from anon, authenticated;
grant select, insert, update, delete on public.shared_programs to service_role;

-- The code it has now. Null when it was reported.
create function public.give_program(
  p_owner text, p_source text, p_code text, p_program jsonb
)
returns text
language plpgsql
set search_path = ''
as $$
declare
  kept text;
begin
  -- As long as the privacy policy says.
  delete from public.shared_programs where ends_at < now();
  insert into public.shared_programs as s
    (code, owner, source, program, ends_at)
  values (p_code, p_owner, p_source, p_program, now() + interval '90 days')
  on conflict (owner, source) do update set
    program = excluded.program,
    ends_at = excluded.ends_at
    where s.reported is null
  returning s.code into kept;
  return kept;
end;
$$;
revoke all on function public.give_program from public, anon, authenticated;
grant execute on function public.give_program to service_role;
