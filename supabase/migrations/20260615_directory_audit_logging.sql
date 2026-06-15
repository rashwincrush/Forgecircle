-- Migration: Directory Audit Logging
-- Date: 2026-06-15
-- Purpose: Track directory search, profile views, and connection actions for compliance.

-- ============================================================================
-- 1. DIRECTORY AUDIT LOG TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.directory_audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  action text NOT NULL CHECK (action IN ('directory_search','profile_view','connection_request','connection_accept','connection_decline','connection_remove','profile_share','contact_unlock','export_csv')),
  target_profile_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  meta jsonb DEFAULT '{}'::jsonb,
  ip_address inet,
  user_agent text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_directory_audit_actor ON public.directory_audit_logs(actor_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_directory_audit_action ON public.directory_audit_logs(action, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_directory_audit_target ON public.directory_audit_logs(target_profile_id, created_at DESC);

-- ============================================================================
-- 2. RLS POLICIES
-- ============================================================================

ALTER TABLE public.directory_audit_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "directory_audit_select_own"
  ON public.directory_audit_logs
  FOR SELECT
  TO authenticated
  USING (actor_id = auth.uid() OR public.app_is_admin());

CREATE POLICY "directory_audit_insert_own"
  ON public.directory_audit_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (actor_id = auth.uid());

-- ============================================================================
-- 3. LOGGING RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.log_directory_action(
  p_action text,
  p_target_profile_id uuid DEFAULT NULL,
  p_meta jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_actor uuid := auth.uid();
BEGIN
  IF v_actor IS NULL THEN
    RETURN NULL;
  END IF;

  INSERT INTO public.directory_audit_logs (actor_id, action, target_profile_id, meta)
  VALUES (v_actor, p_action, p_target_profile_id, p_meta)
  RETURNING id INTO STRICT v_actor;

  RETURN v_actor;
END;
$$;

-- ============================================================================
-- 4. GRANTS
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.log_directory_action(text, uuid, jsonb) FROM anon;
GRANT EXECUTE ON FUNCTION public.log_directory_action(text, uuid, jsonb) TO authenticated;

-- ============================================================================
-- 5. COMMENTS
-- ============================================================================

COMMENT ON TABLE public.directory_audit_logs IS 'Audit trail for directory interactions: searches, profile views, connections, shares.';
