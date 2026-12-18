insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('site-assets','site-assets',true,10485760,array['image/jpeg','image/png','image/webp','image/gif'])
on conflict(id) do update set public=true,file_size_limit=10485760,allowed_mime_types=array['image/jpeg','image/png','image/webp','image/gif'];
create policy "public read site assets" on storage.objects for select to anon,authenticated using(bucket_id='site-assets');
create policy "admin upload site assets" on storage.objects for insert to authenticated with check(bucket_id='site-assets' and public.is_admin());
create policy "admin update site assets" on storage.objects for update to authenticated using(bucket_id='site-assets' and public.is_admin()) with check(bucket_id='site-assets' and public.is_admin());
create policy "admin delete site assets" on storage.objects for delete to authenticated using(bucket_id='site-assets' and public.is_admin());
