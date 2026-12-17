
begin;

create table public.notes (
    id uuid primary key default gen_random_uuid(),

    course_id uuid not null
        references public.courses(id)
        on delete restrict,

    author_id uuid not null default auth.uid()
        references public.profiles(id)
        on delete cascade,

    title text not null
        check (char_length(btrim(title)) between 1 and 100),

    description text not null
        check (char_length(btrim(description)) between 1 and 300),

    file_path text not null unique,

    file_type text not null
        check (file_type in ('pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png')),

    status text not null default 'published'
        check (status in ('published', 'removed')),

    created_at timestamptz not null default now(),

    updated_at timestamptz not null default now(),

    constraint notes_file_owner_check
        check (
            split_part(file_path, '/', 1) = author_id::text
            and split_part(file_path, '/', 2) <> ''
            and split_part(file_path, '/', 3) = ''
            and lower(right(file_path, length(file_type) + 1))
                = '.' || file_type
        )
);

-- Indexes
create index notes_course_id_idx
    on public.notes (course_id);

create index notes_author_id_idx
    on public.notes (author_id);

create index notes_created_at_idx
    on public.notes (created_at desc);

-- Update timestamp
create trigger notes_set_updated_at
    before update on public.notes
    for each row
    execute function private.set_updated_at();

-- Row Level Security
alter table public.notes
    enable row level security;

revoke all on table public.notes
    from public, anon, authenticated;

grant select on table public.notes
    to anon, authenticated;

grant insert (
    course_id,
    author_id,
    title,
    description,
    file_path,
    file_type
) on public.notes to authenticated;

grant update (
    course_id,
    title,
    description
) on public.notes to authenticated;

grant delete on public.notes
    to authenticated;

-- Read published notes
create policy "Published notes are publicly readable"
    on public.notes
    for select
    to anon, authenticated
    using (status = 'published');

-- Authors can read their own notes
create policy "Authors can read their own notes"
    on public.notes
    for select
    to authenticated
    using (author_id = (select auth.uid()));

-- Publish notes
create policy "Students can publish their own notes"
    on public.notes
    for insert
    to authenticated
    with check (
        author_id = (select auth.uid())
        and status = 'published'
    );

-- Edit notes
create policy "Authors can update their own published notes"
    on public.notes
    for update
    to authenticated
    using (
        author_id = (select auth.uid())
        and status = 'published'
    )
    with check (
        author_id = (select auth.uid())
        and status = 'published'
    );

-- Delete notes
create policy "Authors can delete their own notes"
    on public.notes
    for delete
    to authenticated
    using (author_id = (select auth.uid()));

commit;
