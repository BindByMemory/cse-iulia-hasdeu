-- The create-member Edge Function uses the service-role client to validate
-- the selected class before sending an invitation. RLS policies govern
-- authenticated app users, but service_role still needs SQL table privileges.
-- Grant read-only access to this lookup table; do not broaden authenticated access.
grant select on table public.classes to service_role;
