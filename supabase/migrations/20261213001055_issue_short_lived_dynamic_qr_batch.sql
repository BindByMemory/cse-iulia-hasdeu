drop function if exists public.issue_member_qr();
drop function if exists private.issue_member_qr();

create or replace function private.issue_member_qr()
returns text[]
language plpgsql
security definer
set search_path=public,private,extensions,pg_temp
as $$
declare
  member_row public.profiles%rowtype;
  secret_value bytea;
  base_window bigint;
  token_batch text[];
begin
  select * into member_row from public.profiles
  where id=(select auth.uid()) and active=true;
  if member_row.id is null then raise exception 'Cont inactiv sau profil inexistent.'; end if;
  select secret into secret_value from private.cse_qr_secret where id=1;
  base_window=floor(extract(epoch from clock_timestamp())/0.5)::bigint;
  select array_agg(
    'CSE2|'||member_row.full_name||'|'||(base_window+n)::text||'|'||
    encode(extensions.hmac(
      convert_to(member_row.full_name||'|'||(base_window+n)::text||'|'||member_row.id::text||'|v2','UTF8'),
      secret_value,'sha256'),'hex')
    order by n
  ) into token_batch
  from generate_series(0,23) as seq(n);
  return token_batch;
end;
$$;
revoke all on function private.issue_member_qr() from public,anon;
grant execute on function private.issue_member_qr() to authenticated;

create or replace function public.issue_member_qr()
returns text[]
language sql
security invoker
set search_path=public,private,extensions,pg_temp
as $$ select private.issue_member_qr(); $$;
revoke all on function public.issue_member_qr() from public,anon;
grant execute on function public.issue_member_qr() to authenticated;