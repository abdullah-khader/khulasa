
-- Start transaction
BEGIN;

-- Create a reusable timestamp function
CREATE FUNCTION private.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at := NOW();

    RETURN NEW;
END;
$$;

-- Restrict direct function execution
REVOKE ALL ON FUNCTION private.set_updated_at()
FROM PUBLIC, anon, authenticated;

-- Create the profile update trigger
CREATE TRIGGER on_profile_updated
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION private.set_updated_at();

-- Commit transaction
COMMIT;
