-- ============================================================================
-- FC-P11: Require authentication on directory RPCs (unauthenticated PII leak)
--
-- Finding: get_directory_profiles(), get_directory_profiles_advanced(), and
-- get_directory_profiles_search() are SECURITY DEFINER functions with NO
-- authentication check — only a feature-flag check. directory_enabled=true in
-- production, so ANY unauthenticated caller with the public anon API key could
-- call these RPCs directly and receive the full alumni directory (name, grad
-- year, employer, job title, location, avatar) with no login. Because the
-- functions are SECURITY DEFINER, they bypass the RLS/grant restrictions on
-- the underlying alumni_directory_public view entirely (see FC-P8).
--
-- Fix: require auth.uid() IS NOT NULL, consistent with the auth guard pattern
-- used elsewhere in this codebase (manual_eligibility_override, send_drive_bulk_message).
-- Frontend already restricts access further by role (ProtectedRoute allowRoles);
-- that role-based UX logic is unchanged here — this migration closes the
-- database-level anonymous-access hole, which is the actual security boundary.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_directory_profiles(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, achievements jsonb, total_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('directory_enabled');
  RETURN QUERY
  SELECT d.id, d.first_name, d.last_name, d.full_name, d.graduation_year,
    d.degree_program, d.department, d.current_job_title, d.company_name,
    d.location, d.location_city, d.location_country, d.avatar_url,
    d.role::text, d.achievements, COUNT(*) OVER () AS total_count
  FROM public.alumni_directory_public AS d
  ORDER BY COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
  LIMIT COALESCE(p_limit, 50) OFFSET COALESCE(p_offset, 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles_advanced(p_search text DEFAULT NULL::text, p_graduation_year integer DEFAULT NULL::integer, p_department text DEFAULT NULL::text, p_degree_program text DEFAULT NULL::text, p_company text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_is_mentor boolean DEFAULT NULL::boolean, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, achievements jsonb, is_mentor boolean, total_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT d.id, d.first_name, d.last_name, d.full_name, d.graduation_year,
    d.degree_program, d.department, d.current_job_title, d.company_name,
    d.location, d.location_city, d.location_country, d.avatar_url,
    d.role::text, d.achievements, d.is_mentor, COUNT(*) OVER () AS total_count
  FROM public.alumni_directory_public AS d
  WHERE (p_search IS NULL OR d.full_name ILIKE '%' || p_search || '%')
  AND (p_graduation_year IS NULL OR d.graduation_year = p_graduation_year)
  AND (p_department IS NULL OR d.department ILIKE '%' || p_department || '%')
  AND (p_degree_program IS NULL OR d.degree_program ILIKE '%' || p_degree_program || '%')
  AND (p_company IS NULL OR d.company_name ILIKE '%' || p_company || '%')
  AND (p_location IS NULL OR d.location ILIKE '%' || p_location || '%' OR d.location_city ILIKE '%' || p_location || '%')
  AND (p_role IS NULL OR d.role::text = p_role)
  AND (p_is_mentor IS NULL OR d.is_mentor = p_is_mentor)
  ORDER BY d.full_name ASC
  LIMIT COALESCE(p_limit, 50) OFFSET COALESCE(p_offset, 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_directory_profiles_search(p_search text DEFAULT NULL::text, p_limit integer DEFAULT NULL::integer, p_offset integer DEFAULT NULL::integer)
RETURNS TABLE(id uuid, first_name text, last_name text, full_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, location_city text, location_country text, avatar_url text, role text, achievements jsonb, total_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT d.id, d.first_name, d.last_name, d.full_name, d.graduation_year,
    d.degree_program, d.department, d.current_job_title, d.company_name,
    d.location, d.location_city, d.location_country, d.avatar_url,
    d.role::text, d.achievements, COUNT(*) OVER () AS total_count
  FROM public.alumni_directory_public AS d
  WHERE p_search IS NULL
    OR d.full_name ILIKE '%' || p_search || '%'
  ORDER BY d.full_name ASC
  LIMIT COALESCE(p_limit, 50) OFFSET COALESCE(p_offset, 0);
END;
$function$;

-- Revoke anon EXECUTE now that the functions enforce authentication anyway
-- (belt-and-suspenders; anon calls will fail the auth check, but no anon route needs them)
REVOKE EXECUTE ON FUNCTION public.get_directory_profiles(integer, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_directory_profiles_advanced(text, integer, text, text, text, text, text, boolean, integer, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_directory_profiles_search(text, integer, integer) FROM anon;
