
begin;

create table public.courses (
    id uuid primary key default gen_random_uuid(),

    college_id uuid not null
        references public.colleges(id)
        on delete restrict,

    name text not null
        check (btrim(name) <> ''),

    code text not null
        check (btrim(code) <> ''),

    created_at timestamptz not null default now(),

    constraint courses_college_code_unique
        unique (college_id, code)
);

-- Enable Row Level Security
alter table public.courses
    enable row level security;

-- Restrict client permissions
revoke all on table public.courses
    from public, anon, authenticated;

grant select on table public.courses
    to anon, authenticated;

-- Allow public browsing
create policy "Courses are publicly readable"
    on public.courses
    for select
    to anon, authenticated
    using (true);

commit;
