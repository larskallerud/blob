-- HINDERBLOB daily leaderboard. Run this once in Supabase: SQL Editor -> New query -> Run.
-- Each player has one row per day; the server always keeps their best (lowest) time.
-- There are no usernames: a player is just an anonymous random id made by the game.

create table if not exists public.daily_runs (
  day        date        not null,
  player_id  text        not null check (char_length(player_id) between 8 and 64),
  time_ms    integer     not null check (time_ms between 3000 and 60000),  -- over 1 minute = out
  created_at timestamptz not null default now(),
  primary key (day, player_id)
);
create index if not exists daily_runs_day_time on public.daily_runs (day, time_ms);

-- Keep the best time when a player sends a slower one.
create or replace function public.daily_runs_keep_best() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.time_ms > old.time_ms then
    new.time_ms := old.time_ms;
    new.created_at := old.created_at;
  end if;
  return new;
end $$;
drop trigger if exists daily_runs_keep_best on public.daily_runs;
create trigger daily_runs_keep_best before update on public.daily_runs
  for each row execute function public.daily_runs_keep_best();

-- Anyone may read; times may only be sent for yesterday/today/tomorrow (time zones).
alter table public.daily_runs enable row level security;
drop policy if exists "read all" on public.daily_runs;
create policy "read all" on public.daily_runs for select using (true);
drop policy if exists "add own" on public.daily_runs;
create policy "add own" on public.daily_runs for insert
  with check (day between current_date - 1 and current_date + 1);
drop policy if exists "improve own" on public.daily_runs;
create policy "improve own" on public.daily_runs for update
  using (day between current_date - 1 and current_date + 1)
  with check (day between current_date - 1 and current_date + 1);
grant select, insert, update on public.daily_runs to anon;

-- Older versions stored a name; remove it.
alter table public.daily_runs drop column if exists name;
