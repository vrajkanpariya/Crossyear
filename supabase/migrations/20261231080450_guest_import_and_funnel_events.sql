-- 1) funnel events
alter table public.app_opens drop constraint if exists app_opens_kind_check;
alter table public.app_opens add constraint app_opens_kind_check check (kind = any (array[
  'open','signin','signup','welcome','guest','signup_start','signup_error','signin_error','oauth_google','oauth_apple','guest_saved']));

-- 2) the log-window trigger also lets the guest import through
create or replace function public.entries_only_recent_days()
returns trigger language plpgsql set search_path to '' as $function$
declare utc_today date := (now() at time zone 'UTC')::date;
begin
  if tg_op = 'UPDATE' and current_setting('crossyear.converting', true) = 'on'
     and new.day = old.day and new.activity_id = old.activity_id then
    return new;
  end if;
  if tg_op = 'INSERT' and current_setting('crossyear.importing', true) = 'on'
     and new.day between utc_today - 366 and utc_today + 1 then
    return new;
  end if;
  if new.day < utc_today - 2 or new.day > utc_today + 1 then
    raise exception 'Crossyear only lets you log today or yesterday (tried %).', new.day
      using errcode = 'check_violation';
  end if;
  return new;
end; $function$;

-- 3) move what someone logged before making an account into that account
create or replace function public.import_guest_data(p jsonb)
returns int language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); n int;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if jsonb_typeof(p->'activities') <> 'array' or jsonb_array_length(p->'activities') > 50
     or jsonb_typeof(p->'entries') <> 'array' or jsonb_array_length(p->'entries') > 20000 then
    raise exception 'too much data';
  end if;
  insert into activities(id, user_id, name, type, unit, mark, archived, position, goal)
  select (a->>'id')::uuid, uid, left(coalesce(a->>'name','Activity'),40),
         case when a->>'type' in ('done','number','duration','time') then a->>'type' else 'done' end,
         left(coalesce(a->>'unit',''),12), left(coalesce(a->>'mark',''),4),
         coalesce((a->>'archived')::boolean,false),
         coalesce((a->>'position')::int,0) + coalesce((select max(position)+1 from activities where user_id = uid),0),
         case when jsonb_typeof(a->'goal')='object' and pg_column_size(a->'goal') < 600 then a->'goal' else null end
  from jsonb_array_elements(p->'activities') a
  on conflict (id) do nothing;
  perform set_config('crossyear.importing','on',true);
  insert into entries(user_id, activity_id, day, value, time_of_day, note)
  select uid, (e->>'activity_id')::uuid, (e->>'day')::date,
         nullif(e->>'value','')::numeric, nullif(e->>'time_of_day','')::time, left(coalesce(e->>'note',''),500)
  from jsonb_array_elements(p->'entries') e
  where (e->>'activity_id')::uuid in (select id from activities where user_id = uid)
  on conflict (activity_id, day) do nothing;
  get diagnostics n = row_count;
  perform set_config('crossyear.importing','off',true);
  return n;
end $$;
revoke all on function public.import_guest_data(jsonb) from public, anon;
grant execute on function public.import_guest_data(jsonb) to authenticated;;
