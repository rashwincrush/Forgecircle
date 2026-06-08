-- ============================================================================
-- P0 CLOSEOUT: 5 Corrective Fixes ROLLBACK
-- Description: Restore original function definitions and grants
--              WARNING: This restores privacy leaks and missing rate limits.
--              Only use if the patched functions cause workflow breakage.
-- Risk: HIGH -- Restores data leakage vulnerabilities
-- Approval Required: YES -- Human approval required
-- ============================================================================

begin;

-- ============================================================================
-- ROLLBACK 1: get_directory_profiles(p_limit integer, p_offset integer)
-- Restore original: no privacy filters (employer block only)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_directory_profiles(
  p_limit integer,
  p_offset integer
)
RETURNS SETOF public.directory_profiles_base
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT *
  FROM public.directory_profiles_base
  WHERE
    -- block employers here
    (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
  OFFSET p_offset
  LIMIT p_limit;
$$;

-- ============================================================================
-- ROLLBACK 2: get_directory_profile(p_id uuid)
-- Restore original: missing approval_status and is_active filters
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE(
  id uuid, first_name text, last_name text, graduation_year integer,
  degree_program text, department text, current_job_title text,
  company_name text, location text, avatar_url text, is_employer boolean
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  select p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') as is_employer
  from public.profiles p
  where p.id = p_id
    and coalesce(p.is_deleted,false) = false
    and coalesce(p.show_in_directory,true) = true;
$$;

-- ============================================================================
-- ROLLBACK 3: registration_check_identity(p_email text, p_phone text)
-- Restore original: no rate limiting, direct boolean response
-- ============================================================================

-- Drop the rate limit table (optional -- data is not sensitive)
-- DROP TABLE IF EXISTS public.registration_rate_limits;

CREATE OR REPLACE FUNCTION public.registration_check_identity(
  p_email text,
  p_phone text
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_email_lower text := lower(coalesce(p_email, ''));
  v_phone       text := nullif(trim(coalesce(p_phone, '')), '');
  v_email_taken boolean := false;
  v_phone_taken boolean := false;
BEGIN
  IF v_email_lower <> '' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND lower(email) = v_email_lower
    ) INTO v_email_taken;
  END IF;

  IF v_phone IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND phone = v_phone
    ) INTO v_phone_taken;
  END IF;

  RETURN jsonb_build_object(
    'email_taken', v_email_taken,
    'phone_taken', v_phone_taken
  );
END;
$$;

-- ============================================================================
-- ROLLBACK 4: get_group_poll_option_counts(p_group_id uuid)
-- Restore original: PUBLIC execute grant
-- ============================================================================

GRANT EXECUTE ON FUNCTION public.get_group_poll_option_counts(p_group_id uuid) TO PUBLIC;

-- ============================================================================
-- ROLLBACK 5: list_group_members(p_group_id uuid)
-- Restore original: no private-group guard, PUBLIC execute grant
-- ============================================================================

CREATE OR REPLACE FUNCTION public.list_group_members(p_group_id uuid)
RETURNS TABLE(
  user_id uuid,
  full_name text,
  avatar_url text,
  headline text,
  role text,
  joined_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Not authenticated' using errcode='42501';
  end if;

  if not (is_member_of_group(p_group_id, v_caller) or is_group_admin(p_group_id, v_caller) or is_platform_admin(v_caller)) then
    raise exception 'Not authorized to view members' using errcode='42501';
  end if;

  return query
  select gm.user_id,
         p.full_name,
         p.avatar_url,
         p.headline,
         gm.role,
         gm.created_at as joined_at
  from public.group_members gm
  join public.profiles p on p.id = gm.user_id
  where gm.group_id = p_group_id
  order by gm.created_at desc;
end;
$$;

GRANT EXECUTE ON FUNCTION public.list_group_members(p_group_id uuid) TO PUBLIC;

commit;
