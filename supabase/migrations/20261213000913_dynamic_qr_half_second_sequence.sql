create table if not exists private.used_qr_sequences (
  fingerprint text primary key,
  expires_at timestamptz not null
);
revoke all on private.used_qr_sequences from public, anon, authenticated;

create or replace function private.issue_member_qr()
returns text language plpgsql security definer
set search_path=public,private,extensions,pg_temp as $$
declare
  member_row public.profiles%rowtype;
  secret_value bytea;
  time_window bigint;
  signature_value text;
begin
  select * into member_row from public.profiles
  where id=(select auth.uid()) and active=true;
  if member_row.id is null then raise exception 'Cont inactiv sau profil inexistent.'; end if;
  select secret into secret_value from private.cse_qr_secret where id=1;
  time_window=floor(extract(epoch from clock_timestamp())/0.5)::bigint;
  signature_value=encode(extensions.hmac(
    convert_to(member_row.full_name||'|'||time_window::text||'|'||member_row.id::text||'|v2','UTF8'),
    secret_value,'sha256'),'hex');
  return 'CSE2|'||member_row.full_name||'|'||time_window::text||'|'||signature_value;
end;
$$;
revoke all on function private.issue_member_qr() from public,anon;
grant execute on function private.issue_member_qr() to authenticated;

create or replace function private.verify_member_qr_sequence(p_tokens text[])
returns table(full_name text,role text,class_name text)
language plpgsql security definer
set search_path=public,private,extensions,pg_temp as $$
declare
  token_name text; token_window bigint; token_signature text; current_window bigint;
  secret_value bytea; candidate public.profiles%rowtype; expected_signature text;
  i integer; fingerprint text; inserted_count integer; signatures_valid boolean;
begin
  if not private.current_user_is_bex() then raise exception 'Doar BEx poate verifica legitimațiile.'; end if;
  if coalesce(array_length(p_tokens,1),0)<>6 then raise exception 'Sunt necesare șase coduri consecutive.'; end if;
  current_window=floor(extract(epoch from clock_timestamp())/0.5)::bigint;
  for i in 1..6 loop
    if array_length(string_to_array(p_tokens[i],'|'),1)<>4
      or split_part(p_tokens[i],'|',1)<>'CSE2'
      or split_part(p_tokens[i],'|',3)!~'^[0-9]+$' then raise exception 'Secvență QR invalidă.'; end if;
    if i=1 then token_name=split_part(p_tokens[i],'|',2);
    elsif split_part(p_tokens[i],'|',2)<>token_name then raise exception 'Codurile nu aparțin aceleiași legitimații.'; end if;
    token_window=split_part(p_tokens[i],'|',3)::bigint;
    if i>1 and token_window<>split_part(p_tokens[i-1],'|',3)::bigint+1 then raise exception 'Codurile nu sunt consecutive.'; end if;
  end loop;
  token_window=split_part(p_tokens[6],'|',3)::bigint;
  if current_window-token_window < -1 or current_window-token_window > 3 then raise exception 'Secvența QR a expirat. Scanează din nou.'; end if;
  select secret into secret_value from private.cse_qr_secret where id=1;
  for candidate in select * from public.profiles where full_name=token_name and active=true loop
    signatures_valid=true;
    for i in 1..6 loop
      token_window=split_part(p_tokens[i],'|',3)::bigint;
      token_signature=split_part(p_tokens[i],'|',4);
      expected_signature=encode(extensions.hmac(
        convert_to(candidate.full_name||'|'||token_window::text||'|'||candidate.id::text||'|v2','UTF8'),
        secret_value,'sha256'),'hex');
      if expected_signature<>token_signature then signatures_valid=false; exit; end if;
    end loop;
    if signatures_valid then
      delete from private.used_qr_sequences where expires_at<clock_timestamp();
      fingerprint=encode(extensions.digest(convert_to(array_to_string(p_tokens,chr(10)),'UTF8'),'sha256'),'hex');
      insert into private.used_qr_sequences(fingerprint,expires_at)
      values(fingerprint,clock_timestamp()+interval '1 minute') on conflict do nothing;
      get diagnostics inserted_count=row_count;
      if inserted_count<>1 then raise exception 'Această secvență QR a fost deja utilizată.'; end if;
      if candidate.class_id is null then return query select candidate.full_name,candidate.role,''::text;
      else return query select candidate.full_name,candidate.role,coalesce(c.name,'') from public.classes c where c.id=candidate.class_id; end if;
      return;
    end if;
  end loop;
  raise exception 'Cod invalid sau expirat.';
end;
$$;
revoke all on function private.verify_member_qr_sequence(text[]) from public,anon;
grant execute on function private.verify_member_qr_sequence(text[]) to authenticated;

create or replace function public.verify_member_qr_sequence(p_tokens text[])
returns table(full_name text,role text,class_name text)
language sql security invoker
set search_path=public,private,extensions,pg_temp
as $$ select * from private.verify_member_qr_sequence(p_tokens); $$;
revoke all on function public.verify_member_qr_sequence(text[]) from public,anon;
grant execute on function public.verify_member_qr_sequence(text[]) to authenticated;