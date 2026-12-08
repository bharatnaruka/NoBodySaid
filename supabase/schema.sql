-- Nobody Said: database setup. Paste this whole file into Supabase > SQL Editor and click Run.

-- 1) One row per player per day: their answers and final score.
create table if not exists public.plays (
  day        date        not null,
  user_id    uuid        not null default auth.uid(),
  answers    jsonb       not null default '{}'::jsonb,
  score      int         check (score between 0 and 2400),
  updated_at timestamptz not null default now(),
  primary key (day, user_id),
  check (pg_column_size(answers) < 4000)
);
alter table public.plays enable row level security;

drop policy if exists "read own play"   on public.plays;
drop policy if exists "insert own play" on public.plays;
drop policy if exists "update own play" on public.plays;
create policy "read own play"   on public.plays for select to authenticated using (user_id = auth.uid());
create policy "insert own play" on public.plays for insert to authenticated
  with check (user_id = auth.uid() and day between current_date - 1 and current_date + 1);
create policy "update own play" on public.plays for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 2) Everyone's answers and scores for recent days, without user ids.
--    "mine" lets the game leave the viewer's own row out of the counts.
create or replace view public.day_plays as
  select day, answers, score, (user_id = auth.uid()) as mine
  from public.plays
  where day >= current_date - 2;
grant select on public.day_plays to anon, authenticated;

-- 3) Paid unlimited unlocks. Only the Stripe webhook (service role) writes here.
create table if not exists public.members (
  id             bigint generated always as identity primary key,
  stripe_session text unique not null,
  user_id        uuid,
  email          text,
  paid_at        timestamptz not null default now()
);
alter table public.members enable row level security;

drop policy if exists "see own membership" on public.members;
create policy "see own membership" on public.members for select to authenticated
  using (
    user_id = auth.uid()
    or ((auth.jwt() ->> 'email') is not null and lower(email) = lower(auth.jwt() ->> 'email'))
  );
