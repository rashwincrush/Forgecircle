-- ============================================================================
-- P0B1: GDPR/DPDP Privacy Foundation Schema
-- Date: 2026-06-23
-- Purpose:
--   Create the database foundation for privacy/export controls.
--   This migration creates tables, indexes, RLS policies, and safe RPCs.
--   It does NOT generate actual raw data exports.
--   It does NOT modify existing CSV export behavior.
--   It does NOT create UI components.
--
-- Safety rules:
--   - export_audit_logs is immutable from normal UI.
--   - Full student/alumni/contact export is Super Admin only.
--   - Admin/Placement Officer can request limited exports only.
--   - execute_approved_export is a deferred placeholder; it does not return data.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. FEATURE FLAGS
-- ============================================================================

INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('privacy_center_enabled', false),
  ('export_control_enabled', false),
  ('breach_workflow_enabled', false),
  ('daily_security_health_report_enabled', false),
  ('cookie_consent_enabled', false),
  ('gdpr_rights_enabled', false),
  ('consent_management_enabled', false),
  ('subprocessor_registry_enabled', false),
  ('retention_policy_enabled', false)
ON CONFLICT (key) DO NOTHING;

-- ============================================================================
-- 2. TABLES
-- ============================================================================

-- ---------------------------------------------------------------------------
-- export_requests
-- Admin/Placement Officer requests to export module data.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.export_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  requester_role TEXT NOT NULL,
  module TEXT NOT NULL,
  scope TEXT NOT NULL,
  reason TEXT NOT NULL,
  filters JSONB DEFAULT '{}',
  estimated_row_count INTEGER,
  sensitive_fields_included TEXT[] DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected','executed','expired')),
  approved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  approved_at TIMESTAMPTZ,
  executed_at TIMESTAMPTZ,
  file_path TEXT,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.export_requests IS 'Requests for admin/PO exports; Super Admin approves/rejects.';

-- ---------------------------------------------------------------------------
-- export_audit_logs
-- Immutable log of every export action.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.export_audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  actor_role TEXT NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('requested','approved','rejected','executed','downloaded','expired','denied')),
  module TEXT NOT NULL,
  export_scope TEXT NOT NULL,
  filters JSONB DEFAULT '{}',
  estimated_row_count INTEGER,
  reason TEXT,
  approval_status TEXT NOT NULL DEFAULT 'not_required' CHECK (approval_status IN ('not_required','pending','approved','rejected')),
  approved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  approved_at TIMESTAMPTZ,
  file_path TEXT,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  metadata JSONB DEFAULT '{}'
);

COMMENT ON TABLE public.export_audit_logs IS 'Immutable audit trail for all export actions.';

-- ---------------------------------------------------------------------------
-- cookie_consent_logs
-- Records cookie consent choices.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.cookie_consent_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  anonymous_session_id TEXT,
  consent_version TEXT NOT NULL,
  policy_version TEXT NOT NULL,
  categories_accepted TEXT[] NOT NULL DEFAULT '{}',
  categories_rejected TEXT[] NOT NULL DEFAULT '{}',
  source_page TEXT,
  ip_address_hash TEXT,
  user_agent_hash TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.cookie_consent_logs IS 'Cookie consent choices with hashed identifiers only.';

-- ---------------------------------------------------------------------------
-- data_subject_requests
-- User requests under GDPR/DPDP rights.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.data_subject_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  request_type TEXT NOT NULL CHECK (request_type IN ('access','correction','deletion','portability','restriction','objection','withdraw_consent')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','in_progress','completed','rejected')),
  details TEXT,
  admin_notes TEXT,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.data_subject_requests IS 'Data subject / data principal rights requests.';

-- ---------------------------------------------------------------------------
-- privacy_consents
-- Granular privacy consents per user.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.privacy_consents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  consent_type TEXT NOT NULL CHECK (consent_type IN ('terms','privacy_policy','cookies','analytics','marketing','third_party_integrations','directory_visibility','communications')),
  granted BOOLEAN NOT NULL DEFAULT false,
  consent_version TEXT NOT NULL,
  source TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, consent_type)
);

