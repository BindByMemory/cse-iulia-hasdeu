create table if not exists private.used_qr_windows (
  profile_id uuid not null references public.profiles(id) on delete cascade,
  time_window bigint not null,
  expires_at timestamptz not null,
  primary key(profile_id,time_window)
);
revoke all on private.used_qr_windows from public,anon,authenticated;

create or replace function private.verify_member_qr_sequence(p_tokens text[])
returns table(full_name text,role text,class_name text)
language plpgsql security definer
set search_path=public,private,extensions,pg_temp as $$
declare
  token_name text; token_window bigint; token_signature text; current_window bigint;
  secret_value bytea; candidate public.profiles%rowtype; expected_signature text;
  i integer; inserted_count integer; signatures_valid boolean; first_window bigint;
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
  first_window=split_part(p_tokens[1],'|',3)::bigint;
  token_window=split_part(p_tokens[6],'|',3)::bigint;
  if current_window-token_window < -1 or current_window-token_window > 3
     or current_window-first_window > 8 then
    raise exception 'Secvența QR a expirat. Scanează din nou.';
  end if;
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
      delete from private.used_qr_windows where expires_at<clock_timestamp();
      insert into private.used_qr_windows(profile_id,time_window,expires_at)
      select candidate.id,split_part(p_tokens[g],'|',3)::bigint,clock_timestamp()+interval '1 minute'
      from generate_series(1,6) as g
      on conflict do nothing;
      get diagnostics inserted_count=row_count;
      if inserted_count<>6 then raise exception 'Unul sau mai multe coduri din această secvență au fost deja utilizate.'; end if;
      if candidate.class_id is null then return query select candidate.full_name,candidate.role,''::text;
      else return query select candidate.full_name,candidate.role,coalesce(c.name,'') from public.classes c where c.id=candidate.class_id; end if;
      return;
    end if;
  end loop;
  raise exception 'Cod invalid sau expirat.';
end;
$$;