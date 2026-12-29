create or replace function public.app_dashboard(days int default 30)
returns json language plpgsql security definer set search_path = '' stable as $$
declare
  r json; tz text := 'Europe/Berlin';
  d int := greatest(1, least(coalesce(days,30), 365));
  today date := (now() at time zone 'Europe/Berlin')::date;
  since date := (now() at time zone 'Europe/Berlin')::date - (greatest(1, least(coalesce(days,30), 365)) - 1);
begin
  if auth.uid() is distinct from '4b66fbcc-9247-4861-92a1-aeb502e3f59c'::uuid then
    raise exception 'not allowed';
  end if;
  select json_build_object(
    'now', now(), 'days', d, 'since', since,
    'kpi', json_build_object(
      'accounts',            (select count(*) from auth.users),
      'accounts_new',        (select count(*) from auth.users where (created_at at time zone tz)::date >= since),
      'confirmed',           (select count(*) from auth.users where email_confirmed_at is not null),
      'opens',               (select count(*) from public.app_opens where kind='open' and (at at time zone tz)::date >= since),
      'opens_today',         (select count(*) from public.app_opens where kind='open' and (at at time zone tz)::date = today),
      'opens_last_hour',     (select count(*) from public.app_opens where kind='open' and at > now() - interval '1 hour'),
      'devices',             (select count(distinct device) from public.app_opens where (at at time zone tz)::date >= since),
      'devices_today',       (select count(distinct device) from public.app_opens where (at at time zone tz)::date = today),
      'dau',                 (select count(distinct user_id) from public.entries where (coalesce(updated_at,created_at) at time zone tz)::date = today),
      'wau',                 (select count(distinct user_id) from public.entries where coalesce(updated_at,created_at) > now() - interval '7 days'),
      'mau',                 (select count(distinct user_id) from public.entries where coalesce(updated_at,created_at) > now() - interval '30 days'),
      'activities',          (select count(*) from public.activities where not coalesce(archived,false)),
      'activities_new',      (select count(*) from public.activities where (created_at at time zone tz)::date >= since),
      'entries',             (select count(*) from public.entries),
      'entries_period',      (select count(*) from public.entries where day >= since and day <= today),
      'entries_today',       (select count(*) from public.entries where day = today),
      'avg_activities',      (select round(avg(n)::numeric,1) from (select count(*) n from public.activities group by user_id) x),
      'signins',             (select count(*) from public.app_opens where kind='signin' and (at at time zone tz)::date >= since),
      'signups_logged',      (select count(*) from public.app_opens where kind='signup' and (at at time zone tz)::date >= since)
    ),
    'daily', (select coalesce(json_agg(x order by x.day),'[]'::json) from (
      select g::date as day,
        (select count(*) from public.app_opens o where o.kind='open' and (o.at at time zone tz)::date = g::date) as opens,
        (select count(distinct device) from public.app_opens o where (o.at at time zone tz)::date = g::date) as devices,
        (select count(*) from public.entries e where e.day = g::date) as entries,
        (select count(*) from auth.users u where (u.created_at at time zone tz)::date = g::date) as signups,
        (select count(distinct user_id) from public.entries e where e.day = g::date) as active_users
      from generate_series(since, today, interval '1 day') g) x),
    'hours', (select coalesce(json_agg(x order by x.h),'[]'::json) from (
      select h, (select count(*) from public.app_opens o where o.kind='open' and (o.at at time zone tz)::date >= since
                 and extract(hour from (o.at at time zone tz))::int = h) as n
      from generate_series(0,23) h) x),
    'weekdays', (select coalesce(json_agg(x order by x.wd),'[]'::json) from (
      select wd, (select count(*) from public.entries e where e.day >= since and e.day <= today and extract(isodow from e.day)::int = wd) as n
      from generate_series(1,7) wd) x),
    'platforms', (select coalesce(json_object_agg(platform, n),'{}'::json) from (
      select platform, count(*) n from public.app_opens where kind='open' and (at at time zone tz)::date >= since group by platform) p),
    'types', (select coalesce(json_object_agg(t, n),'{}'::json) from (
      select coalesce(type,'check') t, count(*) n from public.activities where not coalesce(archived,false) group by 1) t),
    'funnel', json_build_object(
      'accounts',  (select count(*) from auth.users),
      'confirmed', (select count(*) from auth.users where email_confirmed_at is not null),
      'activity',  (select count(distinct user_id) from public.activities),
      'logged',    (select count(distinct user_id) from public.entries),
      'regular',   (select count(*) from (select user_id from public.entries group by user_id having count(distinct day) >= 7) z)
    ),
    'recent', (select coalesce(json_agg(x),'[]'::json) from (
      select at, kind, platform, signed_in from public.app_opens order by at desc limit 30) x)
  ) into r;
  return r;
end; $$;
revoke all on function public.app_dashboard(int) from public, anon;
grant execute on function public.app_dashboard(int) to authenticated;
comment on function public.app_dashboard(int) is 'Owner-only aggregated analytics for the Crossyear dashboard. Counts only; no names, emails or entry contents. SECURITY DEFINER is intentional.';;