COMMENT ON TABLE public.privacy_consents IS 'Granular privacy consents per user.';

-- ---------------------------------------------------------------------------
-- consent_versions
-- Published versions of consent policies.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.consent_versions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  policy_type TEXT NOT NULL CHECK (policy_type IN ('privacy','terms','cookies','dpa','retention')),
  version TEXT NOT NULL,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  is_active BOOLEAN NOT NULL DEFAULT true,
  summary TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (policy_type, version)
);

COMMENT ON TABLE public.consent_versions IS 'Published versions of consent policies.';

-- ---------------------------------------------------------------------------
-- sub_processors
-- Sub-processor list for DPDP/GDPR accountability.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sub_processors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT,
  location TEXT,
  dpa_url TEXT,
  dpa_signed BOOLEAN NOT NULL DEFAULT false,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.sub_processors IS 'Sub-processor registry for privacy documentation.';

-- ---------------------------------------------------------------------------
-- retention_policies
-- Data retention schedule per module.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.retention_policies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  module TEXT NOT NULL UNIQUE,
  retention_period TEXT NOT NULL,
  deletion_action TEXT NOT NULL,
  legal_basis TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.retention_policies IS 'Data retention schedule per module.';

-- ---------------------------------------------------------------------------
-- privacy_incidents
-- Breach / privacy incident records.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.privacy_incidents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_type TEXT NOT NULL CHECK (incident_type IN ('breach','unauthorized_access','data_leak','third_party_failure','other')),
  severity TEXT NOT NULL CHECK (severity IN ('critical','high','medium','low')),
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open','contained','resolved','closed')),
  summary TEXT NOT NULL,
  details TEXT,
  affected_users_count INTEGER,
  reported_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.privacy_incidents IS 'Privacy breach and incident records.';

-- ============================================================================
-- 3. INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_export_requests_requester_status
  ON public.export_requests(requester_id, status);

CREATE INDEX IF NOT EXISTS idx_export_requests_status_created
  ON public.export_requests(status, created_at);

CREATE INDEX IF NOT EXISTS idx_export_audit_logs_actor_created
  ON public.export_audit_logs(actor_id, created_at);

CREATE INDEX IF NOT EXISTS idx_export_audit_logs_module_created
  ON public.export_audit_logs(module, created_at);

CREATE INDEX IF NOT EXISTS idx_cookie_consent_logs_user_created
  ON public.cookie_consent_logs(user_id, created_at);

CREATE INDEX IF NOT EXISTS idx_data_subject_requests_user_status
  ON public.data_subject_requests(user_id, status);

CREATE INDEX IF NOT EXISTS idx_data_subject_requests_status_created
  ON public.data_subject_requests(status, created_at);

-- ============================================================================
-- 4. RLS ENABLEMENT
-- ============================================================================

ALTER TABLE public.export_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.export_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cookie_consent_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.data_subject_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.privacy_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consent_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sub_processors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.retention_policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.privacy_incidents ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 5. RLS POLICIES
-- ============================================================================

-- Helper: is Super Admin
-- Existing is_super_admin(uid) may already be present; this ensures it exists.
CREATE OR REPLACE FUNCTION public.is_super_admin(uid UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = uid AND role = 'super_admin'
  );
$$;

