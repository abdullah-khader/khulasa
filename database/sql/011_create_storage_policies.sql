
begin;

-- Upload
create policy "Students can upload their own note files"
    on storage.objects
    for insert
    to authenticated
    with check (
        bucket_id = 'study-notes'
        and (storage.foldername(name))[1]
            = (select auth.uid())::text
    );

-- Read published files
create policy "Published note files are readable"
    on storage.objects
    for select
    to anon, authenticated
    using (
        bucket_id = 'study-notes'
        and exists (
            select 1
            from public.notes
            where notes.file_path = storage.objects.name
              and notes.status = 'published'
        )
    );

-- Read own files
create policy "Students can read their own note files"
    on storage.objects
    for select
    to authenticated
    using (
        bucket_id = 'study-notes'
        and (storage.foldername(name))[1]
            = (select auth.uid())::text
    );

-- Delete own files
create policy "Students can delete their own note files"
    on storage.objects
    for delete
    to authenticated
    using (
        bucket_id = 'study-notes'
        and (storage.foldername(name))[1]
            = (select auth.uid())::text
    );

commit;
