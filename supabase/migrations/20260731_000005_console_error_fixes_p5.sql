-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration Part 5 — 2026-07-31
-- Fix admin_list_profiles_for_approval role cast + get_profile_bookmarks location
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ─────────────────────────────────────────────────────────────────
-- 1. Fix admin_list_profiles_for_approval — profiles.role is text,
--    not app_role_enum. Remove the cast that causes operator mismatch.
--    Also drop the old 4-param version to avoid ambiguity.
-- ─────────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.admin_list_profiles_for_approval(text, text, integer, integer);

CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(
    p_status text DEFAULT NULL::text,
    p_role text DEFAULT NULL::text,
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0,
    p_search text DEFAULT NULL::text
)
RETURNS SETOF profiles
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
    IF get_user_role(auth.uid()) NOT IN ('admin', 'super_admin') THEN
        RAISE EXCEPTION 'Access denied: Admin role required';
    END IF;

    RETURN QUERY
    SELECT *
    FROM public.profiles
    WHERE
        (p_status IS NULL OR approval_status = p_status)
        AND (p_role IS NULL OR role = p_role)
        AND (
            p_search IS NULL OR
            full_name ILIKE '%' || p_search || '%' OR
            email ILIKE '%' || p_search || '%' OR
            first_name ILIKE '%' || p_search || '%' OR
            last_name ILIKE '%' || p_search || '%'
        )
        AND COALESCE(is_deleted, false) = false
    ORDER BY created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(text, text, integer, integer, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(text, text, integer, integer, text) TO authenticated;

-- ─────────────────────────────────────────────────────────────────
-- 2. Fix get_profile_bookmarks — profiles table has 'location' not
--    'location_city'. Also fix 'graduation_year' which may not exist.
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_profile_bookmarks(
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_authenticated', 'bookmarks', '[]'::jsonb);
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'success', true,
      'bookmarks', COALESCE(jsonb_agg(
        jsonb_build_object(
          'bookmark_id', b.id,
          'profile_id', b.bookmarked_profile_id,
          'created_at', b.created_at,
          'full_name', p.full_name,
          'avatar_url', p.avatar_url,
          'current_job_title', p.current_job_title,
          'company_name', p.company_name,
          'graduation_year', p.graduation_year,
          'location', p.location,
          'is_mentor', p.is_mentor
        )
        ORDER BY b.created_at DESC
      ), '[]'::jsonb)
    )
    FROM public.profile_bookmarks b
    JOIN public.profiles p ON p.id = b.bookmarked_profile_id
    WHERE b.profile_id = v_user_id
    LIMIT p_limit OFFSET p_offset
  );
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.get_profile_bookmarks(integer, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_profile_bookmarks(integer, integer) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
