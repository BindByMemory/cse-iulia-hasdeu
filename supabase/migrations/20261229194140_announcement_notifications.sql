-- Announcement notification delivery and per-member inbox.
-- Existing announcements default to all active roles and do not retroactively send push/email.

alter table public.announcements
  add column if not exists target_roles text[] not null
    default array['bex','representative','delegate','department_director','cmeb_mandated']::text[],
  add column if not exists notify_push boolean not null default false,
  add column if not exists notify_email boolean not null default false;

alter table public.announcements
  drop constraint if exists announcements_target_roles_valid;
alter table public.announcements
  add constraint announcements_target_roles_valid
  check (
    cardinality(target_roles) > 0
    and target_roles <@ array['bex','representative','delegate','department_director','cmeb_mandated']::text[]
  );

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  announcement_id uuid not null references public.announcements(id) on delete cascade,
  title text not null,
  body text not null,
  category text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  unique (recipient_id, announcement_id)
);

create index if not exists notifications_recipient_created_idx
  on public.notifications (recipient_id, created_at desc);

create table if not exists public.push_subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  endpoint text not null unique,
  p256dh text not null,
  auth text not null,
  user_agent text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists push_subscriptions_user_id_idx
  on public.push_subscriptions (user_id);

create table if not exists public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.notifications(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  channel text not null check (channel in ('push','email')),
  status text not null default 'pending' check (status in ('pending','sent','skipped','failed')),
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  delivered_at timestamptz,
  created_at timestamptz not null default now(),
  unique (notification_id, channel)
);

create index if not exists notification_deliveries_pending_idx
  on public.notification_deliveries (status, channel, created_at);

alter table public.notifications enable row level security;
alter table public.push_subscriptions enable row level security;
alter table public.notification_deliveries enable row level security;

revoke all on public.notifications from anon, authenticated;
revoke all on public.push_subscriptions from anon, authenticated;
revoke all on public.notification_deliveries from anon, authenticated;

grant select, update (read_at) on public.notifications to authenticated;
grant select, insert, update, delete on public.push_subscriptions to authenticated;
grant all on public.notifications, public.push_subscriptions, public.notification_deliveries to service_role;

drop policy if exists notifications_read_own on public.notifications;
create policy notifications_read_own
  on public.notifications for select to authenticated
  using (recipient_id = (select auth.uid()));

drop policy if exists notifications_mark_own_read on public.notifications;
create policy notifications_mark_own_read
  on public.notifications for update to authenticated
  using (recipient_id = (select auth.uid()))
  with check (recipient_id = (select auth.uid()));

drop policy if exists push_subscriptions_manage_own on public.push_subscriptions;
create policy push_subscriptions_manage_own
  on public.push_subscriptions for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Audience filtering is enforced by RLS, not only by the client UI.
drop policy if exists announcements_active_members_read on public.announcements;
create policy announcements_active_members_read
  on public.announcements for select to authenticated
  using (
    exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and p.active = true
        and (p.role = 'bex' or p.role = any (announcements.target_roles))
    )
  );

create or replace function private.prevent_announcement_delivery_changes()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  if new.target_roles is distinct from old.target_roles
     or new.notify_push is distinct from old.notify_push
     or new.notify_email is distinct from old.notify_email then
    raise exception 'Audience and delivery channels are fixed when an announcement is published.';
  end if;
  return new;
end;
$function$;

revoke all on function private.prevent_announcement_delivery_changes() from public, anon, authenticated;

drop trigger if exists announcements_delivery_options_immutable on public.announcements;
create trigger announcements_delivery_options_immutable
  before update on public.announcements
  for each row execute function private.prevent_announcement_delivery_changes();

create or replace function private.create_announcement_notifications()
returns trigger
language plpgsql
security definer
set search_path = ''
as $notify$
declare
  actor_role text;
  all_roles text[] := array['bex','representative','delegate','department_director','cmeb_mandated']::text[];
begin
  select p.role
    into actor_role
    from public.profiles p
   where p.id = (select auth.uid())
     and p.active = true;

  if actor_role is null or new.created_by is distinct from (select auth.uid()) then
    raise exception 'Announcement author is not an active CȘE member.';
  end if;

  if actor_role = 'department_director'
     and (new.target_roles <> all_roles or new.notify_push or new.notify_email) then
    raise exception 'Department directors cannot configure audience or external delivery.';
  end if;

  if actor_role not in ('bex','department_director') then
    raise exception 'Only BEx or department directors may publish announcements.';
  end if;

  insert into public.notifications (recipient_id, announcement_id, title, body, category)
  select p.id, new.id, new.title, new.body, new.category
    from public.profiles p
   where p.active = true
     and p.id <> new.created_by
     and p.role = any (new.target_roles)
  on conflict (recipient_id, announcement_id) do nothing;

  if actor_role = 'bex' and new.notify_push then
    insert into public.notification_deliveries (notification_id, recipient_id, channel)
    select n.id, n.recipient_id, 'push'
      from public.notifications n
     where n.announcement_id = new.id
    on conflict (notification_id, channel) do nothing;
  end if;

  if actor_role = 'bex' and new.notify_email then
    insert into public.notification_deliveries (notification_id, recipient_id, channel)
    select n.id, n.recipient_id, 'email'
      from public.notifications n
     where n.announcement_id = new.id
    on conflict (notification_id, channel) do nothing;
  end if;

  return new;
end;
$notify$;

revoke all on function private.create_announcement_notifications() from public, anon, authenticated;

drop trigger if exists announcements_create_notifications on public.announcements;
create trigger announcements_create_notifications
  after insert on public.announcements
  for each row execute function private.create_announcement_notifications();

-- Keep the inbox live without exposing any other table through Realtime.
do $realtime$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'notifications'
     )
     and not exists (select 1 from pg_publication where pubname = 'supabase_realtime' and puballtables) then
    execute 'alter publication supabase_realtime add table public.notifications';
  end if;
end;
$realtime$;
