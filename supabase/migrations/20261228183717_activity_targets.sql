alter table public.activities add column if not exists goal jsonb;
alter table public.activities drop constraint if exists activities_goal_check;
alter table public.activities add constraint activities_goal_check check (
  goal is null or (jsonb_typeof(goal) = 'object' and pg_column_size(goal) < 600)
);
comment on column public.activities.goal is 'Optional target: {kind: days|amount, value, start: YYYY-MM-DD, end: YYYY-MM-DD, reached?: YYYY-MM-DD}';;
