-- Fix ensure_employer_company() to require authenticated user
-- Prevents null company names when called from service-role context
-- Uses email prefix as fallback instead of "My Company"

CREATE OR REPLACE FUNCTION "public"."ensure_employer_company"() RETURNS "uuid"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_actor_id  uuid;
  v_company_id uuid;
  v_name       text;
  v_logo       text;
  v_email      text;
BEGIN
  -- Get the current authenticated user ID
  v_actor_id := auth.uid();

  -- Fail clearly if no authenticated user
  IF v_actor_id IS NULL THEN
    RAISE EXCEPTION 'ensure_employer_company() requires an authenticated user (auth.uid() is null). This function cannot be called from service_role context.';
  END IF;

  -- Get profile data including email for fallback
  SELECT
    p.company_name,
    p.avatar_url,
    p.email
  INTO v_name, v_logo, v_email
  FROM public.profiles p
  WHERE p.id = v_actor_id;

  -- Check if company already exists for this user
  SELECT id
  INTO v_company_id
  FROM public.companies
  WHERE created_by = v_actor_id
  ORDER BY created_at
  LIMIT 1;

  -- If no company exists, create one
  IF v_company_id IS NULL THEN
    -- Use company_name from profile, or derive from email prefix (before @)
    -- Never use "My Company" as fallback
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      IF v_email IS NOT NULL AND btrim(v_email) <> '' THEN
        -- Extract email prefix (part before @)
        v_name := split_part(v_email, '@', 1);
      ELSE
        RAISE EXCEPTION 'Cannot determine company name: profile.company_name is null and profile.email is null for user %', v_actor_id;
      END IF;
    END IF;

    -- Ensure company name is not null or empty
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      RAISE EXCEPTION 'Company name cannot be null or empty for user %', v_actor_id;
    END IF;

    INSERT INTO public.companies(name, logo_url, created_by)
    VALUES (v_name, v_logo, v_actor_id)
    RETURNING id INTO v_company_id;
  ELSE
    -- Update logo if provided
    IF v_logo IS NOT NULL AND btrim(v_logo) <> '' THEN
      UPDATE public.companies
         SET logo_url = COALESCE(logo_url, v_logo)
       WHERE id = v_company_id;
    END IF;
  END IF;

  RETURN v_company_id;
END
$$;

ALTER FUNCTION "public"."ensure_employer_company"() OWNER TO "postgres";
