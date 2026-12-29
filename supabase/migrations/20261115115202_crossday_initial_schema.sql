-- Crossday: activities, daily entries and per-user settings. Every row belongs to one signed-in user.

create table public.activities (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  type text not null default 'done' check (type in ('done','number','duration','time')),
  unit text not null default '',
  mark text not null default '',
  archived boolean not null default false,
  position integer not null default 0,
  created_at timestamptz not null default now()
);
create index activities_user_idx on public.activities (user_id, position);

create table public.entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  activity_id uuid not null references public.activities(id) on delete cascade,
  day date not null,
  value numeric,            -- amount for 'number', minutes for 'duration'
  time_of_day time,         -- for 'time' activities
  note text not null default '' check (char_length(note) <= 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (activity_id, day)
);
create index entries_user_day_idx on public.entries (user_id, day);

create table public.settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  signature_color text not null default '#ffe072',
  theme text not null default 'light' check (theme in ('light','dark')),
  updated_at timestamptz not null default now()
);

alter table public.activities enable row level security;
alter table public.entries enable row level security;
alter table public.settings enable row level security;

create policy "own activities: read"   on public.activities for select to authenticated using ((select auth.uid()) = user_id);
create policy "own activities: insert" on public.activities for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "own activities: update" on public.activities for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own activities: delete" on public.activities for delete to authenticated using ((select auth.uid()) = user_id);

create policy "own entries: read"   on public.entries for select to authenticated using ((select auth.uid()) = user_id);
create policy "own entries: insert" on public.entries for insert to authenticated with check (
  (select auth.uid()) = user_id
  and exists (select 1 from public.activities a where a.id = activity_id and a.user_id = (select auth.uid()))
);
create policy "own entries: update" on public.entries for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own entries: delete" on public.entries for delete to authenticated using ((select auth.uid()) = user_id);

create policy "own settings: read"   on public.settings for select to authenticated using ((select auth.uid()) = user_id);
create policy "own settings: insert" on public.settings for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "own settings: update" on public.settings for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);;
