-- Make member profile details visible to every signed-in CSE Hub account.
-- Keep profile editing restricted to the profile owner.
alter table public.member_private_profiles rename to member_profiles;

drop policy if exists member_private_profiles_select_owner_or_authorized on public.member_profiles;
drop policy if exists member_private_profiles_insert_owner on public.member_profiles;
drop policy if exists member_private_profiles_update_owner on public.member_profiles;

alter table public.member_profiles drop column if exists visible_to_bex;
alter table public.member_profiles drop column if exists visible_to_department_directors;

create policy member_profiles_select_authenticated
on public.member_profiles
for select
to authenticated
using (true);

create policy member_profiles_insert_owner
on public.member_profiles
for insert
to authenticated
with check (user_id = (select auth.uid()));

create policy member_profiles_update_owner
on public.member_profiles
for update
to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
