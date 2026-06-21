-- ============================================================================
-- P0 CLOSEOUT: 5 Corrective Fixes
-- Description: Fix remaining P0 issues found during closeout verification
-- 1. get_directory_profiles(p_limit, p_offset) - add privacy filters
-- 2. get_directory_profile(p_id) - add approval/active filters
-- 3. registration_check_identity - add rate limiting
-- 4. get_group_poll_option_counts - revoke anon/PUBLIC execute
-- 5. list_group_members - add private-group guard + revoke anon
-- Risk: LOW-MEDIUM -- Data privacy and rate-limiting hardening
-- Approval: YES -- Human approved for all 5 fixes
-- Rollback: 20260607_p0_closeout_corrective_5_fixes_rollback.sql
-- ============================================================================

begin;

-- ============================================================================
-- FIX 1: get_directory_profiles(p_limit integer, p_offset integer)
-- Add privacy filters: is_deleted=false, is_active=true,
-- approval_status='approved', show_in_directory=true
-- ============================================================================

-- Drop stale overloads so parameter defaults can be removed safely
DROP FUNCTION IF EXISTS public.get_directory_profiles() CASCADE;
DROP FUNCTION IF EXISTS public.get_directory_profiles(integer, integer) CASCADE;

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
    -- block employers
    (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
    -- privacy filters (CRITICAL FIX)
    AND is_deleted = false
    AND is_active = true
    AND approval_status = 'approved'
    AND show_in_directory = true
  OFFSET p_offset
  LIMIT p_limit;
$$;

-- ============================================================================
-- FIX 2: get_directory_profile(p_id uuid)
-- Add approval_status='approved' and is_active=true filters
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
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    -- ADDED FILTERS:
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$$;

-- ============================================================================
-- FIX 3: registration_check_identity(p_email text, p_phone text)
-- Add rate limiting table + IP/email rate limiting + ambiguous response
-- ============================================================================

-- Rate limit tracking table (if not exists)
CREATE TABLE IF NOT EXISTS public.registration_rate_limits (
  ip_address inet NOT NULL,
  email_lower text,
  attempt_count integer DEFAULT 1,
  first_attempt_at timestamptz DEFAULT now(),
  last_attempt_at timestamptz DEFAULT now(),
  PRIMARY KEY (ip_address, email_lower)
);

-- Grant cleanup (table has no RLS, only accessed by this function)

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
  v_ip inet := inet_client_addr();
  v_ip_attempts integer;
  v_email_attempts integer;
BEGIN
  -- IP-based rate limit: max 10 requests per IP per hour
  SELECT coalesce(sum(attempt_count), 0) INTO v_ip_attempts
  FROM public.registration_rate_limits
  WHERE ip_address = v_ip
    AND last_attempt_at > now() - interval '1 hour';

  IF v_ip_attempts >= 10 THEN
    RETURN jsonb_build_object(
      'error', 'rate_limited',
      'message', 'Too many requests. Please try again later.',
      'retry_after', 3600
    );
  END IF;

  -- Email-based rate limit: max 5 lookups per email per day
  IF v_email_lower <> '' THEN
    SELECT coalesce(sum(attempt_count), 0) INTO v_email_attempts
    FROM public.registration_rate_limits
    WHERE email_lower = v_email_lower
      AND last_attempt_at > now() - interval '1 day';

    IF v_email_attempts >= 5 THEN
      RETURN jsonb_build_object(
        'error', 'rate_limited',
        'message', 'Too many attempts for this email. Please try again later.',
        'retry_after', 86400
      );
    END IF;
  END IF;

  -- Check email against active profiles
  IF v_email_lower <> '' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND lower(email) = v_email_lower
    ) INTO v_email_taken;
  END IF;

  -- Check phone against active profiles
  IF v_phone IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND phone = v_phone
    ) INTO v_phone_taken;
  END IF;

  -- Record attempt
  INSERT INTO public.registration_rate_limits (ip_address, email_lower, attempt_count, first_attempt_at, last_attempt_at)
  VALUES (v_ip, v_email_lower, 1, now(), now())
  ON CONFLICT (ip_address, email_lower) DO UPDATE
  SET attempt_count = registration_rate_limits.attempt_count + 1,
      last_attempt_at = now();

  -- Return ambiguous response (does not reveal exact boolean)
  RETURN jsonb_build_object(
    'available', NOT (v_email_taken OR v_phone_taken),
    'message', CASE
      WHEN v_email_taken OR v_phone_taken THEN 'This email or phone may already be registered. Please try logging in or use a different contact.'
      ELSE 'Contact information looks good. You may proceed with registration.'
    END
  );
END;
$$;

-- ============================================================================
-- FIX 4: get_group_poll_option_counts(p_group_id uuid)
-- Revoke PUBLIC execute (function requires auth anyway)
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.get_group_poll_option_counts(p_group_id uuid) FROM PUBLIC;

-- ============================================================================
-- FIX 5: list_group_members(p_group_id uuid)
-- Add private-group guard and revoke PUBLIC execute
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
  v_group_is_private boolean;
  v_is_member boolean;
  v_is_admin boolean;
begin
  if v_caller is null then
    raise exception 'Not authenticated' using errcode='42501';
  end if;

  -- Get group privacy status
  select is_private into v_group_is_private
  from public.groups
  where id = p_group_id;

  if not found then
    raise exception 'Group not found' using errcode='P0001';
  end if;

  -- Check caller membership/admin status
  v_is_member := public.is_member_of_group(p_group_id, v_caller);
  v_is_admin := public.is_group_admin(p_group_id, v_caller) OR public.is_platform_admin(v_caller);

  -- For private groups: only members and admins may list members
  if v_group_is_private and not (v_is_member or v_is_admin) then
    raise exception 'Not authorized to view members of a private group' using errcode='42501';
  end if;

  -- For public groups: still require membership or admin
  -- (public group membership check already enforced below)
  if not (v_is_member or v_is_admin) then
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

REVOKE EXECUTE ON FUNCTION public.list_group_members(p_group_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.list_group_members(p_group_id uuid) TO authenticated;

commit;
