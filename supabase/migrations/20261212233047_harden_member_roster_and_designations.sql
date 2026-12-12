create or replace function private.current_user_is_active()
returns boolean language sql stable security definer set search_path=public,pg_temp
as $$ select exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true); $$;
revoke all on function private.current_user_is_active() from public,anon;
grant execute on function private.current_user_is_active() to authenticated;
drop policy if exists profiles_active_roster_read on public.profiles;
create policy profiles_active_roster_read on public.profiles for select to authenticated
using(active=true and (select private.current_user_is_active()));
create or replace function private.validate_meeting_designation()
returns trigger language plpgsql security definer set search_path=public,pg_temp
as $$
declare rep public.profiles%rowtype;
declare del public.profiles%rowtype;
begin
 select * into rep from public.profiles where id=new.representative_id and active=true;
 select * into del from public.profiles where id=new.delegate_id and active=true;
 if rep.id is null or rep.role<>'representative' or rep.class_id<>new.class_id then raise exception 'Reprezentant invalid pentru această clasă.'; end if;
 if del.id is null or del.role<>'delegate' or del.class_id<>new.class_id then raise exception 'Delegatul trebuie să fie activ și din aceeași clasă.'; end if;
 if rep.id<>(select auth.uid()) and not private.current_user_is_bex() then raise exception 'Nu poți desemna în numele altui reprezentant.'; end if;
 return new;
end; $$;
revoke all on function private.validate_meeting_designation() from public,anon,authenticated;
drop trigger if exists validate_meeting_designation_before_write on public.meeting_designations;
create trigger validate_meeting_designation_before_write before insert or update on public.meeting_designations
for each row execute function private.validate_meeting_designation();
