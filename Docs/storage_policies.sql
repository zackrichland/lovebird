-- ============================================
-- STORAGE BUCKET POLICIES
-- Run AFTER creating 'doodles' and 'avatars' buckets in Supabase UI
-- ============================================

-- Doodles bucket policies
create policy "Users can upload doodles to their conversations"
  on storage.objects for insert
  with check (
    bucket_id = 'doodles'
    and auth.uid() is not null
    and (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );

create policy "Users can view doodles in their conversations"
  on storage.objects for select
  using (
    bucket_id = 'doodles'
    and (storage.foldername(name))[1] in (
      select c.id::text from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );

-- Avatars bucket policies (for future use)
create policy "Users can upload own avatar"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "Users can update own avatar"
  on storage.objects for update
  using (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "Anyone can view avatars"
  on storage.objects for select
  using (bucket_id = 'avatars');

