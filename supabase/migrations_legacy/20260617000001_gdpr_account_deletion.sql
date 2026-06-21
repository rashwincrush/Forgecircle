-- ============================================================================
-- P2-2: GDPR ARTICLE 17 — RIGHT TO BE FORGOTTEN
-- Account deletion workflow with anonymization and audit trail
-- ============================================================================

BEGIN;

-- 1. Deletion requests table (user-initiated or admin-triggered)
CREATE TABLE IF NOT EXISTS public.account_deletion_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','processing','completed','cancelled')),
  reason TEXT,
  -- When the user requested deletion
  requested_at TIMESTAMPTZ DEFAULT now(),
  -- When deletion was actually executed
  completed_at TIMESTAMPTZ,
  -- Who initiated: 'user_self' or 'admin'
  initiated_by TEXT NOT NULL DEFAULT 'user_self',
  admin_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_deletion_requests_user ON public.account_deletion_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_deletion_requests_status ON public.account_deletion_requests(status);

ALTER TABLE public.account_deletion_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS deletion_requests_user ON public.account_deletion_requests;
CREATE POLICY deletion_requests_user
  ON public.account_deletion_requests
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid() OR public.is_platform_admin(auth.uid()));

-- 2. Core deletion RPC: anonymizes profile, cascades PII removal, preserves audit logs
CREATE OR REPLACE FUNCTION public.request_account_deletion(
  p_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_request_id UUID;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Check if already pending
  IF EXISTS (
    SELECT 1 FROM public.account_deletion_requests
    WHERE user_id = v_user_id AND status = 'pending'
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Deletion request already pending');
  END IF;

  -- Create request record
  INSERT INTO public.account_deletion_requests (user_id, status, reason, initiated_by)
  VALUES (v_user_id, 'pending', p_reason, 'user_self')
  RETURNING id INTO v_request_id;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_request_id,
    'message', 'Deletion request submitted. Your account will be anonymized within 30 days.'
  );
END;
$$;

-- 3. Admin-only: execute deletion (anonymize)
CREATE OR REPLACE FUNCTION public.execute_account_deletion(p_request_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID;
  v_admin_id UUID := auth.uid();
  v_dummy_email TEXT;
BEGIN
  IF NOT public.is_platform_admin(v_admin_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Forbidden');
  END IF;

  SELECT user_id INTO v_user_id
  FROM public.account_deletion_requests
  WHERE id = p_request_id AND status = 'pending';

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or not pending');
  END IF;

  -- Generate dummy email to preserve unique constraint
  v_dummy_email := 'deleted.' || v_user_id::text || '@anonymized.local';

  -- Anonymize profile (preserve row for referential integrity + audit)
  UPDATE public.profiles
  SET
    first_name = 'Deleted',
    last_name = 'User',
    email = v_dummy_email,
    phone = NULL,
    bio = NULL,
    headline = NULL,
    location = NULL,
    avatar_url = NULL,
    linkedin_url = NULL,
    github_url = NULL,
    website = NULL,
    approval_status = 'rejected',
    is_approved = false,
    is_deleted = true,
    updated_at = now()
  WHERE id = v_user_id;

  -- Soft-delete related content (messages, comments, posts)
  UPDATE public.messages SET body = '[deleted]', deleted_at = now() WHERE sender_id = v_user_id;
  UPDATE public.group_posts SET content = '[deleted]', deleted_at = now() WHERE user_id = v_user_id;
  UPDATE public.news_comments SET content = '[deleted]', deleted_at = now() WHERE user_id = v_user_id;
  UPDATE public.job_applications SET cover_letter = NULL, resume_url = NULL, updated_at = now() WHERE applicant_id = v_user_id;

  -- Mark request completed
  UPDATE public.account_deletion_requests
  SET status = 'completed', completed_at = now(), updated_at = now(), admin_id = v_admin_id
  WHERE id = p_request_id;

  -- Audit log
  INSERT INTO public.audit_logs (actor_id, target_id, action, entity_type, details)
  VALUES (v_admin_id, v_user_id, 'account_deleted', 'profile',
          jsonb_build_object('request_id', p_request_id, 'method', 'gdpr_art_17'));

  RETURN jsonb_build_object('success', true, 'message', 'Account anonymized successfully');
END;
$$;

-- 4. User data export (GDPR Art. 20 — Portability)
CREATE OR REPLACE FUNCTION public.export_user_data()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT jsonb_build_object(
    'profile', row_to_json(p),
    'job_applications', COALESCE((SELECT jsonb_agg(row_to_json(ja)) FROM public.job_applications ja WHERE ja.applicant_id = v_user_id), '[]'::jsonb),
    'event_registrations', COALESCE((SELECT jsonb_agg(row_to_json(ea)) FROM public.event_attendees ea WHERE ea.user_id = v_user_id), '[]'::jsonb),
    'mentorships', COALESCE((SELECT jsonb_agg(row_to_json(mr)) FROM public.mentorship_relationships mr WHERE mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id), '[]'::jsonb),
    'groups', COALESCE((SELECT jsonb_agg(row_to_json(gm)) FROM public.group_memberships gm WHERE gm.user_id = v_user_id), '[]'::jsonb),
    'messages', COALESCE((SELECT jsonb_agg(row_to_json(m)) FROM public.messages m WHERE m.sender_id = v_user_id), '[]'::jsonb),
    'contributions', '[]'::jsonb,
    'export_generated_at', now()
  ) INTO v_result
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'data', v_result);
END;
$$;

-- 5. Auto-anonymization cron (runs daily, processes requests older than 30 days)
SELECT cron.schedule(
  'gdpr-auto-anonymization',
  '0 3 * * *',
  $$
    SELECT public.execute_account_deletion(id)
    FROM public.account_deletion_requests
    WHERE status = 'pending'
      AND requested_at < now() - interval '30 days'
    LIMIT 50;
  $$
);

COMMIT;
