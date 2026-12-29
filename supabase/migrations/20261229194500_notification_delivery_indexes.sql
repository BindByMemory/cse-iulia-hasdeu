-- Index notification lookup paths and make the service-only delivery table explicit to the linter.
drop index if exists public.notification_deliveries_pending_idx;

create index if not exists notification_deliveries_notification_status_idx
  on public.notification_deliveries (notification_id, status, created_at);

create index if not exists notification_deliveries_recipient_id_idx
  on public.notification_deliveries (recipient_id);

create index if not exists notifications_announcement_id_idx
  on public.notifications (announcement_id);

drop policy if exists notification_deliveries_service_role_access on public.notification_deliveries;
create policy notification_deliveries_service_role_access
  on public.notification_deliveries for all to service_role
  using (true)
  with check (true);
