-- Let department directors manage only the announcements they authored.
-- The executive board retains full control over every announcement and meeting.
drop policy if exists announcements_department_director_update on public.announcements;
create policy announcements_department_director_update
  on public.announcements
  for update
  to authenticated
  using (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and p.role = 'department_director'
    )
  )
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and p.role = 'department_director'
    )
  );

drop policy if exists announcements_department_director_delete on public.announcements;
create policy announcements_department_director_delete
  on public.announcements
  for delete
  to authenticated
  using (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and p.role = 'department_director'
    )
  );
