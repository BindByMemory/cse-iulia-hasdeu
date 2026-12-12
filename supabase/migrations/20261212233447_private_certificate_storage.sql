insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('cse-certificates','cse-certificates',false,10485760,array['application/pdf'])
on conflict(id) do update set public=false,file_size_limit=10485760,allowed_mime_types=array['application/pdf'];
drop policy if exists cse_certificates_read on storage.objects;
create policy cse_certificates_read on storage.objects for select to authenticated
using(bucket_id='cse-certificates' and ((select private.current_user_is_bex()) or exists(select 1 from public.certificates c where c.file_path=name and c.recipient_id=(select auth.uid()))));
drop policy if exists cse_certificates_upload on storage.objects;
create policy cse_certificates_upload on storage.objects for insert to authenticated
with check(bucket_id='cse-certificates' and (select private.current_user_is_bex()));
drop policy if exists cse_certificates_delete on storage.objects;
create policy cse_certificates_delete on storage.objects for delete to authenticated
using(bucket_id='cse-certificates' and (select private.current_user_is_bex()));
