create table if not exists public.ai_usage(
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null default (now() at time zone 'utc')::date,
  count int not null default 0,
  primary key(user_id, day)
);
alter table public.ai_usage enable row level security;
comment on table public.ai_usage is 'Daily AI coach message count per user. No client policies: only the coach edge function (service role) touches it.';

create or replace function public.ai_take_quota(p_user uuid, p_limit int)
returns int language plpgsql security definer set search_path = public as $$
declare c int;
begin
  insert into ai_usage(user_id, day, count) values (p_user, (now() at time zone 'utc')::date, 1)
  on conflict (user_id, day) do update set count = ai_usage.count + 1
  returning count into c;
  if c > p_limit then
    update ai_usage set count = p_limit where user_id = p_user and day = (now() at time zone 'utc')::date;
    return -1;
  end if;
  return p_limit - c;
end $$;
revoke all on function public.ai_take_quota(uuid,int) from public, anon, authenticated;
grant execute on function public.ai_take_quota(uuid,int) to service_role;;
