drop policy if exists "log anonymous app events" on public.app_opens;
create policy "log anonymous app events" on public.app_opens for insert to anon, authenticated
  with check (at between now() - interval '5 minutes' and now() + interval '1 minute');
comment on function public.app_usage_stats(int) is 'Owner-only stats for the Crossyear stats page; raises unless auth.uid() is the owner. SECURITY DEFINER is intentional.';
comment on function public.delete_my_account() is 'Lets a signed-in Crossyear user delete only their own account and data. SECURITY DEFINER is intentional.';;
