create table if not exists public.app_opens (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  kind text not null default 'open' check (kind in ('open','signin','signup')),
  platform text not null default 'web' check (platform in ('ios','android','web-mobile','web-desktop','web')),
  device uuid,               -- random id made on the device, not linked to any account
  signed_in boolean not null default false
);
create index if not exists app_opens_at_idx on public.app_opens (at desc);
alter table public.app_opens enable row level security;
-- anyone using the app may add an anonymous event; nobody can read rows directly
drop policy if exists "log anonymous app events" on public.app_opens;
create policy "log anonymous app events" on public.app_opens for insert to anon, authenticated with check (true);

-- the dashboard reads aggregated numbers only, and only the owner account may call it
create or replace function public.app_usage_stats(days int default 14)
returns json language plpgsql security definer set search_path = '' stable as $$
declare r json;
begin
  if auth.uid() is distinct from '4b66fbcc-9247-4861-92a1-aeb502e3f59c'::uuid then
    raise exception 'not allowed';
  end if;
  select json_build_object(
    'now', now(),
    'today_opens', (select count(*) from public.app_opens where kind='open' and at >= date_trunc('day', now() at time zone 'Europe/Berlin') at time zone 'Europe/Berlin'),
    'today_devices', (select count(distinct device) from public.app_opens where kind='open' and at >= date_trunc('day', now() at time zone 'Europe/Berlin') at time zone 'Europe/Berlin'),
    'last_hour', (select count(*) from public.app_opens where kind='open' and at > now() - interval '1 hour'),
    'total_opens', (select count(*) from public.app_opens where kind='open'),
    'total_devices', (select count(distinct device) from public.app_opens),
    'accounts', (select count(*) from auth.users),
    'new_accounts_7d', (select count(*) from auth.users where created_at > now() - interval '7 days'),
    'daily', (select coalesce(json_agg(d order by d.day),'[]'::json) from (
        select gs::date as day,
          (select count(*) from public.app_opens o where o.kind='open' and (o.at at time zone 'Europe/Berlin')::date = gs::date) as opens,
          (select count(distinct device) from public.app_opens o where o.kind='open' and (o.at at time zone 'Europe/Berlin')::date = gs::date) as devices
        from generate_series((now() at time zone 'Europe/Berlin')::date - (days-1), (now() at time zone 'Europe/Berlin')::date, interval '1 day') gs) d),
    'platforms', (select coalesce(json_object_agg(platform, n),'{}'::json) from (select platform, count(*) n from public.app_opens where kind='open' and at > now() - make_interval(days => days) group by platform) p),
    'recent', (select coalesce(json_agg(x),'[]'::json) from (select at, kind, platform, signed_in from public.app_opens order by at desc limit 25) x)
  ) into r;
  return r;
end; $$;
revoke all on function public.app_usage_stats(int) from public, anon;
grant execute on function public.app_usage_stats(int) to authenticated;;
