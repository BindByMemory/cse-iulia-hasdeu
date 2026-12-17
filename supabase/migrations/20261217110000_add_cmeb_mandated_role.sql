alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role in ('bex','representative','delegate','department_director','cmeb_mandated'));

alter table public.profiles drop constraint if exists profile_class_role_check;
alter table public.profiles add constraint profile_class_role_check
  check (
    (role in ('bex','department_director','cmeb_mandated') and class_id is null)
    or (role in ('representative','delegate') and class_id is not null)
  );

drop policy if exists attendance_self_confirm on public.meeting_attendance;
create policy attendance_self_confirm
  on public.meeting_attendance
  for insert
  to authenticated
  with check (
    member_id = (select auth.uid())
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and (
          p.role <> 'cmeb_mandated'
          or exists (
            select 1
            from public.meetings m
            where m.id = meeting_attendance.meeting_id
              and lower(btrim(m.meeting_type)) <> 'adunare generală'
          )
        )
    )
  );
