create table if not exists public.member_ag_participation (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles(id) on delete cascade,
  ag_name text not null check (char_length(btrim(ag_name)) between 2 and 180),
  held_on date not null,
  notes text not null default '' check (char_length(notes) <= 1000),
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists member_ag_participation_member_date_idx
  on public.member_ag_participation(member_id, held_on desc);

alter table public.member_ag_participation enable row level security;

drop policy if exists member_ag_participation_read_active on public.member_ag_participation;
create policy member_ag_participation_read_active
on public.member_ag_participation for select to authenticated
using (exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.active = true));

drop policy if exists member_ag_participation_bex_insert on public.member_ag_participation;
create policy member_ag_participation_bex_insert
on public.member_ag_participation for insert to authenticated
with check ((select private.current_user_is_bex()) and exists (select 1 from public.profiles p where p.id = member_id));

drop policy if exists member_ag_participation_bex_update on public.member_ag_participation;
create policy member_ag_participation_bex_update
on public.member_ag_participation for update to authenticated
using ((select private.current_user_is_bex()))
with check ((select private.current_user_is_bex()) and exists (select 1 from public.profiles p where p.id = member_id));

drop policy if exists member_ag_participation_bex_delete on public.member_ag_participation;
create policy member_ag_participation_bex_delete
on public.member_ag_participation for delete to authenticated
using ((select private.current_user_is_bex()));