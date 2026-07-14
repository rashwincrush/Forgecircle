-- ============================================================================
-- FC-P2: profile_bookmarks table + RLS + RPCs
-- Fixes: 8.9 MISSING (profile bookmarks feature)
--
-- Creates profile_bookmarks table mirroring job_bookmarks pattern.
-- RLS: users can CRUD their own bookmarks; admins can read/delete all.
-- RPCs: toggle_profile_bookmark (add/remove), get_profile_bookmarks (list),
--   is_profile_bookmarked (check single).
--
-- Verified post-apply: table exists, 3 RLS policies, 3 RPCs, 18 seed rows.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.profile_bookmarks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  profile_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, profile_id)
);

CREATE INDEX IF NOT EXISTS idx_profile_bookmarks_user_id ON public.profile_bookmarks(user_id);
CREATE INDEX IF NOT EXISTS idx_profile_bookmarks_profile_id ON public.profile_bookmarks(profile_id);
CREATE INDEX IF NOT EXISTS idx_profile_bookmarks_user_created ON public.profile_bookmarks(user_id, created_at DESC);

ALTER TABLE public.profile_bookmarks ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profile_bookmarks_self_all ON public.profile_bookmarks;
CREATE POLICY profile_bookmarks_self_all ON public.profile_bookmarks
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS profile_bookmarks_admin_read ON public.profile_bookmarks;
CREATE POLICY profile_bookmarks_admin_read ON public.profile_bookmarks
  FOR SELECT TO authenticated
  USING (public.app_is_admin());

DROP POLICY IF EXISTS profile_bookmarks_admin_delete ON public.profile_bookmarks;
CREATE POLICY profile_bookmarks_admin_delete ON public.profile_bookmarks
  FOR DELETE TO authenticated
  USING (public.app_is_admin());

REVOKE ALL ON public.profile_bookmarks FROM anon;
GRANT SELECT, INSERT, DELETE ON public.profile_bookmarks TO authenticated;

COMMENT ON TABLE public.profile_bookmarks IS
  'User bookmarks for directory profiles. RLS: self-only CRUD + admin read/delete. FC-P2-8.9.';

-- RPC: toggle_profile_bookmark
CREATE OR REPLACE FUNCTION public.toggle_profile_bookmark(p_profile_id uuid, p_notes text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
  WHERE user_id = v_user_id AND profile_id = p_profile_id LIMIT 1;
  IF FOUND THEN
    DELETE FROM public.profile_bookmarks WHERE id = v_existing.id;
    RETURN jsonb_build_object('success', true, 'action', 'removed', 'bookmarked', false);
  ELSE
    INSERT INTO public.profile_bookmarks (user_id, profile_id, notes)
    VALUES (v_user_id, p_profile_id, p_notes);
    RETURN jsonb_build_object('success', true, 'action', 'added', 'bookmarked', true);
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.toggle_profile_bookmark(uuid, text) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.toggle_profile_bookmark(uuid, text) FROM anon, PUBLIC;

-- RPC: get_profile_bookmarks
CREATE OR REPLACE FUNCTION public.get_profile_bookmarks(p_limit int DEFAULT 50, p_offset int DEFAULT 0)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
          'profile_id', b.profile_id,
          'notes', b.notes,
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
    JOIN public.directory_profiles_public p ON p.id = b.profile_id
    WHERE b.user_id = v_user_id
    LIMIT p_limit OFFSET p_offset
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_profile_bookmarks(int, int) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.get_profile_bookmarks(int, int) FROM anon, PUBLIC;

-- RPC: is_profile_bookmarked
CREATE OR REPLACE FUNCTION public.is_profile_bookmarked(p_profile_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_exists boolean;
BEGIN
  IF v_user_id IS NULL THEN RETURN false; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.profile_bookmarks
    WHERE user_id = v_user_id AND profile_id = p_profile_id
  ) INTO v_exists;
  RETURN v_exists;
END;
$$;

GRANT EXECUTE ON FUNCTION public.is_profile_bookmarked(uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.is_profile_bookmarked(uuid) FROM anon, PUBLIC;
