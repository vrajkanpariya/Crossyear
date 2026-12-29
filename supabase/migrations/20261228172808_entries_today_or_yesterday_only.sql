-- Crossyear rule: a day can only be logged or changed on that day or the day after.
-- The app enforces exactly "today or yesterday" in the person's own time zone; the server
-- allows a slightly wider window (UTC today -2 .. +1) so every time zone on Earth still works.
create or replace function public.entries_only_recent_days() returns trigger
language plpgsql set search_path = '' as $$
declare utc_today date := (now() at time zone 'UTC')::date;
begin
  if new.day < utc_today - 2 or new.day > utc_today + 1 then
    raise exception 'Crossyear only lets you log today or yesterday (tried %).', new.day
      using errcode = 'check_violation';
  end if;
  return new;
end; $$;
drop trigger if exists entries_only_recent_days on public.entries;
create trigger entries_only_recent_days before insert or update on public.entries
  for each row execute function public.entries_only_recent_days();;
