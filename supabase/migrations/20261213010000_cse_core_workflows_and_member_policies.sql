create table if not exists public.meeting_designations (
 id uuid primary key default gen_random_uuid(),
 meeting_id uuid not null references public.meetings(id) on delete cascade,
 class_id uuid not null references public.classes(id) on delete cascade,
 representative_id uuid not null references public.profiles(id),
 delegate_id uuid not null references public.profiles(id),
 created_at timestamptz not null default now(),
 unique(meeting_id,class_id),
 check(representative_id<>delegate_id)
);
create table if not exists public.meeting_attendance (
 id uuid primary key default gen_random_uuid(),
 meeting_id uuid not null references public.meetings(id) on delete cascade,
 member_id uuid not null references public.profiles(id) on delete cascade,
 confirmed_at timestamptz not null default now(),
 unique(meeting_id,member_id)
);
create table if not exists public.feedback (
 id uuid primary key default gen_random_uuid(),
 author_id uuid references public.profiles(id) on delete set null,
 category text not null,title text not null,body text not null,
 created_at timestamptz not null default now(),
 status text not null default 'nou' check(status in ('nou','în analiză','soluționat'))
);
create table if not exists public.alert_reports (
 id uuid primary key default gen_random_uuid(),
 author_id uuid references public.profiles(id) on delete set null,
 category text not null,description text not null,context text,
 urgency text not null default 'obișnuit' check(urgency in ('obișnuit','rapid','urgent')),
 contact_requested boolean not null default false,contact_email text,
 created_at timestamptz not null default now(),
 status text not null default 'nou' check(status in ('nou','în analiză','soluționat'))
);
create table if not exists public.certificates (
 id uuid primary key default gen_random_uuid(),title text not null,
 recipient_id uuid references public.profiles(id) on delete set null,
 recipient_role text not null check(recipient_role in ('representative','delegate','observer')),
 file_path text not null,uploaded_by uuid not null references public.profiles(id),
 created_at timestamptz not null default now()
);
alter table public.meeting_designations enable row level security;
alter table public.meeting_attendance enable row level security;
alter table public.feedback enable row level security;
alter table public.alert_reports enable row level security;
alter table public.certificates enable row level security;
drop policy if exists profiles_read_self_or_bex on public.profiles;
create policy profiles_active_roster_read on public.profiles for select to authenticated
using(active=true and exists(select 1 from public.profiles me where me.id=(select auth.uid()) and me.active=true));
create policy designations_read_active on public.meeting_designations for select to authenticated
using(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy designations_representative_manage on public.meeting_designations for all to authenticated
using(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true and p.role='representative' and p.class_id=meeting_designations.class_id) or (select private.current_user_is_bex()))
with check(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true and p.role='representative' and p.class_id=meeting_designations.class_id) or (select private.current_user_is_bex()));
create policy attendance_read_active on public.meeting_attendance for select to authenticated
using(exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy attendance_self_confirm on public.meeting_attendance for insert to authenticated
with check(member_id=(select auth.uid()) and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy attendance_self_cancel on public.meeting_attendance for delete to authenticated
using(member_id=(select auth.uid()) or (select private.current_user_is_bex()));
create policy feedback_insert_member on public.feedback for insert to authenticated
with check(author_id=(select auth.uid()) and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy feedback_read_bex on public.feedback for select to authenticated using((select private.current_user_is_bex()));
create policy feedback_update_bex on public.feedback for update to authenticated using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
create policy alerts_insert_member on public.alert_reports for insert to authenticated
with check(author_id=(select auth.uid()) and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.active=true));
create policy alerts_read_bex on public.alert_reports for select to authenticated using((select private.current_user_is_bex()));
create policy alerts_update_bex on public.alert_reports for update to authenticated using((select private.current_user_is_bex())) with check((select private.current_user_is_bex()));
create policy certificates_read_bex_or_recipient on public.certificates for select to authenticated
using((select private.current_user_is_bex()) or recipient_id=(select auth.uid()));
create policy certificates_insert_bex on public.certificates for insert to authenticated
with check((select private.current_user_is_bex()) and uploaded_by=(select auth.uid()));
create policy certificates_delete_bex on public.certificates for delete to authenticated
using((select private.current_user_is_bex()));
grant select,insert,update,delete on public.meeting_designations,public.meeting_attendance,public.feedback,public.alert_reports,public.certificates to authenticated;
grant select on public.profiles,public.classes,public.meetings,public.announcements to authenticated;
