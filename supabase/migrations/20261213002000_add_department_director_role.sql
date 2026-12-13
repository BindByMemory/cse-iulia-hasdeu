alter table public.profiles add column if not exists department text;

alter table public.profiles drop constraint if exists profile_class_role_check;
alter table public.profiles drop constraint if exists profiles_role_check;

alter table public.profiles add constraint profiles_role_check
  check (role in ('bex','representative','delegate','department_director'));

alter table public.profiles add constraint profile_class_role_check
  check (
    (role in ('bex','department_director') and class_id is null)
    or (role in ('representative','delegate') and class_id is not null)
  );

alter table public.profiles add constraint profile_department_check
  check (
    (role = 'department_director' and department is not null and btrim(department) <> '')
    or (role <> 'department_director' and department is null)
  );

drop policy if exists announcements_department_director_insert on public.announcements;
create policy announcements_department_director_insert
  on public.announcements
  for insert
  to authenticated
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and p.role = 'department_director'
    )
  );
