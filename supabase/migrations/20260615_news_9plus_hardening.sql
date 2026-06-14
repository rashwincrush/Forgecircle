-- ============================================================================
-- NEWS MODULE 9+ ENTERPRISE HARDENING
-- Date: 2026-06-15
-- Fixes:
--   1. Group-scoped article RLS leak (R-SEC-01)
--   2. Read-only account API bypass (R-SEC-02)
--   3. Server-side image URL validation (R-SEC-03)
--   4. Missing indexes for performance (R-DATA-01)
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) ACTIVE APPROVED USER HELPER
--    Combines fc_is_fully_approved with is_active / not-deleted check
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_active_approved_user(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $function$
  SELECT public.fc_is_fully_approved(p_user_id)
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = p_user_id
        AND COALESCE(p.is_deleted, false) = false
        AND COALESCE(p.is_active, true) = true
    );
$function$;

COMMENT ON FUNCTION public.is_active_approved_user() IS
  'True if user is fully approved, active, and not soft-deleted. Use in RLS instead of fc_is_fully_approved for defense-in-depth.';

-- ============================================================================
-- 2) FIX news_select_published — add group_id membership check + active check
-- ============================================================================

DROP POLICY IF EXISTS news_select_published ON public.news;
CREATE POLICY news_select_published
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  status = 'published'
  AND public.is_active_approved_user(auth.uid())
  AND (expires_at IS NULL OR expires_at > now())
  AND (
    group_id IS NULL
    OR public.is_member_of_group(group_id, auth.uid())
    OR public.is_platform_admin(auth.uid())
  )
);

-- Also tighten news_insert to use is_active_approved_user for defense-in-depth
DROP POLICY IF EXISTS news_insert ON public.news;
CREATE POLICY news_insert
ON public.news
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  author_id = auth.uid()
  AND public.is_active_approved_user(auth.uid())
);

-- ============================================================================
-- 3) IMAGE URL VALIDATION CHECK CONSTRAINT
-- ============================================================================

ALTER TABLE public.news
  DROP CONSTRAINT IF EXISTS news_featured_image_url_check;

ALTER TABLE public.news
  ADD CONSTRAINT news_featured_image_url_check
  CHECK (
    featured_image_url IS NULL
    OR featured_image_url ~* '\.(jpg|jpeg|png|webp|gif|svg)(\?.*)?$'
  );

-- ============================================================================
-- 4) MISSING INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_news_group ON public.news(group_id);
CREATE INDEX IF NOT EXISTS idx_news_audit_log_entity ON public.news_audit_log(entity_id);

COMMIT;
