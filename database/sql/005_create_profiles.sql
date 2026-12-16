
-- Start transaction
BEGIN;

-- Add a unique constraint for the composite foreign key
ALTER TABLE public.colleges
ADD CONSTRAINT colleges_university_id_unique
    UNIQUE (university_id, id);

-- Create profiles table
CREATE TABLE public.profiles (
    id UUID PRIMARY KEY,
    full_name TEXT NOT NULL,
    avatar_url TEXT,
    university_id UUID,
    college_id UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT profiles_user_fk
        FOREIGN KEY (id)
        REFERENCES auth.users(id)
        ON DELETE CASCADE,

    CONSTRAINT profiles_university_fk
        FOREIGN KEY (university_id)
        REFERENCES public.universities(id)
        ON DELETE RESTRICT,

    CONSTRAINT profiles_college_fk
        FOREIGN KEY (university_id, college_id)
        REFERENCES public.colleges(university_id, id)
        ON DELETE RESTRICT,

    CONSTRAINT profiles_name_not_empty
        CHECK (BTRIM(full_name) <> ''),

    CONSTRAINT profiles_college_requires_university
        CHECK (
            college_id IS NULL
            OR university_id IS NOT NULL
        )
);

-- Enable row level security
ALTER TABLE public.profiles
ENABLE ROW LEVEL SECURITY;

-- Remove existing client permissions
REVOKE ALL ON TABLE public.profiles
FROM PUBLIC, anon, authenticated;

-- Commit transaction
COMMIT;
