create table if not exists private.cse_qr_secret(id smallint primary key check(id=1),secret bytea not null);
revoke all on private.cse_qr_secret from public,anon,authenticated;
insert into private.cse_qr_secret(id,secret) values(1,extensions.gen_random_bytes(32)) on conflict(id) do nothing;
create or replace function public.issue_member_qr() returns text language plpgsql security definer
set search_path=public,private,extensions,pg_temp as $$
declare member_row public.profiles%rowtype; declare secret_value bytea; declare time_window bigint; declare signature_value text;
begin
 select * into member_row from public.profiles where id=(select auth.uid()) and active=true;
 if member_row.id is null then raise exception 'Cont inactiv sau profil inexistent.'; end if;
 select secret into secret_value from private.cse_qr_secret where id=1;
 time_window=floor(extract(epoch from clock_timestamp())/30)::bigint;
 signature_value=encode(extensions.hmac(convert_to(member_row.full_name||'|'||time_window::text||'|'||member_row.id::text,'UTF8'),secret_value,'sha256'),'hex');
 return 'CSE|'||member_row.full_name||'|'||time_window::text||'|'||signature_value;
end; $$;
revoke all on function public.issue_member_qr() from public,anon;
grant execute on function public.issue_member_qr() to authenticated;
create or replace function public.verify_member_qr(p_token text) returns table(full_name text,role text,class_name text)
language plpgsql security definer set search_path=public,private,extensions,pg_temp as $$
declare token_name text; declare token_window bigint; declare token_signature text; declare current_window bigint;
declare secret_value bytea; declare candidate public.profiles%rowtype; declare expected_signature text;
begin
 if not private.current_user_is_bex() then raise exception 'Doar BEx poate verifica legitimațiile.'; end if;
 if array_length(string_to_array(p_token,'|'),1)<>4 or split_part(p_token,'|',1)<>'CSE' then raise exception 'Cod invalid sau expirat.'; end if;
 token_name=split_part(p_token,'|',2);
 if split_part(p_token,'|',3)!~'^[0-9]+$' then raise exception 'Cod invalid sau expirat.'; end if;
 token_window=split_part(p_token,'|',3)::bigint; token_signature=split_part(p_token,'|',4);
 current_window=floor(extract(epoch from clock_timestamp())/30)::bigint;
 if abs(current_window-token_window)>1 then raise exception 'Cod invalid sau expirat.'; end if;
 select secret into secret_value from private.cse_qr_secret where id=1;
 for candidate in select * from public.profiles where full_name=token_name and active=true loop
  expected_signature=encode(extensions.hmac(convert_to(candidate.full_name||'|'||token_window::text||'|'||candidate.id::text,'UTF8'),secret_value,'sha256'),'hex');
  if expected_signature=token_signature then
   if candidate.class_id is null then return query select candidate.full_name,candidate.role,''::text;
   else return query select candidate.full_name,candidate.role,coalesce(c.name,'') from public.classes c where c.id=candidate.class_id; end if;
   return;
  end if;
 end loop;
 raise exception 'Cod invalid sau expirat.';
end; $$;
revoke all on function public.verify_member_qr(text) from public,anon;
grant execute on function public.verify_member_qr(text) to authenticated;
