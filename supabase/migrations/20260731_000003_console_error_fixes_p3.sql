-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration Part 3 — 2026-07-31
-- Fix profile_bookmarks functions using wrong column names
-- Table uses profile_id (current user) + bookmarked_profile_id (target)
-- Functions were using user_id + profile_id (non-existent columns)
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ─────────────────────────────────────────────────────────────────
-- 1. Fix toggle_profile_bookmark — uses user_id/notes (don't exist)
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.toggle_profile_bookmark(
    p_profile_id uuid,
    p_notes text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_existing record;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_authenticated');
  END IF;

  IF p_profile_id IS NULL OR v_user_id = p_profile_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_target');
  END IF;

  SELECT id INTO v_existing FROM public.profile_bookmarks
  WHERE profile_id = v_user_id AND bookmarked_profile_id = p_profile_id LIMIT 1;

  IF FOUND THEN
    DELETE FROM public.profile_bookmarks WHERE id = v_existing.id;
    RETURN jsonb_build_object('success', true, 'action', 'removed', 'bookmarked', false);
  ELSE
    INSERT INTO public.profile_bookmarks (profile_id, bookmarked_profile_id)
    VALUES (v_user_id, p_profile_id);
    RETURN jsonb_build_object('success', true, 'action', 'added', 'bookmarked', true);
  END IF;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.toggle_profile_bookmark(uuid, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.toggle_profile_bookmark(uuid, text) TO authenticated;

-- ─────────────────────────────────────────────────────────────────
-- 2. Fix get_profile_bookmarks — uses user_id (doesn't exist) and
--    directory_profiles_public (may not exist). Use profiles table.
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
          'location_city', p.location_city,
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

-- ─────────────────────────────────────────────────────────────────
-- 3. Fix is_profile_bookmarked (already fixed inline, persist it)
-- ─────────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.is_profile_bookmarked(p_profile_id uuid DEFAULT NULL::uuid)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_exists boolean;
BEGIN
  IF v_user_id IS NULL OR p_profile_id IS NULL THEN RETURN false; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.profile_bookmarks
    WHERE profile_id = v_user_id AND bookmarked_profile_id = p_profile_id
  ) INTO v_exists;
  RETURN v_exists;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.is_profile_bookmarked(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_profile_bookmarked(uuid) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
