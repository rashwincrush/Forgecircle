-- Local compatibility patch for CIRCLE-17 Alumni Directory
-- Creates missing profile_connections table, alumni_directory_public view,
-- and get_directory_profiles / get_directory_profiles_search RPCs.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- profile_connections table (used by useConnections.js)
CREATE TABLE IF NOT EXISTS public.profile_connections (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    requester_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    recipient_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','rejected','blocked')),
    requested_at timestamptz NOT NULL DEFAULT now(),
    responded_at timestamptz,
    tenant_id uuid,
    UNIQUE (requester_id, recipient_id)
);

ALTER TABLE public.profile_connections ENABLE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_profile_connections_requester ON public.profile_connections(requester_id);
CREATE INDEX IF NOT EXISTS idx_profile_connections_recipient ON public.profile_connections(recipient_id);
CREATE INDEX IF NOT EXISTS idx_profile_connections_tenant ON public.profile_connections(tenant_id);

DROP POLICY IF EXISTS "tenant_scoped_select" ON public.profile_connections;
DROP POLICY IF EXISTS "tenant_scoped_insert" ON public.profile_connections;
DROP POLICY IF EXISTS "tenant_scoped_update" ON public.profile_connections;
DROP POLICY IF EXISTS "tenant_scoped_delete" ON public.profile_connections;

CREATE POLICY "tenant_scoped_select" ON public.profile_connections
    FOR ALL USING (tenant_id = (SELECT current_tenant_id()));

-- alumni_directory_public view (used by useDirectory fallback)
-- ensure achievements column exists
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS achievements jsonb DEFAULT '[]'::jsonb;

DROP VIEW IF EXISTS public.alumni_directory_public;
CREATE VIEW public.alumni_directory_public AS
SELECT
    id,
    full_name,
    avatar_url,
    degree_program,
    graduation_year,
    current_job_title,
    company_name,
    location,
    location AS location_city,
    NULL::text AS location_country,
    COALESCE(achievements, '[]'::jsonb) AS achievements
FROM public.profiles
WHERE is_active = true
  AND is_deleted = false
  AND show_in_directory = true
  AND searchable_in_directory = true;

GRANT SELECT ON public.alumni_directory_public TO authenticated;
GRANT SELECT ON public.alumni_directory_public TO anon;

-- get_directory_profiles RPC
DROP FUNCTION IF EXISTS public.get_directory_profiles();
CREATE OR REPLACE FUNCTION public.get_directory_profiles()
RETURNS TABLE (
    id uuid,
    full_name text,
    first_name text,
    last_name text,
    avatar_url text,
    degree_program text,
    graduation_year integer,
    current_job_title text,
    company_name text,
    location text,
    location_city text,
    location_country text,
    achievements jsonb,
    is_available_for_mentorship boolean,
    email text
) SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT
        p.id,
        p.full_name,
        p.first_name,
        p.last_name,
        p.avatar_url,
        p.degree_program,
        p.graduation_year::integer,
        p.current_job_title,
        p.company_name,
        p.location,
        p.location AS location_city,
        NULL::text AS location_country,
        NULL::jsonb AS achievements,
        p.is_available_for_mentorship,
        p.email
    FROM public.profiles p
    WHERE p.is_active = true
      AND p.is_deleted = false
      AND p.show_in_directory = true
      AND p.searchable_in_directory = true
      AND p.tenant_id = (SELECT current_tenant_id());
END;
$$ LANGUAGE plpgsql;

-- get_directory_profiles_search RPC
DROP FUNCTION IF EXISTS public.get_directory_profiles_search(text, integer, integer);
CREATE OR REPLACE FUNCTION public.get_directory_profiles_search(
    p_search text DEFAULT NULL,
    p_limit integer DEFAULT NULL,
    p_offset integer DEFAULT NULL
)
RETURNS TABLE (
    id uuid,
    full_name text,
    first_name text,
    last_name text,
    avatar_url text,
    degree_program text,
    graduation_year integer,
    current_job_title text,
    company_name text,
    location text,
    location_city text,
    location_country text,
    achievements jsonb,
    is_available_for_mentorship boolean,
    email text
) SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT
        p.id,
        p.full_name,
        p.first_name,
        p.last_name,
        p.avatar_url,
        p.degree_program,
        p.graduation_year::integer,
        p.current_job_title,
        p.company_name,
        p.location,
        p.location AS location_city,
        NULL::text AS location_country,
        NULL::jsonb AS achievements,
        p.is_available_for_mentorship,
        p.email
    FROM public.profiles p
    WHERE p.is_active = true
      AND p.is_deleted = false
      AND p.show_in_directory = true
      AND p.searchable_in_directory = true
      AND p.tenant_id = (SELECT current_tenant_id())
      AND (
          p_search IS NULL OR p_search = '' OR
          p.full_name ILIKE '%' || p_search || '%' OR
          p.degree_program ILIKE '%' || p_search || '%' OR
          p.current_job_title ILIKE '%' || p_search || '%' OR
          p.company_name ILIKE '%' || p_search || '%' OR
          p.location ILIKE '%' || p_search || '%'
      )
    ORDER BY p.full_name
    LIMIT COALESCE(p_limit, 1000) OFFSET COALESCE(p_offset, 0);
END;
$$ LANGUAGE plpgsql;

-- revoke anon and grant authenticated
REVOKE ALL ON FUNCTION public.get_directory_profiles() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_directory_profiles() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles() TO authenticated;

REVOKE ALL ON FUNCTION public.get_directory_profiles_search(text, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_directory_profiles_search(text, integer, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_search(text, integer, integer) TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.profile_connections TO authenticated;
REVOKE ALL ON public.profile_connections FROM anon;

COMMIT;
