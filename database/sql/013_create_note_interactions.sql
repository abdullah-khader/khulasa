
begin;

-- ==========================================
-- Ratings
-- ==========================================

create table public.note_ratings (
    note_id uuid not null
        references public.notes(id)
        on delete cascade,

    user_id uuid not null default auth.uid()
        references public.profiles(id)
        on delete cascade,

    score smallint not null
        check (score between 1 and 5),

    created_at timestamptz not null default now(),

    primary key (note_id, user_id)
);

create index note_ratings_user_id_idx
    on public.note_ratings (user_id);

alter table public.note_ratings
    enable row level security;

revoke all on table public.note_ratings
    from public, anon, authenticated;

grant select, delete
    on public.note_ratings to authenticated;

grant insert (note_id, user_id, score)
    on public.note_ratings to authenticated;

grant update (score)
    on public.note_ratings to authenticated;

create policy "Students can read their own ratings"
    on public.note_ratings
    for select
    to authenticated
    using (user_id = (select auth.uid()));

create policy "Students can create their own ratings"
    on public.note_ratings
    for insert
    to authenticated
    with check (
        user_id = (select auth.uid())
        and exists (
            select 1
            from public.notes n
            where n.id = note_id
              and n.status = 'published'
        )
    );

create policy "Students can update their own ratings"
    on public.note_ratings
    for update
    to authenticated
    using (user_id = (select auth.uid()))
    with check (
        user_id = (select auth.uid())
        and exists (
            select 1
            from public.notes n
            where n.id = note_id
              and n.status = 'published'
        )
    );

create policy "Students can delete their own ratings"
    on public.note_ratings
    for delete
    to authenticated
    using (user_id = (select auth.uid()));


-- ==========================================
-- Comments
-- ==========================================

create table public.note_comments (
    id uuid primary key default gen_random_uuid(),

    note_id uuid not null
        references public.notes(id)
        on delete cascade,

    user_id uuid not null default auth.uid()
        references public.profiles(id)
        on delete cascade,

    content text not null
        check (
            char_length(btrim(content))
            between 1 and 500
        ),

    created_at timestamptz not null default now()
);

create index note_comments_note_id_idx
    on public.note_comments (note_id, created_at);

create index note_comments_user_id_idx
    on public.note_comments (user_id);

alter table public.note_comments
    enable row level security;

revoke all on table public.note_comments
    from public, anon, authenticated;

grant select
    on public.note_comments to anon, authenticated;

grant insert (note_id, user_id, content)
    on public.note_comments to authenticated;

grant delete
    on public.note_comments to authenticated;

create policy "Published note comments are readable"
    on public.note_comments
    for select
    to anon, authenticated
    using (
        exists (
            select 1
            from public.notes n
            where n.id = note_id
              and n.status = 'published'
        )
    );

create policy "Students can read their own comments"
    on public.note_comments
    for select
    to authenticated
    using (user_id = (select auth.uid()));

create policy "Students can create their own comments"
    on public.note_comments
    for insert
    to authenticated
    with check (
        user_id = (select auth.uid())
        and exists (
            select 1
            from public.notes n
            where n.id = note_id
              and n.status = 'published'
        )
    );

create policy "Students can delete their own comments"
    on public.note_comments
    for delete
    to authenticated
    using (user_id = (select auth.uid()));


-- ==========================================
-- Favorites
-- ==========================================

create table public.note_favorites (
    user_id uuid not null default auth.uid()
        references public.profiles(id)
        on delete cascade,

    note_id uuid not null
        references public.notes(id)
        on delete cascade,

    created_at timestamptz not null default now(),

    primary key (user_id, note_id)
);

create index note_favorites_note_id_idx
    on public.note_favorites (note_id);

alter table public.note_favorites
    enable row level security;

revoke all on table public.note_favorites
    from public, anon, authenticated;

grant select, delete
    on public.note_favorites to authenticated;

grant insert (user_id, note_id)
    on public.note_favorites to authenticated;

create policy "Students can read their own favorites"
    on public.note_favorites
    for select
    to authenticated
    using (user_id = (select auth.uid()));

create policy "Students can add their own favorites"
    on public.note_favorites
    for insert
    to authenticated
    with check (
        user_id = (select auth.uid())
        and exists (
            select 1
            from public.notes n
            where n.id = note_id
              and n.status = 'published'
        )
    );

create policy "Students can remove their own favorites"
    on public.note_favorites
    for delete
    to authenticated
    using (user_id = (select auth.uid()));


-- ==========================================
-- Published notes with rating statistics
-- ==========================================

create view public.published_notes_with_ratings
with (
    security_invoker = false,
    security_barrier = true
)
as
select
    n.id,
    n.course_id,
    n.author_id,
    n.title,
    n.description,
    n.file_path,
    n.file_type,
    n.created_at,
    coalesce(avg(r.score), 0)::double precision
        as average_rating,
    count(r.user_id) as rating_count
from public.notes n
left join public.note_ratings r
    on r.note_id = n.id
where n.status = 'published'
group by n.id;

revoke all on public.published_notes_with_ratings
    from public, anon, authenticated;

grant select on public.published_notes_with_ratings
    to anon, authenticated;

commit;
