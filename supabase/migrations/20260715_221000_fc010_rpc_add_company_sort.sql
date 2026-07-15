-- FC-010 Fix: Add company sort support to get_directory_profiles_secure RPC
-- Date: 2026-07-15
--
-- Previously company sort was client-side only (within current page of 24 rows).
-- Now the RPC supports p_sort_field='company' for server-side sorting across
-- the full dataset. NULL/empty company names always sort last (both asc and desc)
-- using a boolean is-null flag as primary sort key, then company name alphabetical.
--
-- Applied via Supabase MCP on 2026-07-15. This file is the local tracking copy.

CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text,
  p_limit integer,
  p_offset integer,
  p_sort_field text,
  p_sort_dir text
)
RETURNS TABLE(
  id uuid, first_name text, last_name text, full_name text,
  graduation_year integer, degree_program text, department text,
  current_job_title text, company_name text, location text,
  location_city text, location_country text, avatar_url text,
  role text, approval_status text, is_active boolean, is_deleted boolean,
  show_in_directory boolean, total_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role       text    := public.get_user_role();
  v_is_admin   boolean := public.app_is_admin();
  v_sort_field text    := lower(coalesce(nullif(p_sort_field, ''), 'name'));
  v_sort_dir   text    := case
                             when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir)
                             else 'asc'
                           end;
  v_search     text    := nullif(trim(coalesce(p_search, '')), '');
BEGIN
  PERFORM public.require_feature_flag('directory_enabled');

  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
    SELECT
      d.id, d.first_name, d.last_name, d.full_name, d.graduation_year,
      d.degree_program, d.department, d.current_job_title, d.company_name,
      d.location, d.location_city, d.location_country, d.avatar_url,
      d.role::text, d.approval_status::text, d.is_active, d.is_deleted,
      d.show_in_directory, COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_base AS d
    WHERE
      COALESCE(d.is_deleted, false) = false
      AND COALESCE(d.is_active, true) = true
      AND (
        v_search IS NULL
        OR d.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(d.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      -- Company sort: NULLs always last, then alphabetical (FC-010 fix)
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'asc' THEN (CASE WHEN COALESCE(NULLIF(trim(d.company_name), ''), '') = '' THEN 1 ELSE 0 END) END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.company_name), ''), '') END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'desc' THEN (CASE WHEN COALESCE(NULLIF(trim(d.company_name), ''), '') = '' THEN 1 ELSE 0 END) END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.company_name), ''), '') END DESC,
      -- Graduation year sort
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      -- Name sort (default)
      CASE WHEN v_sort_field NOT IN ('graduation_year', 'company') AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field NOT IN ('graduation_year', 'company') AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      -- Tiebreaker
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  ELSE
    RETURN QUERY
    SELECT
      d.id, d.first_name, d.last_name, d.full_name, d.graduation_year,
      d.degree_program, d.department, d.current_job_title, d.company_name,
      d.location, d.location_city, d.location_country, d.avatar_url,
      d.role::text, NULL::text AS approval_status, NULL::boolean AS is_active,
      NULL::boolean AS is_deleted, NULL::boolean AS show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_public AS d
    WHERE
      (
        v_search IS NULL
        OR d.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(d.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      -- Company sort: NULLs always last, then alphabetical (FC-010 fix)
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'asc' THEN (CASE WHEN COALESCE(NULLIF(trim(d.company_name), ''), '') = '' THEN 1 ELSE 0 END) END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.company_name), ''), '') END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'desc' THEN (CASE WHEN COALESCE(NULLIF(trim(d.company_name), ''), '') = '' THEN 1 ELSE 0 END) END ASC,
      CASE WHEN v_sort_field = 'company' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.company_name), ''), '') END DESC,
      -- Graduation year sort
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      -- Name sort (default)
      CASE WHEN v_sort_field NOT IN ('graduation_year', 'company') AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field NOT IN ('graduation_year', 'company') AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      -- Tiebreaker
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  END IF;
END;
$function$;
