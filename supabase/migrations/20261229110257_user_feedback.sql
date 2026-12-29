create table if not exists public.feedback(
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind text not null default 'idea' check (kind in ('idea','problem','question','praise')),
  message text not null check (char_length(message) between 3 and 1000),
  platform text check (char_length(platform) <= 20),
  created_at timestamptz not null default now()
);
alter table public.feedback enable row level security;
create policy feedback_insert_own on public.feedback for insert to authenticated
  with check (user_id = auth.uid() and created_at between now() - interval '5 minutes' and now() + interval '1 minute');
create policy feedback_read_own on public.feedback for select to authenticated using (user_id = auth.uid());
comment on table public.feedback is 'Messages users send from Settings → Send feedback. Users can add and read only their own.';

-- at most 10 messages per user per day
create or replace function public.feedback_rate_limit() returns trigger language plpgsql set search_path = public as $$
begin
  if (select count(*) from feedback where user_id = new.user_id and created_at > now() - interval '1 day') >= 10 then
    raise exception 'Too many messages today. Please try again tomorrow.' using errcode = 'check_violation';
  end if;
  return new;
end $$;
drop trigger if exists feedback_rate_limit on public.feedback;
create trigger feedback_rate_limit before insert on public.feedback for each row execute function public.feedback_rate_limit();;
