
-- Start transaction
BEGIN;

-- Create universities table
CREATE TABLE public.universities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT universities_name_not_empty
        CHECK (BTRIM(name) <> '')
);

-- Enable row level security
ALTER TABLE public.universities
ENABLE ROW LEVEL SECURITY;

-- Remove existing client permissions
REVOKE ALL ON TABLE public.universities
FROM PUBLIC, anon, authenticated;

-- Grant read-only access
GRANT SELECT ON TABLE public.universities
TO anon, authenticated;

-- Allow users and guests to read universities
CREATE POLICY "Anyone can read universities"
ON public.universities
FOR SELECT
TO anon, authenticated
USING (TRUE);

-- Commit transaction
COMMIT;
