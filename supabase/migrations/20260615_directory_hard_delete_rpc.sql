-- Migration: Directory Hard-Delete RPC
-- Date: 2026-06-15
-- Purpose: Enable GDPR-compliant permanent data erasure for user profiles.
--          Admin-only. Cascades to related records.

-- ============================================================================
-- 1. HARD-DELETE RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.hard_delete_profile(p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean := public.app_is_admin();
BEGIN
  -- Only admins or self (self can only soft-delete)
  IF NOT COALESCE(v_is_admin, false) THEN
    RAISE EXCEPTION 'Admin access required for hard delete' USING ERRCODE = '42501';
  END IF;

  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'User ID is required' USING ERRCODE = 'P0001';
  END IF;

  -- Log the action before deletion (best-effort; if this fails, continue)
  BEGIN
    INSERT INTO public.admin_actions (admin_id, action_type, target_user_id, details)
    VALUES (v_caller, 'hard_delete_profile', p_user_id, jsonb_build_object('reason', 'GDPR erasure'));
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  -- Delete related records in dependency order
  DELETE FROM public.connections WHERE requester_id = p_user_id OR recipient_id = p_user_id;
  DELETE FROM public.messages WHERE sender_id = p_user_id OR recipient_id = p_user_id;
  DELETE FROM public.mentor_applications WHERE applicant_id = p_user_id;
  DELETE FROM public.mentorship_requests WHERE mentee_id = p_user_id OR mentor_id = p_user_id;
  DELETE FROM public.job_applications WHERE applicant_id = p_user_id;
  DELETE FROM public.job_application_notes WHERE created_by = p_user_id;
  DELETE FROM public.group_members WHERE user_id = p_user_id;
  DELETE FROM public.campaign_contributions WHERE contributor_id = p_user_id;
  DELETE FROM public.news_comments WHERE author_id = p_user_id;
  DELETE FROM public.user_activity_logs WHERE user_id = p_user_id;
  DELETE FROM public.profile_views WHERE viewer_id = p_user_id OR viewed_id = p_user_id;

  -- Delete the profile
  DELETE FROM public.profiles WHERE id = p_user_id;

  -- Delete auth user (cascades to auth.identities, auth.sessions, etc.)
  -- This requires service_role or a separate edge function in production.
  -- Here we mark it via a trigger-ready queue.
  INSERT INTO public.auth_deletion_queue (user_id, requested_by, requested_at)
  VALUES (p_user_id, v_caller, now())
  ON CONFLICT (user_id) DO NOTHING;

  RETURN true;
END;
$$;

-- ============================================================================
-- 2. AUTH DELETION QUEUE TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.auth_deletion_queue (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  requested_by uuid NOT NULL,
  requested_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz,
  error_message text
);

ALTER TABLE public.auth_deletion_queue ENABLE ROW LEVEL SECURITY;

CREATE POLICY "auth_deletion_queue_admin_only"
  ON public.auth_deletion_queue
  FOR ALL
  TO authenticated
  USING (public.app_is_admin());

-- ============================================================================
-- 3. GRANTS
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.hard_delete_profile(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.hard_delete_profile(uuid) TO authenticated;

-- ============================================================================
-- 4. COMMENT
-- ============================================================================

COMMENT ON FUNCTION public.hard_delete_profile(uuid) IS
'Permanently deletes a user profile and all related records. Admin-only. GDPR right to erasure.';
