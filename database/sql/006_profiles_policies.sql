
-- Start transaction
BEGIN;

-- Grant read access to authenticated users
GRANT SELECT ON TABLE public.profiles
TO authenticated;

-- Grant update access to specific columns
GRANT UPDATE (
    full_name,
    avatar_url,
    university_id,
    college_id
)
ON TABLE public.profiles
TO authenticated;

-- Allow users to read their own profile
CREATE POLICY "Users can read own profile"
ON public.profiles
FOR SELECT
TO authenticated
USING ((SELECT auth.uid()) = id);

-- Allow users to update their own profile
CREATE POLICY "Users can update own profile"
ON public.profiles
FOR UPDATE
TO authenticated
USING ((SELECT auth.uid()) = id)
WITH CHECK ((SELECT auth.uid()) = id);

-- Commit transaction
COMMIT;
