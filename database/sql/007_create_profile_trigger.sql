-- Start transaction
BEGIN;

-- Create a private schema for internal functions
CREATE SCHEMA IF NOT EXISTS private;

-- Create a function to handle new users
CREATE FUNCTION private.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    profile_name TEXT;
BEGIN
    -- Validate full name metadata type
    IF jsonb_typeof(NEW.raw_user_meta_data -> 'full_name')
        IS DISTINCT FROM 'string' THEN
        RAISE EXCEPTION 'Full name is required';
    END IF;

    -- Extract and trim the full name
    profile_name := BTRIM(
        NEW.raw_user_meta_data ->> 'full_name'
    );

    -- Reject empty names
    IF profile_name = '' THEN
        RAISE EXCEPTION 'Full name cannot be empty';
    END IF;

    -- Create the user profile
    INSERT INTO public.profiles (
        id,
        full_name
    )
    VALUES (
        NEW.id,
        profile_name
    );

    RETURN NEW;
END;
$$;

-- Restrict direct function execution
REVOKE ALL ON FUNCTION private.handle_new_user()
FROM PUBLIC, anon, authenticated;

-- Create the authentication trigger
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION private.handle_new_user();

-- Commit transaction
COMMIT;