-- ---------------------------------------------------------------------------
-- export_requests
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS export_requests_select_own ON public.export_requests;
CREATE POLICY export_requests_select_own
  ON public.export_requests
  FOR SELECT TO authenticated
  USING (requester_id = auth.uid() OR public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS export_requests_insert_own ON public.export_requests;
CREATE POLICY export_requests_insert_own
  ON public.export_requests
  FOR INSERT TO authenticated
  WITH CHECK (requester_id = auth.uid());

DROP POLICY IF EXISTS export_requests_update_super_admin ON public.export_requests;
CREATE POLICY export_requests_update_super_admin
  ON public.export_requests
  FOR UPDATE TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- export_audit_logs
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS export_audit_logs_select_super_admin ON public.export_audit_logs;
CREATE POLICY export_audit_logs_select_super_admin
  ON public.export_audit_logs
  FOR SELECT TO authenticated
  USING (public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS export_audit_logs_insert_system ON public.export_audit_logs;
CREATE POLICY export_audit_logs_insert_system
  ON public.export_audit_logs
  FOR INSERT TO authenticated
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- cookie_consent_logs
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS cookie_consent_logs_select_own_or_super_admin ON public.cookie_consent_logs;
CREATE POLICY cookie_consent_logs_select_own_or_super_admin
  ON public.cookie_consent_logs
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_super_admin(auth.uid()));

-- P3 note (DB-005): Intentional anon INSERT for public cookie consent logging.
-- Cookie consent must be recordable before login, so anon INSERT is required.
-- Rate limiting is handled at the edge function layer.
-- If abuse occurs, consider adding a CHECK constraint on consent_version format
-- or validating that user_id is NULL for anon inserts (authenticated users log their own id).
DROP POLICY IF EXISTS cookie_consent_logs_insert ON public.cookie_consent_logs;
CREATE POLICY cookie_consent_logs_insert
  ON public.cookie_consent_logs
  FOR INSERT TO authenticated, anon
  WITH CHECK (true);

-- ---------------------------------------------------------------------------
-- data_subject_requests
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS data_subject_requests_select_own_or_super_admin ON public.data_subject_requests;
CREATE POLICY data_subject_requests_select_own_or_super_admin
  ON public.data_subject_requests
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS data_subject_requests_insert_own ON public.data_subject_requests;
CREATE POLICY data_subject_requests_insert_own
  ON public.data_subject_requests
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS data_subject_requests_update_super_admin ON public.data_subject_requests;
CREATE POLICY data_subject_requests_update_super_admin
  ON public.data_subject_requests
  FOR UPDATE TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- privacy_consents
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS privacy_consents_select_own_or_super_admin ON public.privacy_consents;
CREATE POLICY privacy_consents_select_own_or_super_admin
  ON public.privacy_consents
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS privacy_consents_insert_own ON public.privacy_consents;
CREATE POLICY privacy_consents_insert_own
  ON public.privacy_consents
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS privacy_consents_update_own ON public.privacy_consents;
CREATE POLICY privacy_consents_update_own
  ON public.privacy_consents
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- consent_versions
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS consent_versions_select_public ON public.consent_versions;
CREATE POLICY consent_versions_select_public
  ON public.consent_versions
  FOR SELECT TO authenticated, anon
  USING (true);

DROP POLICY IF EXISTS consent_versions_write_super_admin ON public.consent_versions;
CREATE POLICY consent_versions_write_super_admin
  ON public.consent_versions
  FOR ALL TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- sub_processors
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS sub_processors_select_public ON public.sub_processors;
CREATE POLICY sub_processors_select_public
  ON public.sub_processors
  FOR SELECT TO authenticated, anon
  USING (is_active = true);

DROP POLICY IF EXISTS sub_processors_write_super_admin ON public.sub_processors;
CREATE POLICY sub_processors_write_super_admin
  ON public.sub_processors
  FOR ALL TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- retention_policies
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS retention_policies_select_public ON public.retention_policies;
CREATE POLICY retention_policies_select_public
  ON public.retention_policies
  FOR SELECT TO authenticated, anon
  USING (is_active = true);

DROP POLICY IF EXISTS retention_policies_write_super_admin ON public.retention_policies;
CREATE POLICY retention_policies_write_super_admin
  ON public.retention_policies
  FOR ALL TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ---------------------------------------------------------------------------
-- privacy_incidents
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS privacy_incidents_select_super_admin ON public.privacy_incidents;
CREATE POLICY privacy_incidents_select_super_admin
  ON public.privacy_incidents
  FOR SELECT TO authenticated
  USING (public.is_super_admin(auth.uid()));

DROP POLICY IF EXISTS privacy_incidents_write_super_admin ON public.privacy_incidents;
CREATE POLICY privacy_incidents_write_super_admin
  ON public.privacy_incidents
  FOR ALL TO authenticated
  USING (public.is_super_admin(auth.uid()))
  WITH CHECK (public.is_super_admin(auth.uid()));

-- ============================================================================
-- 6. IMMUTABLE EXPORT AUDIT LOG PROTECTION
-- ============================================================================

-- Prevent normal users from updating or deleting export_audit_logs rows.
CREATE OR REPLACE FUNCTION public.prevent_export_audit_log_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'export_audit_logs is immutable for non-super-admin users';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS export_audit_logs_immutable ON public.export_audit_logs;
CREATE TRIGGER export_audit_logs_immutable
  BEFORE UPDATE OR DELETE ON public.export_audit_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_export_audit_log_mutation();

-- ============================================================================
-- 7. SAFE RPCs
-- ============================================================================

-- Helper: get user role safely
CREATE OR REPLACE FUNCTION public.get_user_role_safe(p_user_id UUID)
RETURNS TEXT
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT role FROM public.profiles WHERE id = p_user_id;
$$;

-- ---------------------------------------------------------------------------
-- request_module_export
-- Admin/Placement Officer requests a limited export.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.request_module_export(
  p_module TEXT,
  p_scope TEXT,
  p_reason TEXT,
  p_filters JSONB DEFAULT '{}'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request_id UUID;
  v_is_full_export BOOLEAN;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);

  IF v_role NOT IN ('admin', 'super_admin', 'placement_officer') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Insufficient privileges');
  END IF;

  -- Prevent full contact database export requests from non-super-admin
  v_is_full_export := lower(p_module) = 'profiles' AND lower(p_scope) IN ('all','full','contact_database');

  IF v_is_full_export AND v_role != 'super_admin' THEN
    INSERT INTO public.export_audit_logs (
      actor_id, actor_role, action, module, export_scope, filters, reason, approval_status
    ) VALUES (
      v_user_id, v_role, 'denied', p_module, p_scope, p_filters, p_reason, 'rejected'
    );
    RETURN jsonb_build_object('success', false, 'error', 'Full contact database export requires Super Admin approval');
  END IF;

  INSERT INTO public.export_requests (
    requester_id, requester_role, module, scope, reason, filters, status
  ) VALUES (
    v_user_id, v_role, p_module, p_scope, p_reason, p_filters, 'pending'
  ) RETURNING id INTO v_request_id;

  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status
  ) VALUES (
    v_user_id, v_role, 'requested', p_module, p_scope, p_filters, p_reason, 'pending'
  );

  RETURN jsonb_build_object('success', true, 'request_id', v_request_id, 'status', 'pending');
