-- =============================================================================
-- Pilot Auth / Session / Offer RPC Compatibility
-- Date: 2026-07-20
-- =============================================================================
-- Creates the missing RPCs the current frontend AuthContext and placement flows
-- call. These are pilot compatibility wrappers; long-term authority remains in
-- platform_memberships and tenant_memberships.
-- =============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- Revoked sessions table
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.revoked_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id text NOT NULL UNIQUE,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  expires_at timestamptz,
  revoked_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.revoked_sessions IS 'Pilot compatibility: tracks explicitly revoked session ids for logout flows.';

-- RLS on revoked_sessions: users can only read their own revoked session rows.
ALTER TABLE public.revoked_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.revoked_sessions FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "revoked_sessions_select_own" ON public.revoked_sessions;
CREATE POLICY "revoked_sessions_select_own" ON public.revoked_sessions
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());
DROP POLICY IF EXISTS "revoked_sessions_insert_own" ON public.revoked_sessions;
CREATE POLICY "revoked_sessions_insert_own" ON public.revoked_sessions
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- get_current_user_flags()
-- Returns the current user's approval flags for AuthContext.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_current_user_flags()
RETURNS TABLE(approval_status text, is_fully_approved boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT
    COALESCE(p.approval_status, 'pending')::text AS approval_status,
    (
      p.approval_status = 'approved'
      AND p.is_active = true
      AND COALESCE(p.is_deleted, false) = false
      AND (p.blocked_at IS NULL)
      AND (p.warned_until IS NULL OR p.warned_until <= now())
    ) AS is_fully_approved
  FROM public.profiles p
  WHERE p.id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- revoke_my_session(p_session_id, p_expires_at)
-- Records an explicit logout so is_session_revoked can catch stale tokens.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.revoke_my_session(
  p_session_id text,
  p_expires_at timestamptz DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  INSERT INTO public.revoked_sessions(session_id, user_id, expires_at)
  VALUES (p_session_id, auth.uid(), p_expires_at)
  ON CONFLICT (session_id) DO UPDATE SET
    user_id = EXCLUDED.user_id,
    expires_at = EXCLUDED.expires_at,
    revoked_at = now();
  RETURN true;
END;
$$;

-- ---------------------------------------------------------------------------
-- is_session_revoked(p_session_id)
-- Returns true if the session id has been explicitly revoked.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_session_revoked(p_session_id text)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.revoked_sessions
    WHERE session_id = p_session_id
      AND user_id = auth.uid()
  );
$$;

-- ---------------------------------------------------------------------------
-- safe_change_user_role(p_user_id, p_new_role)
-- Pilot compatibility wrapper that updates profiles.role and syncs the
-- default tenant membership. Long-term role authority remains in
-- tenant_memberships / platform_memberships.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.safe_change_user_role(
  p_user_id uuid,
  p_new_role text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_allowed_roles text[] := ARRAY['alumni','student','employer','admin','super_admin','placement_officer'];
  v_super_count bigint;
  v_old_role text;
  v_default_tenant uuid;
  v_v2_role text;
BEGIN
  IF p_new_role = ANY(v_allowed_roles) IS FALSE THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid role: ' || p_new_role);
  END IF;

  SELECT role INTO v_old_role FROM public.profiles WHERE id = p_user_id;

  -- Last super_admin guard
  IF v_old_role = 'super_admin' AND p_new_role <> 'super_admin' THEN
    SELECT COUNT(*) INTO v_super_count
    FROM public.profiles
    WHERE role = 'super_admin' AND is_active = true AND is_deleted = false;

    IF v_super_count <= 1 THEN
      RETURN jsonb_build_object('success', false, 'error', 'You cannot demote the last super admin.');
    END IF;
  END IF;

  -- Map legacy role to a V2 tenant role
  v_v2_role := CASE p_new_role
    WHEN 'super_admin' THEN 'tenant_owner'
    WHEN 'admin' THEN 'tenant_admin'
    WHEN 'placement_officer' THEN 'placement_officer'
    WHEN 'employer' THEN 'employer'
    WHEN 'student' THEN 'student'
    WHEN 'alumni' THEN 'alumni'
    ELSE 'member'
  END;

  -- Update profiles compatibility column
  UPDATE public.profiles
  SET role = p_new_role, updated_at = now()
  WHERE id = p_user_id;

  -- Sync the default tenant membership so the change is durable
  SELECT default_tenant_id INTO v_default_tenant
  FROM public.profiles
  WHERE id = p_user_id;

  IF v_default_tenant IS NOT NULL THEN
    INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active)
    VALUES (v_default_tenant, p_user_id, v_v2_role::text::public.tenant_role_enum, true)
    ON CONFLICT (tenant_id, user_id)
    DO UPDATE SET role = EXCLUDED.role, is_active = true, updated_at = now();
  END IF;

  RETURN jsonb_build_object('success', true, 'message', 'User role updated successfully.');
END;
$$;

-- ---------------------------------------------------------------------------
-- send_offer_letter(p_application_id, p_file_path, p_file_name, p_notes)
-- Pilot compatibility: stores an offer letter row and advances the
-- job_application status to 'offered'.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.send_offer_letter(
  p_application_id uuid,
  p_file_path text,
  p_file_name text DEFAULT NULL,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_job_id uuid;
  v_tenant_id uuid;
  v_applicant_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  SELECT ja.job_id, j.tenant_id, ja.user_id
  INTO v_job_id, v_tenant_id, v_applicant_id
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job application not found.');
  END IF;

  -- Only the job creator, a tenant admin, or placement staff can send an offer
  IF NOT (
    public.is_tenant_admin(v_tenant_id)
    OR public.fc_is_placement_staff(v_user_id)
    OR EXISTS (SELECT 1 FROM public.jobs WHERE id = v_job_id AND created_by = v_user_id)
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Permission denied.');
  END IF;

  INSERT INTO public.offer_letters (
    job_application_id,
    status,
    sent_by,
    sent_at,
    offer_amount
  ) VALUES (
    p_application_id,
    'sent',
    v_user_id,
    now(),
    0
  );

  UPDATE public.job_applications
  SET status = 'offered', updated_at = now()
  WHERE id = p_application_id;

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- create_placement_offer(...) - used by AdminDriveOffersPage
-- Pilot compatibility: mirrors send_offer_letter but accepts extra placement fields.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id uuid,
  p_file_path text DEFAULT NULL,
  p_file_name text DEFAULT NULL,
  p_notes text DEFAULT NULL,
  p_ctc numeric DEFAULT NULL,
  p_role text DEFAULT NULL,
  p_location text DEFAULT NULL,
  p_joining_date date DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_job_id uuid;
  v_tenant_id uuid;
  v_applicant_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  SELECT ja.job_id, j.tenant_id, ja.user_id
  INTO v_job_id, v_tenant_id, v_applicant_id
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job application not found.');
  END IF;

  IF NOT (
    public.is_tenant_admin(v_tenant_id)
    OR public.fc_is_placement_staff(v_user_id)
    OR EXISTS (SELECT 1 FROM public.jobs WHERE id = v_job_id AND created_by = v_user_id)
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Permission denied.');
  END IF;

  INSERT INTO public.offer_letters (
    job_application_id,
    status,
    sent_by,
    sent_at,
    offer_amount,
    joining_date
  ) VALUES (
    p_application_id,
    'sent',
    v_user_id,
    now(),
    COALESCE(p_ctc, 0),
    p_joining_date
  );

  UPDATE public.job_applications
  SET status = 'offered', updated_at = now()
  WHERE id = p_application_id;

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- respond_to_placement_offer(p_offer_id, p_response, p_notes)
-- Pilot compatibility: updates an offer status to accepted/declined and the
-- related job_application status.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(
  p_offer_id uuid,
  p_response text,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_application_id uuid;
  v_applicant_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  SELECT o.job_application_id, ja.user_id
  INTO v_application_id, v_applicant_id
  FROM public.offer_letters o
  JOIN public.job_applications ja ON ja.id = o.job_application_id
  WHERE o.id = p_offer_id;

  IF v_application_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found.');
  END IF;

  IF v_applicant_id <> v_user_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Permission denied.');
  END IF;

  IF p_response NOT IN ('accepted','declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response.');
  END IF;

  UPDATE public.offer_letters
  SET status = p_response, updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET status = CASE p_response WHEN 'accepted' THEN 'hired' ELSE 'offer_declined' END,
      updated_at = now()
  WHERE id = v_application_id;

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- withdraw_placement_offer(p_offer_id)
-- Pilot compatibility: marks an offer as withdrawn and reverts the job_application.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(
  p_offer_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_application_id uuid;
  v_job_id uuid;
  v_tenant_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  SELECT o.job_application_id, ja.job_id, j.tenant_id
  INTO v_application_id, v_job_id, v_tenant_id
  FROM public.offer_letters o
  JOIN public.job_applications ja ON ja.id = o.job_application_id
  JOIN public.jobs j ON j.id = ja.job_id
  WHERE o.id = p_offer_id;

  IF v_application_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found.');
  END IF;

  IF NOT (
    public.is_tenant_admin(v_tenant_id)
    OR public.fc_is_placement_staff(v_user_id)
    OR EXISTS (SELECT 1 FROM public.jobs WHERE id = v_job_id AND created_by = v_user_id)
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Permission denied.');
  END IF;

  UPDATE public.offer_letters
  SET status = 'withdrawn', updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET status = 'interviewing', updated_at = now()
  WHERE id = v_application_id;

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- get_user_role(p_user_id)
-- Pilot compatibility: returns the legacy role string for a user.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_user_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT public.derive_legacy_role(p_user_id);
$$;

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.get_current_user_flags() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.revoke_my_session(text, timestamptz) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_session_revoked(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.safe_change_user_role(uuid, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.send_offer_letter(uuid, text, text, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.create_placement_offer(uuid, text, text, text, numeric, text, text, date) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.respond_to_placement_offer(uuid, text, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.withdraw_placement_offer(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_user_role(uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.get_current_user_flags() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.revoke_my_session(text, timestamptz) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_session_revoked(text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.safe_change_user_role(uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.send_offer_letter(uuid, text, text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_placement_offer(uuid, text, text, text, numeric, text, text, date) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.respond_to_placement_offer(uuid, text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.withdraw_placement_offer(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_role(uuid) TO authenticated, service_role;

COMMIT;
