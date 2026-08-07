-- P1-1 Server-side directory filters
-- Replaces the old get_directory_profiles_secure overloads with a single
-- 11-argument function that supports batch years, locations, departments,
-- degrees, mentors-only, and connection-state filters server-side.

DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer);
DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer, text, text);

CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text,
  p_limit integer,
  p_offset integer,
  p_sort_field text DEFAULT 'name',
  p_sort_dir text DEFAULT 'asc',
  p_batch_years integer[] DEFAULT NULL,
  p_locations text[] DEFAULT NULL,
  p_departments text[] DEFAULT NULL,
  p_degrees text[] DEFAULT NULL,
  p_mentors_only boolean DEFAULT false,
  p_connection_state text DEFAULT NULL
)
RETURNS TABLE(
  id uuid,
  first_name text,
  last_name text,
  full_name text,
  graduation_year integer,
  degree_program text,
  department text,
  current_job_title text,
  company_name text,
  location text,
  location_city text,
  location_country text,
  avatar_url text,
  role text,
  approval_status text,
  is_active boolean,
  is_deleted boolean,
  show_in_directory boolean,
  total_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_role       text    := public.get_user_role();
  v_is_admin   boolean := public.app_is_admin();
  v_sort_field text    := lower(coalesce(nullif(p_sort_field, ''), 'name'));
  v_sort_dir   text    := case when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir) else 'asc' end;
  v_search     text    := nullif(trim(coalesce(p_search, '')), '');
  v_tenant     uuid    := public.current_tenant_id();
  v_years      int[]   := coalesce(p_batch_years, '{}'::int[]);
  v_locs       text[]  := coalesce(p_locations, '{}'::text[]);
  v_depts      text[]  := coalesce(p_departments, '{}'::text[]);
  v_degs       text[]  := coalesce(p_degrees, '{}'::text[]);
  v_mentors    boolean := coalesce(p_mentors_only, false);
  v_conn       text    := nullif(lower(trim(p_connection_state)), '');
BEGIN
  PERFORM public.require_feature_flag('directory_enabled');

  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
    SELECT
      d.id, d.first_name, d.last_name, d.full_name, d.graduation_year, d.degree_program, d.department,
      d.current_job_title, d.company_name, d.location, d.location_city, d.location_country, d.avatar_url,
      d.role::text, d.approval_status::text, d.is_active, d.is_deleted, d.show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_base AS d
    LEFT JOIN LATERAL (
      SELECT v.status, v.pending_side
      FROM public.v_directory_connection_states v
      WHERE v.other_user_id = d.id
      ORDER BY v.edge_ts DESC
      LIMIT 1
    ) rel ON true
    LEFT JOIN public.mentors m ON m.user_id = d.id
      AND m.status = 'approved'
      AND m.tenant_id = v_tenant
    WHERE
      EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = d.id AND p.tenant_id = v_tenant)
      AND COALESCE(d.is_deleted, false) = false
      AND COALESCE(d.is_active, true) = true
      AND (v_years = '{}'::int[] OR d.batch_year = ANY(v_years) OR d.graduation_year = ANY(v_years))
      AND (
        v_locs = '{}'::text[]
        OR concat_ws(' ', d.location, d.location_city, d.location_country) ILIKE ANY(
          SELECT '%' || regexp_replace(v, '[^a-zA-Z0-9]', '%', 'g') || '%'
          FROM unnest(v_locs) v
        )
      )
      AND (
        v_depts = '{}'::text[]
        OR d.department ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_depts) v)
      )
      AND (
        v_degs = '{}'::text[]
        OR d.degree_program ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_degs) v)
        OR d.degree ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_degs) v)
      )
      AND (NOT v_mentors OR m.user_id IS NOT NULL)
      AND (
        v_conn IS NULL
        OR (v_conn = 'connected' AND rel.status IN ('accepted', 'connected'))
        OR (v_conn = 'open' AND rel.status IS NULL)
        OR (v_conn = 'incoming' AND rel.status = 'pending' AND rel.pending_side = 'recipient')
        OR (v_conn = 'sent' AND rel.status = 'pending' AND rel.pending_side = 'requester')
      )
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
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  ELSE
    RETURN QUERY
    SELECT
      d.id, d.first_name, d.last_name, d.full_name, d.graduation_year, d.degree_program, d.department,
      d.current_job_title, d.company_name, d.location, d.location_city, d.location_country, d.avatar_url,
      d.role::text, NULL::text AS approval_status, NULL::boolean AS is_active, NULL::boolean AS is_deleted, NULL::boolean AS show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_public AS d
    LEFT JOIN LATERAL (
      SELECT v.status, v.pending_side
      FROM public.v_directory_connection_states v
      WHERE v.other_user_id = d.id
      ORDER BY v.edge_ts DESC
      LIMIT 1
    ) rel ON true
    LEFT JOIN public.mentors m ON m.user_id = d.id
      AND m.status = 'approved'
      AND m.tenant_id = v_tenant
    WHERE
      (v_years = '{}'::int[] OR d.batch_year = ANY(v_years) OR d.graduation_year = ANY(v_years))
      AND (
        v_locs = '{}'::text[]
        OR concat_ws(' ', d.location, d.location_city, d.location_country) ILIKE ANY(
          SELECT '%' || regexp_replace(v, '[^a-zA-Z0-9]', '%', 'g') || '%'
          FROM unnest(v_locs) v
        )
      )
      AND (
        v_depts = '{}'::text[]
        OR d.department ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_depts) v)
      )
      AND (
        v_degs = '{}'::text[]
        OR d.degree_program ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_degs) v)
        OR d.degree_code ILIKE ANY(SELECT '%' || v || '%' FROM unnest(v_degs) v)
      )
      AND (NOT v_mentors OR m.user_id IS NOT NULL)
      AND (
        v_conn IS NULL
        OR (v_conn = 'connected' AND rel.status IN ('accepted', 'connected'))
        OR (v_conn = 'open' AND rel.status IS NULL)
        OR (v_conn = 'incoming' AND rel.status = 'pending' AND rel.pending_side = 'recipient')
        OR (v_conn = 'sent' AND rel.status = 'pending' AND rel.pending_side = 'requester')
      )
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
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  END IF;
END;
$function$;
