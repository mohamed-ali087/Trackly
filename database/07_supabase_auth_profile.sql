-- ============================================================================
-- 07_supabase_auth_profile.sql
-- Creates public profile rows from Supabase Auth and provides secure account
-- and username-login helpers.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_username TEXT;
  v_first_name TEXT;
  v_second_name TEXT;
  v_dob DATE;
  v_phone TEXT;
BEGIN
  v_username := COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1));
  v_first_name := COALESCE(NULLIF(NEW.raw_user_meta_data->>'first_name', ''), 'Trackly');
  v_second_name := COALESCE(NULLIF(NEW.raw_user_meta_data->>'second_name', ''), 'User');
  v_dob := COALESCE(
    NULLIF(NEW.raw_user_meta_data->>'dob', '')::DATE,
    DATE '2000-01-01'
  );
  v_phone := NULLIF(NEW.raw_user_meta_data->>'phone', '');

  INSERT INTO public.users (
    user_id, username, email, first_name, second_name, dob,
    is_working, dependents_count, currency_code
  )
  VALUES (
    NEW.id, v_username, NEW.email, v_first_name, v_second_name, v_dob,
    TRUE, 0, 'EGP'
  )
  ON CONFLICT (user_id) DO UPDATE SET
    email = EXCLUDED.email,
    username = CASE
      WHEN users.username IS NULL THEN EXCLUDED.username
      ELSE users.username
    END;

  IF v_phone IS NOT NULL THEN
    INSERT INTO public.user_phones (
      user_id, phone_number, label, is_primary
    )
    VALUES (NEW.id, v_phone, 'Personal', TRUE)
    ON CONFLICT (user_id, phone_number) DO UPDATE
      SET is_primary = TRUE;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

CREATE OR REPLACE FUNCTION public.get_email_for_login(requested_username TEXT)
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT email
  FROM public.users
  WHERE username = requested_username
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public.get_email_for_login(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_email_for_login(TEXT) TO anon, authenticated;

CREATE OR REPLACE FUNCTION public.delete_current_account()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  DELETE FROM auth.users WHERE id = auth.uid();
END;
$$;

REVOKE ALL ON FUNCTION public.delete_current_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.delete_current_account() TO authenticated;
