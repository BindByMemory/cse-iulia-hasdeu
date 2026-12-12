create table public.classes (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 created_at timestamptz not null default now()
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null,
 class_id uuid references public.classes(id) on delete set null,
 role text not null check(role in ('bex','representative','delegate')),
 active boolean not null default true,
 created_at timestamptz not null default now(),
 constraint profiles_role_class_check check(
  (role='bex' and class_id is null) or (role in ('representative','delegate') and class_id is not null)
 )
);
create unique index profiles_one_active_representative_per_class
 on public.profiles(class_id) where role='representative' and active=true;
create table public.meetings (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 starts_at timestamptz not null,
 location text not null,
 meeting_type text not null,
 agenda text[] not null default '{}',
 created_by uuid references public.profiles(id) on delete set null,
 created_at timestamptz not null default now()
);
create table public.announcements (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 category text not null,
 body text not null,
 is_pinned boolean not null default false,
 published_at timestamptz not null default now(),
 created_by uuid references public.profiles(id) on delete set null,
 created_at timestamptz not null default now()
);
create or replace function public.current_user_is_bex()
returns boolean language sql stable security definer
set search_path=public,pg_temp
as $$
 select exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='bex' and p.active=true);
$$;
create or replace function public.enforce_class_member_limits()
returns trigger language plpgsql security definer
set search_path=public,pg_temp
as $$
declare delegate_count integer; declare representative_count integer;
begin
 if new.role in ('representative','delegate') and new.active then
  perform pg_advisory_xact_lock(hashtextextended(new.class_id::text,0));
  if new.role='delegate' then
   select count(*) into delegate_count from public.profiles where class_id=new.class_id and role='delegate' and active=true and id<>new.id;
   if delegate_count>=3 then raise exception 'O clasă poate avea maximum 3 delegați activi.' using errcode='23514'; end if;
  else
   select count(*) into representative_count from public.profiles where class_id=new.class_id and role='representative' and active=true and id<>new.id;
   if representative_count>=1 then raise exception 'O clasă poate avea un singur reprezentant activ.' using errcode='23505'; end if;
  end if;
 end if;
 return new;
end; $$;
create trigger enforce_class_member_limits_before_write
before insert or update of role,class_id,active on public.profiles
for each row execute function public.enforce_class_member_limits();
alter table public.classes enable row level security;
alter table public.profiles enable row level security;
alter table public.meetings enable row level security;
alter table public.announcements enable row level security;
create policy classes_active_members_read on public.classes for select to authenticated
using(exists(select 1 from public.profiles p where p.class_id=classes.id and p.id=(select auth.uid()) and p.active=true) or (select public.current_user_is_bex()));
create policy classes_bex_manage on public.classes for all to authenticated
using((select public.current_user_is_bex())) with check((select public.current_user_is_bex()));
create policy profiles_read_self_or_bex on public.profiles for select to authenticated
using(id=(select auth.uid()) or (select public.current_user_is_bex()));
create policy profiles_bex_insert on public.profiles for insert to authenticated
with check((select public.current_user_is_bex()));
create policy profiles_bex_update on public.profiles for update to authenticated
using((select public.current_user_is_bex())) with check((select public.current_user_is_bex()));
create policy profiles_bex_delete on public.profiles for delete to authenticated
using((select public.current_user_is_bex()));
create policy meetings_active_members_read on public.meetings for select to authenticated
using(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy meetings_bex_manage on public.meetings for all to authenticated
using((select public.current_user_is_bex())) with check((select public.current_user_is_bex()));
create policy announcements_active_members_read on public.announcements for select to authenticated
using(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy announcements_bex_manage on public.announcements for all to authenticated
using((select public.current_user_is_bex())) with check((select public.current_user_is_bex()));
grant usage on schema public to authenticated;
grant select,insert,update,delete on public.classes,public.profiles,public.meetings,public.announcements to authenticated;
