-- The log-window trigger lets one trusted function through: unit conversion.
create or replace function public.entries_only_recent_days()
returns trigger language plpgsql set search_path to '' as $function$
declare utc_today date := (now() at time zone 'UTC')::date;
begin
  if tg_op = 'UPDATE' and current_setting('crossyear.converting', true) = 'on'
     and new.day = old.day and new.activity_id = old.activity_id then
    return new;
  end if;
  if new.day < utc_today - 2 or new.day > utc_today + 1 then
    raise exception 'Crossyear only lets you log today or yesterday (tried %).', new.day
      using errcode = 'check_violation';
  end if;
  return new;
end; $function$;

-- Convert every logged value of one of the caller's activities between known units.
create or replace function public.convert_activity_unit(p_activity uuid, p_from text, p_to text)
returns int language plpgsql security definer set search_path = public as $$
declare f numeric; n int;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not exists (select 1 from activities where id = p_activity and user_id = auth.uid()) then
    raise exception 'not your activity';
  end if;
  f := case lower(p_from) || '>' || lower(p_to)
    when 'km>mi' then 0.621371192 when 'mi>km' then 1.609344
    when 'm>ft' then 3.280839895 when 'ft>m' then 0.3048
    when 'kg>lb' then 2.204622622 when 'lb>kg' then 0.45359237
    when 'g>oz' then 0.035273962 when 'oz>g' then 28.349523125
    when 'l>ml' then 1000 when 'ml>l' then 0.001
    when 'km>m' then 1000 when 'm>km' then 0.001
    else null end;
  if f is null then raise exception 'cannot convert % to %', p_from, p_to; end if;
  perform set_config('crossyear.converting', 'on', true);
  update entries set value = round(value * f, 2), updated_at = now()
   where activity_id = p_activity and user_id = auth.uid() and value is not null;
  get diagnostics n = row_count;
  perform set_config('crossyear.converting', 'off', true);
  return n;
end $$;
revoke all on function public.convert_activity_unit(uuid,text,text) from public, anon;
grant execute on function public.convert_activity_unit(uuid,text,text) to authenticated;;