END;
$$;

-- ---------------------------------------------------------------------------
-- approve_export_request
-- Super Admin approves or rejects an export request.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.approve_export_request(
  p_request_id UUID,
  p_approved BOOLEAN
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request RECORD;
  v_status TEXT;
  v_action TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);
  IF v_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only');
  END IF;

  SELECT * INTO v_request FROM public.export_requests WHERE id = p_request_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found');
  END IF;

  v_status := CASE WHEN p_approved THEN 'approved' ELSE 'rejected' END;
  v_action := CASE WHEN p_approved THEN 'approved' ELSE 'rejected' END;

  UPDATE public.export_requests
  SET status = v_status,
      approved_by = v_user_id,
      approved_at = NOW(),
      updated_at = NOW()
  WHERE id = p_request_id;

  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status, approved_by, approved_at
  ) VALUES (
    v_user_id, v_role, v_action, v_request.module, v_request.scope, v_request.filters, v_request.reason,
    v_status, v_user_id, NOW()
  );

  RETURN jsonb_build_object('success', true, 'request_id', p_request_id, 'status', v_status);
END;
$$;

-- ---------------------------------------------------------------------------
-- execute_approved_export
-- SAFE PLACEHOLDER: does not export raw data.
-- Returns deferred status and logs the attempt.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.execute_approved_export(p_request_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);
  IF v_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only');
  END IF;

  SELECT * INTO v_request FROM public.export_requests WHERE id = p_request_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found');
  END IF;

  IF v_request.status != 'approved' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request must be approved before execution');
  END IF;

  UPDATE public.export_requests
  SET status = 'executed',
      executed_at = NOW(),
      updated_at = NOW()
  WHERE id = p_request_id;

  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status, approved_by, approved_at
  ) VALUES (
    v_user_id, v_role, 'executed', v_request.module, v_request.scope, v_request.filters, v_request.reason,
    'approved', v_request.approved_by, v_request.approved_at
  );

  RETURN jsonb_build_object(
    'success', true,
    'status', 'EXPORT_EXECUTION_DEFERRED',
    'message', 'Export execution is deferred to a later phase. No raw data was returned.',
    'request_id', p_request_id
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- get_export_requests_for_approval
-- Super Admin only.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_export_requests_for_approval()
RETURNS TABLE (
  id UUID,
  requester_id UUID,
  requester_role TEXT,
  module TEXT,
  scope TEXT,
  reason TEXT,
  filters JSONB,
  estimated_row_count INTEGER,
  sensitive_fields_included TEXT[],
  status TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Super Admin only';
  END IF;

  RETURN QUERY
  SELECT r.id, r.requester_id, r.requester_role, r.module, r.scope, r.reason, r.filters,
         r.estimated_row_count, r.sensitive_fields_included, r.status, r.created_at
  FROM public.export_requests r
  WHERE r.status = 'pending'
  ORDER BY r.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- get_my_export_requests
-- Requester can see own requests.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_export_requests()
RETURNS TABLE (
  id UUID,
  module TEXT,
  scope TEXT,
  reason TEXT,
  status TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT r.id, r.module, r.scope, r.reason, r.status, r.created_at
  FROM public.export_requests r
  WHERE r.requester_id = auth.uid()
  ORDER BY r.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- get_export_audit_logs
-- Super Admin only.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_export_audit_logs()
RETURNS TABLE (
  id UUID,
  actor_id UUID,
  actor_role TEXT,
  action TEXT,
  module TEXT,
  export_scope TEXT,
  filters JSONB,
  estimated_row_count INTEGER,
  reason TEXT,
  approval_status TEXT,
  approved_by UUID,
  approved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Super Admin only';
  END IF;

  RETURN QUERY
  SELECT l.id, l.actor_id, l.actor_role, l.action, l.module, l.export_scope, l.filters,
         l.estimated_row_count, l.reason, l.approval_status, l.approved_by, l.approved_at, l.created_at
  FROM public.export_audit_logs l
  ORDER BY l.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- deny_full_export_attempt
-- Logs any non-super-admin attempt to full-export.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.deny_full_export_attempt(
  p_module TEXT,
  p_scope TEXT,
  p_reason TEXT,
  p_filters JSONB DEFAULT '{}'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);

  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status
  ) VALUES (
    v_user_id, COALESCE(v_role, 'unknown'), 'denied', p_module, p_scope, p_filters, p_reason, 'rejected'
  );

  RETURN jsonb_build_object('success', false, 'error', 'Full export denied');
END;
$$;

-- ---------------------------------------------------------------------------
-- log_cookie_consent
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.log_cookie_consent(
  p_anonymous_session_id TEXT,
  p_consent_version TEXT,
  p_policy_version TEXT,
  p_categories_accepted TEXT[],
  p_categories_rejected TEXT[],
  p_source_page TEXT,
  p_ip_address_hash TEXT,
  p_user_agent_hash TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
BEGIN
  INSERT INTO public.cookie_consent_logs (
    user_id, anonymous_session_id, consent_version, policy_version,
    categories_accepted, categories_rejected, source_page,
    ip_address_hash, user_agent_hash
  ) VALUES (
    v_user_id, p_anonymous_session_id, p_consent_version, p_policy_version,
    p_categories_accepted, p_categories_rejected, p_source_page,
    p_ip_address_hash, p_user_agent_hash
  );

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- get_my_cookie_consent_history
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_cookie_consent_history()
RETURNS TABLE (
  id UUID,
  consent_version TEXT,
  policy_version TEXT,
  categories_accepted TEXT[],
  categories_rejected TEXT[],
  source_page TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT c.id, c.consent_version, c.policy_version, c.categories_accepted,
         c.categories_rejected, c.source_page, c.created_at
  FROM public.cookie_consent_logs c
  WHERE c.user_id = auth.uid()
  ORDER BY c.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- submit_data_subject_request
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.submit_data_subject_request(
  p_request_type TEXT,
  p_details TEXT DEFAULT NULL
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

  INSERT INTO public.data_subject_requests (
    user_id, request_type, details, status
  ) VALUES (
    v_user_id, p_request_type, p_details, 'pending'
  ) RETURNING id INTO v_request_id;

  RETURN jsonb_build_object('success', true, 'request_id', v_request_id);
END;
$$;

-- ---------------------------------------------------------------------------
-- get_my_data_subject_requests
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_data_subject_requests()
RETURNS TABLE (
  id UUID,
  request_type TEXT,
  status TEXT,
  details TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT r.id, r.request_type, r.status, r.details, r.admin_notes, r.created_at
  FROM public.data_subject_requests r
  WHERE r.user_id = auth.uid()
  ORDER BY r.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- get_data_subject_requests_for_admin
-- Super Admin only.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_data_subject_requests_for_admin()
RETURNS TABLE (
  id UUID,
  user_id UUID,
  request_type TEXT,
  status TEXT,
  details TEXT,
  admin_notes TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Super Admin only';
  END IF;

  RETURN QUERY
  SELECT r.id, r.user_id, r.request_type, r.status, r.details, r.admin_notes, r.created_at
  FROM public.data_subject_requests r
  ORDER BY r.created_at DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- update_data_subject_request
-- Super Admin only.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_data_subject_request(
  p_request_id UUID,
  p_status TEXT,
  p_admin_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);
  IF v_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only');
  END IF;

  UPDATE public.data_subject_requests
  SET status = p_status,
      admin_notes = p_admin_notes,
      completed_at = CASE WHEN p_status IN ('completed','rejected') THEN NOW() ELSE completed_at END,
      updated_at = NOW()
  WHERE id = p_request_id;

  RETURN jsonb_build_object('success', true);
END;
$$;

-- ============================================================================
-- 8. GRANTS
-- ============================================================================

GRANT EXECUTE ON FUNCTION public.request_module_export(TEXT, TEXT, TEXT, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_export_request(UUID, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.execute_approved_export(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_export_requests_for_approval() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_export_requests() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_export_audit_logs() TO authenticated;
GRANT EXECUTE ON FUNCTION public.deny_full_export_attempt(TEXT, TEXT, TEXT, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.log_cookie_consent(TEXT, TEXT, TEXT, TEXT[], TEXT[], TEXT, TEXT, TEXT) TO authenticated, anon;
GRANT EXECUTE ON FUNCTION public.get_my_cookie_consent_history() TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_data_subject_request(TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_data_subject_requests() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_data_subject_requests_for_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_data_subject_request(UUID, TEXT, TEXT) TO authenticated;

COMMIT;
