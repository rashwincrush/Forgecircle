-- Migration: Directory Advanced Filters
-- Date: 2026-06-15
-- Purpose: Extend directory search with skills, industry, and company-size filters.

-- ============================================================================
-- 1. EXTENDED SEARCH RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_directory_profiles_advanced(
  p_search text,
  p_graduation_year integer DEFAULT NULL,
  p_department text DEFAULT NULL,
  p_degree_program text DEFAULT NULL,
  p_current_job_title text DEFAULT NULL,
  p_company_name text DEFAULT NULL,
  p_location text DEFAULT NULL,
  p_skills text[] DEFAULT NULL,
  p_industry text DEFAULT NULL,
  p_limit integer DEFAULT 24,
  p_offset integer DEFAULT 0,
  p_sort_field text DEFAULT 'name',
  p_sort_dir text DEFAULT 'asc'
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
  skills text[],
  industry text,
  total_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_role       text    := public.get_user_role();
  v_is_admin   boolean := public.app_is_admin();
  v_sort_field text    := lower(coalesce(nullif(p_sort_field, ''), 'name'));
  v_sort_dir   text    := case when lower(p_sort_dir) in ('asc','desc') then lower(p_sort_dir) else 'asc' end;
  v_search     text    := nullif(trim(coalesce(p_search, '')), '');
BEGIN
  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    d.id,
    d.first_name,
    d.last_name,
    d.full_name,
    d.graduation_year,
    d.degree_program,
    d.department,
    d.current_job_title,
    d.company_name,
    d.location,
    d.location_city,
    d.location_country,
    d.avatar_url,
    d.role::text,
    d.skills,
    d.industry,
    COUNT(*) OVER () AS total_count
  FROM public.directory_profiles_base d
  WHERE
    COALESCE(d.is_deleted, false) = false
    AND COALESCE(d.is_active, true) = true
    AND COALESCE(d.show_in_directory, true) = true
    AND d.approval_status = 'approved'::public.profile_approval_status
    AND d.role <> 'employer'::public.app_role_enum
    AND COALESCE(d.privacy_level, 'public') = 'public'
    -- Text search
    AND (
      v_search IS NULL
      OR d.full_name ILIKE '%' || v_search || '%'
      OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
      OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
      OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
    )
    -- Filters
    AND (p_graduation_year IS NULL OR d.graduation_year = p_graduation_year)
    AND (p_department IS NULL OR d.department ILIKE '%' || p_department || '%')
    AND (p_degree_program IS NULL OR d.degree_program ILIKE '%' || p_degree_program || '%')
    AND (p_current_job_title IS NULL OR d.current_job_title ILIKE '%' || p_current_job_title || '%')
    AND (p_company_name IS NULL OR d.company_name ILIKE '%' || p_company_name || '%')
    AND (p_location IS NULL OR d.location ILIKE '%' || p_location || '%' OR d.location_city ILIKE '%' || p_location || '%' OR d.location_country ILIKE '%' || p_location || '%')
    -- Advanced filters
    AND (p_skills IS NULL OR d.skills && p_skills)
    AND (p_industry IS NULL OR d.industry ILIKE '%' || p_industry || '%')
  ORDER BY
    CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year END ASC,
    CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year END DESC,
    CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) END ASC,
    CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) END DESC,
    COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
  LIMIT COALESCE(p_limit, 24)
  OFFSET COALESCE(p_offset, 0);
END;
$$;

-- ============================================================================
-- 2. ADD skills AND industry TO profiles IF MISSING
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'profiles' AND column_name = 'skills'
  ) THEN
    ALTER TABLE public.profiles ADD COLUMN skills text[] DEFAULT '{}';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'profiles' AND column_name = 'industry'
  ) THEN
    ALTER TABLE public.profiles ADD COLUMN industry text;
  END IF;
END
$$;

-- ============================================================================
-- 3. INDEXES FOR PERFORMANCE
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_profiles_skills ON public.profiles USING gin(skills) WHERE skills IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_profiles_industry ON public.profiles(industry) WHERE industry IS NOT NULL;

-- ============================================================================
-- 4. GRANTS
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.get_directory_profiles_advanced(text, integer, text, text, text, text, text, text[], text, integer, integer, text, text) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_advanced(text, integer, text, text, text, text, text, text[], text, integer, integer, text, text) TO authenticated;
