-- Real book covers (EPUB cover image / first PDF page) as small JPEGs
-- (under 200 KB each; the app compresses before upload).
-- Private bucket; each user only touches files under "<their uid>/".
-- books.cover_url holds the object path ("<uid>/<book id>.jpg"), or ''
-- when the file has no cover.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('covers', 'covers', false, 204800, array['image/jpeg'])  -- 200 KB
on conflict (id) do nothing;

create policy "covers: read own"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "covers: upload own"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Needed for upsert (re-making a cover).
create policy "covers: update own"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "covers: delete own"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
