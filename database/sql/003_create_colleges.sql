
-- Start transaction
BEGIN;

-- Create colleges table
CREATE TABLE public.colleges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    university_id UUID NOT NULL,
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT colleges_university_fk
        FOREIGN KEY (university_id)
        REFERENCES public.universities(id)
        ON DELETE RESTRICT,

    CONSTRAINT colleges_name_not_empty
        CHECK (BTRIM(name) <> ''),

    CONSTRAINT colleges_university_name_unique
        UNIQUE (university_id, name)
);

-- Enable row level security
ALTER TABLE public.colleges
ENABLE ROW LEVEL SECURITY;

-- Remove existing client permissions
REVOKE ALL ON TABLE public.colleges
FROM PUBLIC, anon, authenticated;

-- Grant read-only access
GRANT SELECT ON TABLE public.colleges
TO anon, authenticated;

-- Allow users and guests to read colleges
CREATE POLICY "Anyone can read colleges"
ON public.colleges
FOR SELECT
TO anon, authenticated
USING (TRUE);

-- Commit transaction
COMMIT;