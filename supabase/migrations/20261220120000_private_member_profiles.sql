-- Private member profile details. Basic roster data remains in public.profiles.
create table public.member_private_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  bio text not null default '' check (char_length(bio) <= 500),
  avatar_url text check (avatar_url is null or (char_length(avatar_url) <= 2048 and avatar_url ~* '^https://')),
  contact_email text check (contact_email is null or (char_length(contact_email) <= 254 and contact_email ~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$')),
  instagram_url text check (instagram_url is null or (char_length(instagram_url) <= 2048 and instagram_url ~* '^https://')),
  linkedin_url text check (linkedin_url is null or (char_length(linkedin_url) <= 2048 and linkedin_url ~* '^https://')),
  visible_to_bex boolean not null default false,
  visible_to_department_directors boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table public.member_private_profiles enable row level security;

revoke all on table public.member_private_profiles from anon, public;
grant select, insert, update on table public.member_private_profiles to authenticated;

create policy member_private_profiles_select_owner_or_authorized
on public.member_private_profiles
for select
to authenticated
using (
  user_id = (select auth.uid())
  or exists (
    select 1
    from public.profiles viewer
    where viewer.id = (select auth.uid())
      and viewer.active = true
      and (
        (viewer.role = 'bex' and member_private_profiles.visible_to_bex = true)
        or
        (viewer.role = 'department_director' and member_private_profiles.visible_to_department_directors = true)
      )
  )
);

create policy member_private_profiles_insert_owner
on public.member_private_profiles
for insert
to authenticated
with check (user_id = (select auth.uid()));

create policy member_private_profiles_update_owner
on public.member_private_profiles
for update
to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
