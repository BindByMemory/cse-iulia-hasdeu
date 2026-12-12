create schema if not exists private;
grant usage on schema private to authenticated;
alter function public.current_user_is_bex() set schema private;
alter function private.current_user_is_bex() set search_path=public,pg_temp;
revoke all on function private.current_user_is_bex() from public,anon;
grant execute on function private.current_user_is_bex() to authenticated;
alter function public.enforce_class_member_limits() set schema private;
alter function private.enforce_class_member_limits() set search_path=public,pg_temp;
revoke all on function private.enforce_class_member_limits() from public,anon,authenticated;
drop policy classes_active_members_read on public.classes;
create policy classes_active_members_read on public.classes for select to authenticated
using(exists(select 1 from public.profiles p where p.class_id=classes.id and p.id=(select auth.uid()) and p.active=true) or (select private.current_user_is_bex()));
drop policy classes_bex_manage on public.classes;
create policy classes_bex_manage on public.classes for all to authenticated
using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
drop policy profiles_read_self_or_bex on public.profiles;
create policy profiles_read_self_or_bex on public.profiles for select to authenticated
using(id=(select auth.uid()) or (select private.current_user_is_bex()));
drop policy profiles_bex_insert on public.profiles;
create policy profiles_bex_insert on public.profiles for insert to authenticated
with check((select private.current_user_is_bex()));
drop policy profiles_bex_update on public.profiles;
create policy profiles_bex_update on public.profiles for update to authenticated
using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
drop policy profiles_bex_delete on public.profiles;
create policy profiles_bex_delete on public.profiles for delete to authenticated
using((select private.current_user_is_bex()));
drop policy meetings_bex_manage on public.meetings;
create policy meetings_bex_manage on public.meetings for all to authenticated
using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
drop policy announcements_bex_manage on public.announcements;
create policy announcements_bex_manage on public.announcements for all to authenticated
using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
