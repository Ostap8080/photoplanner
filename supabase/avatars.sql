-- Configure Firebase Third-party Auth for photoplanner-33caa before applying.
-- Avatar URLs can be shared. Uploads require the Firebase owner's ID token.
begin;

insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
)
values (
  'avatars',
  'avatars',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
);

-- By default Firebase ID tokens have no Postgres role claim. Supabase assigns
-- them the anon role, so the signed Firebase claims are checked explicitly.
create policy "Firebase owners can upload their avatars"
on storage.objects
for insert
to anon, authenticated
with check (
  bucket_id = 'avatars'
  and (select auth.jwt() ->> 'iss') =
    'https://securetoken.google.com/photoplanner-33caa'
  and (select auth.jwt() ->> 'aud') = 'photoplanner-33caa'
  and (select auth.jwt() ->> 'sub') = (storage.foldername(name))[1]
  and name ~ '^[^/]+/[0-9a-f]{32}\.(jpg|jpeg|png|webp)$'
);

commit;
