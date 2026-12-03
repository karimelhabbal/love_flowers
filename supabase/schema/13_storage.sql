-- Storage buckets and policies
-- Generated from the linked Supabase project by supabase/schema/dump_schema.js
-- Bucket rows are configuration, not user content.
-- Do not edit by hand: re-run the dump instead.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images', 'product-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Storage object policies
create policy "product_images_admin_delete" on storage."objects" as permissive for delete to "authenticated" using (((bucket_id = 'product-images'::text) AND private.is_admin()));
create policy "product_images_admin_insert" on storage."objects" as permissive for insert to "authenticated" with check (((bucket_id = 'product-images'::text) AND private.is_admin()));
create policy "product_images_admin_update" on storage."objects" as permissive for update to "authenticated" using (((bucket_id = 'product-images'::text) AND private.is_admin())) with check (((bucket_id = 'product-images'::text) AND private.is_admin()));
create policy "product_images_public_read" on storage."objects" as permissive for select to "public" using ((bucket_id = 'product-images'::text));
