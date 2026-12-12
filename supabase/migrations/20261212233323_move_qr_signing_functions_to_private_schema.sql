alter function public.issue_member_qr() set schema private;
alter function private.issue_member_qr() set search_path=public,private,extensions,pg_temp;
revoke all on function private.issue_member_qr() from public,anon;
grant execute on function private.issue_member_qr() to authenticated;
create or replace function public.issue_member_qr() returns text language sql security invoker
set search_path=public,private,extensions,pg_temp as $$ select private.issue_member_qr(); $$;
revoke all on function public.issue_member_qr() from public,anon;
grant execute on function public.issue_member_qr() to authenticated;
alter function public.verify_member_qr(text) set schema private;
alter function private.verify_member_qr(text) set search_path=public,private,extensions,pg_temp;
revoke all on function private.verify_member_qr(text) from public,anon;
grant execute on function private.verify_member_qr(text) to authenticated;
create or replace function public.verify_member_qr(p_token text) returns table(full_name text,role text,class_name text)
language sql security invoker set search_path=public,private,extensions,pg_temp
as $$ select * from private.verify_member_qr(p_token); $$;
revoke all on function public.verify_member_qr(text) from public,anon;
grant execute on function public.verify_member_qr(text) to authenticated;
