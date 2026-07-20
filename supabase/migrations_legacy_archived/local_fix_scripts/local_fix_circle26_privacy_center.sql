-- CIRCLE-26 Privacy Center local compatibility patch
-- Extracted from supabase/main_schema.sql
-- Applies missing tables, constraints, indexes, RLS policies, grants and RPCs

BEGIN;

-- Ensure pgcrypto is available for gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Drop any existing target tables that may have an incompatible shape
DROP TABLE IF EXISTS public.account_deletion_requests CASCADE;
DROP TABLE IF EXISTS public.consent_versions CASCADE;
DROP TABLE IF EXISTS public.cookie_consent_logs CASCADE;
DROP TABLE IF EXISTS public.data_subject_requests CASCADE;
DROP TABLE IF EXISTS public.export_audit_logs CASCADE;
DROP TABLE IF EXISTS public.export_requests CASCADE;
DROP TABLE IF EXISTS public.privacy_consents CASCADE;
DROP TABLE IF EXISTS public.privacy_incidents CASCADE;
DROP TABLE IF EXISTS public.retention_policies CASCADE;
DROP TABLE IF EXISTS public.sub_processors CASCADE;
DROP TABLE IF EXISTS public.user_data_exports CASCADE;

-- Helper functions required by triggers/RLS/RPCs

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END $$;

ALTER FUNCTION public.set_updated_at() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM anon;
GRANT ALL ON FUNCTION public.set_updated_at() TO authenticated;
GRANT ALL ON FUNCTION public.set_updated_at() TO service_role;

CREATE OR REPLACE FUNCTION public.tg_set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $$
begin
  new.updated_at := now();
  return new;
end$$;

ALTER FUNCTION public.tg_set_updated_at() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.tg_set_updated_at() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.tg_set_updated_at() FROM anon;
GRANT ALL ON FUNCTION public.tg_set_updated_at() TO authenticated;
GRANT ALL ON FUNCTION public.tg_set_updated_at() TO service_role;

CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = 'super_admin'
  );
$$;

ALTER FUNCTION public.is_super_admin() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_super_admin() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_super_admin() FROM anon;
GRANT ALL ON FUNCTION public.is_super_admin() TO authenticated;
GRANT ALL ON FUNCTION public.is_super_admin() TO service_role;

CREATE OR REPLACE FUNCTION public.is_super_admin("uid" uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = uid AND role = 'super_admin'
  );
$$;

ALTER FUNCTION public.is_super_admin("uid" uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_super_admin("uid" uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_super_admin("uid" uuid) FROM anon;
GRANT ALL ON FUNCTION public.is_super_admin("uid" uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_super_admin("uid" uuid) TO service_role;

CREATE OR REPLACE FUNCTION public.get_user_role_safe("p_user_id" uuid)
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT role FROM public.profiles WHERE id = p_user_id;
$$;

ALTER FUNCTION public.get_user_role_safe("p_user_id" uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_user_role_safe("p_user_id" uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_user_role_safe("p_user_id" uuid) FROM anon;
GRANT ALL ON FUNCTION public.get_user_role_safe("p_user_id" uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_user_role_safe("p_user_id" uuid) TO service_role;

-- Tables

CREATE TABLE IF NOT EXISTS public.account_deletion_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid DEFAULT auth.uid() NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    reason text,
    requested_at timestamp with time zone DEFAULT now(),
    completed_at timestamp with time zone,
    initiated_by text DEFAULT 'user_self'::text NOT NULL,
    admin_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT account_deletion_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'completed'::text, 'cancelled'::text])))
);
ALTER TABLE public.account_deletion_requests OWNER TO postgres;

CREATE TABLE IF NOT EXISTS public.consent_versions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    policy_type text NOT NULL,
    version text NOT NULL,
    published_at timestamp with time zone DEFAULT now() NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    summary text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    retention_until timestamp with time zone,
    CONSTRAINT consent_versions_policy_type_check CHECK ((policy_type = ANY (ARRAY['privacy'::text, 'terms'::text, 'cookies'::text, 'dpa'::text, 'retention'::text])))
);
ALTER TABLE public.consent_versions OWNER TO postgres;
COMMENT ON TABLE public.consent_versions IS 'Published versions of consent policies.';

CREATE TABLE IF NOT EXISTS public.cookie_consent_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    anonymous_session_id text,
    consent_version text NOT NULL,
    policy_version text NOT NULL,
    categories_accepted text[] DEFAULT '{}'::text[] NOT NULL,
    categories_rejected text[] DEFAULT '{}'::text[] NOT NULL,
    source_page text,
    ip_address_hash text,
    user_agent_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.cookie_consent_logs OWNER TO postgres;
COMMENT ON TABLE public.cookie_consent_logs IS 'Cookie consent choices with hashed identifiers only.';

CREATE TABLE IF NOT EXISTS public.data_subject_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    request_type text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    details text,
    admin_notes text,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    grievance_deadline timestamp with time zone,
    grievance_status text DEFAULT 'pending'::text,
    grievance_resolved_at timestamp with time zone,
    nomination_contact jsonb,
    CONSTRAINT data_subject_requests_request_type_check CHECK ((request_type = ANY (ARRAY['access'::text, 'correction'::text, 'deletion'::text, 'portability'::text, 'restriction'::text, 'objection'::text, 'withdraw_consent'::text]))),
    CONSTRAINT data_subject_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'in_progress'::text, 'completed'::text, 'rejected'::text]))),
    CONSTRAINT dsr_admin_notes_length_check CHECK (((admin_notes IS NULL) OR (length(admin_notes) <= 10000)))
);
ALTER TABLE public.data_subject_requests OWNER TO postgres;
COMMENT ON TABLE public.data_subject_requests IS 'Data subject / data principal rights requests.';

CREATE TABLE IF NOT EXISTS public.export_audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid NOT NULL,
    actor_role text NOT NULL,
    action text NOT NULL,
    module text NOT NULL,
    export_scope text NOT NULL,
    filters jsonb DEFAULT '{}'::jsonb,
    estimated_row_count integer,
    reason text,
    approval_status text DEFAULT 'not_required'::text NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    file_path text,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    CONSTRAINT export_audit_logs_action_check CHECK ((action = ANY (ARRAY['requested'::text, 'approved'::text, 'rejected'::text, 'executed'::text, 'downloaded'::text, 'expired'::text, 'denied'::text]))),
    CONSTRAINT export_audit_logs_approval_status_check CHECK ((approval_status = ANY (ARRAY['not_required'::text, 'pending'::text, 'approved'::text, 'rejected'::text])))
);
ALTER TABLE public.export_audit_logs OWNER TO postgres;
COMMENT ON TABLE public.export_audit_logs IS 'Immutable audit trail for all export actions.';

CREATE TABLE IF NOT EXISTS public.export_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    requester_id uuid NOT NULL,
    requester_role text NOT NULL,
    module text NOT NULL,
    scope text NOT NULL,
    reason text NOT NULL,
    filters jsonb DEFAULT '{}'::jsonb,
    estimated_row_count integer,
    sensitive_fields_included text[] DEFAULT '{}'::text[],
    status text DEFAULT 'pending'::text NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    executed_at timestamp with time zone,
    file_path text,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    CONSTRAINT export_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'executed'::text, 'expired'::text])))
);
ALTER TABLE public.export_requests OWNER TO postgres;
COMMENT ON TABLE public.export_requests IS 'Requests for admin/PO exports; Super Admin approves/rejects.';

CREATE TABLE IF NOT EXISTS public.privacy_consents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    consent_type text NOT NULL,
    granted boolean DEFAULT false NOT NULL,
    consent_version text NOT NULL,
    source text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT privacy_consents_consent_type_check CHECK ((consent_type = ANY (ARRAY['terms'::text, 'privacy_policy'::text, 'cookies'::text, 'analytics'::text, 'marketing'::text, 'third_party_integrations'::text, 'directory_visibility'::text, 'communications'::text])))
);
ALTER TABLE public.privacy_consents OWNER TO postgres;
COMMENT ON TABLE public.privacy_consents IS 'Granular privacy consents per user.';

CREATE TABLE IF NOT EXISTS public.privacy_incidents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    incident_type text NOT NULL,
    severity text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    summary text NOT NULL,
    details text,
    affected_users_count integer,
    reported_by uuid,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT privacy_incidents_incident_type_check CHECK ((incident_type = ANY (ARRAY['breach'::text, 'unauthorized_access'::text, 'data_leak'::text, 'third_party_failure'::text, 'other'::text]))),
    CONSTRAINT privacy_incidents_severity_check CHECK ((severity = ANY (ARRAY['critical'::text, 'high'::text, 'medium'::text, 'low'::text]))),
    CONSTRAINT privacy_incidents_status_check CHECK ((status = ANY (ARRAY['open'::text, 'contained'::text, 'resolved'::text, 'closed'::text])))
);
ALTER TABLE public.privacy_incidents OWNER TO postgres;
COMMENT ON TABLE public.privacy_incidents IS 'Privacy breach and incident records.';

CREATE TABLE IF NOT EXISTS public.retention_policies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    module text NOT NULL,
    retention_period text NOT NULL,
    deletion_action text NOT NULL,
    legal_basis text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    description text
);
ALTER TABLE public.retention_policies OWNER TO postgres;
COMMENT ON TABLE public.retention_policies IS 'Data retention schedule per module.';

CREATE TABLE IF NOT EXISTS public.sub_processors (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    category text NOT NULL,
    description text,
    location text,
    dpa_url text,
    dpa_signed boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.sub_processors OWNER TO postgres;
COMMENT ON TABLE public.sub_processors IS 'Sub-processor registry for privacy documentation.';

-- Dependency for request_my_data_export / get_my_export_download_url
CREATE TABLE IF NOT EXISTS public.user_data_exports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now(),
    status text DEFAULT 'pending'::text,
    file_path text,
    file_size_bytes integer,
    expires_at timestamp with time zone DEFAULT (now() + '7 days'::interval),
    completed_at timestamp with time zone,
    metadata jsonb DEFAULT '{}'::jsonb,
    export_status text DEFAULT 'pending'::text,
    storage_path text,
    download_link text,
    expiry_date timestamp with time zone,
    file_size bigint,
    processing_started_at timestamp with time zone,
    processing_completed_at timestamp with time zone,
    CONSTRAINT user_data_exports_export_status_check CHECK ((export_status = ANY (ARRAY['pending'::text, 'processing'::text, 'ready'::text, 'expired'::text]))),
    CONSTRAINT user_data_exports_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'ready'::text, 'expired'::text])))
);
ALTER TABLE public.user_data_exports OWNER TO postgres;
COMMENT ON TABLE public.user_data_exports IS 'Tracks user data export requests for GDPR compliance';
COMMENT ON COLUMN public.user_data_exports.file_path IS 'Storage path in user-exports bucket';

-- Primary keys and unique constraints
ALTER TABLE ONLY public.account_deletion_requests ADD CONSTRAINT account_deletion_requests_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.consent_versions ADD CONSTRAINT consent_versions_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.consent_versions ADD CONSTRAINT consent_versions_policy_type_version_key UNIQUE (policy_type, version);
ALTER TABLE ONLY public.cookie_consent_logs ADD CONSTRAINT cookie_consent_logs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.data_subject_requests ADD CONSTRAINT data_subject_requests_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.export_audit_logs ADD CONSTRAINT export_audit_logs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.export_requests ADD CONSTRAINT export_requests_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.privacy_consents ADD CONSTRAINT privacy_consents_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.privacy_consents ADD CONSTRAINT privacy_consents_user_id_consent_type_key UNIQUE (user_id, consent_type);
ALTER TABLE ONLY public.privacy_incidents ADD CONSTRAINT privacy_incidents_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.retention_policies ADD CONSTRAINT retention_policies_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.retention_policies ADD CONSTRAINT retention_policies_module_key UNIQUE (module);
ALTER TABLE ONLY public.sub_processors ADD CONSTRAINT sub_processors_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.user_data_exports ADD CONSTRAINT user_data_exports_pkey PRIMARY KEY (id);

-- Foreign keys
ALTER TABLE ONLY public.account_deletion_requests
    ADD CONSTRAINT account_deletion_requests_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.account_deletion_requests
    ADD CONSTRAINT account_deletion_requests_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.cookie_consent_logs
    ADD CONSTRAINT cookie_consent_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.data_subject_requests
    ADD CONSTRAINT data_subject_requests_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.export_audit_logs
    ADD CONSTRAINT export_audit_logs_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.export_audit_logs
    ADD CONSTRAINT export_audit_logs_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.export_requests
    ADD CONSTRAINT export_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.export_requests
    ADD CONSTRAINT export_requests_requester_id_fkey FOREIGN KEY (requester_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.privacy_consents
    ADD CONSTRAINT privacy_consents_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.privacy_incidents
    ADD CONSTRAINT privacy_incidents_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.user_data_exports
    ADD CONSTRAINT fk_user_data_exports_user_id FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_data_exports
    ADD CONSTRAINT user_data_exports_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- Indexes
CREATE INDEX IF NOT EXISTS idx_account_deletion_requests_admin_id ON public.account_deletion_requests USING btree (admin_id);
CREATE INDEX IF NOT EXISTS idx_cookie_consent_logs_user_created ON public.cookie_consent_logs USING btree (user_id, created_at);
CREATE INDEX IF NOT EXISTS idx_cookie_consent_logs_user_id ON public.cookie_consent_logs USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_data_subject_requests_user_id ON public.data_subject_requests USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_data_subject_requests_user_status ON public.data_subject_requests USING btree (user_id, status);
CREATE INDEX IF NOT EXISTS idx_deletion_requests_user ON public.account_deletion_requests USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_export_audit_logs_actor_created ON public.export_audit_logs USING btree (actor_id, created_at);
CREATE INDEX IF NOT EXISTS idx_export_audit_logs_actor_id ON public.export_audit_logs USING btree (actor_id);
CREATE INDEX IF NOT EXISTS idx_export_audit_logs_approved_by ON public.export_audit_logs USING btree (approved_by);
CREATE INDEX IF NOT EXISTS idx_export_audit_logs_tenant_id ON public.export_audit_logs USING btree (tenant_id);
CREATE INDEX IF NOT EXISTS idx_export_requests_approved_by ON public.export_requests USING btree (approved_by);
CREATE INDEX IF NOT EXISTS idx_export_requests_requester_id ON public.export_requests USING btree (requester_id);
CREATE INDEX IF NOT EXISTS idx_export_requests_requester_status ON public.export_requests USING btree (requester_id, status);
CREATE INDEX IF NOT EXISTS idx_export_requests_tenant_id ON public.export_requests USING btree (tenant_id);
CREATE INDEX IF NOT EXISTS idx_privacy_consents_user_id ON public.privacy_consents USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_privacy_incidents_reported_by ON public.privacy_incidents USING btree (reported_by);
CREATE INDEX IF NOT EXISTS idx_user_data_exports_status ON public.user_data_exports USING btree (status);
CREATE INDEX IF NOT EXISTS idx_user_data_exports_user_id ON public.user_data_exports USING btree (user_id);

-- Enable RLS
ALTER TABLE public.account_deletion_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consent_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cookie_consent_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.data_subject_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.export_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.export_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.privacy_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.privacy_incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.retention_policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sub_processors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_data_exports ENABLE ROW LEVEL SECURITY;

-- RLS policies
DROP POLICY IF EXISTS deletion_requests_user ON public.account_deletion_requests;
CREATE POLICY deletion_requests_user ON public.account_deletion_requests TO authenticated USING (((user_id = (SELECT auth.uid() AS uid)) OR public.is_platform_admin((SELECT auth.uid() AS uid))));

DROP POLICY IF EXISTS consent_versions_select_authenticated ON public.consent_versions;
CREATE POLICY consent_versions_select_authenticated ON public.consent_versions FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS consent_versions_write_super_admin ON public.consent_versions;
CREATE POLICY consent_versions_write_super_admin ON public.consent_versions TO authenticated USING (public.is_super_admin((SELECT auth.uid() AS uid))) WITH CHECK (public.is_super_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS cookie_consent_logs_insert ON public.cookie_consent_logs;
CREATE POLICY cookie_consent_logs_insert ON public.cookie_consent_logs FOR INSERT TO authenticated, anon WITH CHECK (((user_id = (SELECT auth.uid() AS uid)) OR (((SELECT auth.uid() AS uid) IS NULL) AND (user_id IS NULL))));

DROP POLICY IF EXISTS cookie_consent_logs_select_own_or_super_admin ON public.cookie_consent_logs;
CREATE POLICY cookie_consent_logs_select_own_or_super_admin ON public.cookie_consent_logs FOR SELECT TO authenticated USING (((user_id = (SELECT auth.uid() AS uid)) OR public.is_super_admin((SELECT auth.uid() AS uid))));

DROP POLICY IF EXISTS data_subject_requests_insert_own ON public.data_subject_requests;
CREATE POLICY data_subject_requests_insert_own ON public.data_subject_requests FOR INSERT TO authenticated WITH CHECK ((user_id = (SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS data_subject_requests_select_own_or_super_admin ON public.data_subject_requests;
CREATE POLICY data_subject_requests_select_own_or_super_admin ON public.data_subject_requests FOR SELECT TO authenticated USING (((user_id = (SELECT auth.uid() AS uid)) OR public.is_super_admin((SELECT auth.uid() AS uid))));

DROP POLICY IF EXISTS data_subject_requests_update_super_admin ON public.data_subject_requests;
CREATE POLICY data_subject_requests_update_super_admin ON public.data_subject_requests FOR UPDATE TO authenticated USING (public.is_super_admin((SELECT auth.uid() AS uid))) WITH CHECK (public.is_super_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS export_audit_logs_tenant_delete ON public.export_audit_logs;
CREATE POLICY export_audit_logs_tenant_delete ON public.export_audit_logs FOR DELETE TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));

DROP POLICY IF EXISTS export_audit_logs_tenant_insert ON public.export_audit_logs;
CREATE POLICY export_audit_logs_tenant_insert ON public.export_audit_logs FOR INSERT TO authenticated WITH CHECK ((tenant_id = public.current_tenant_id()));

DROP POLICY IF EXISTS export_audit_logs_tenant_select ON public.export_audit_logs;
CREATE POLICY export_audit_logs_tenant_select ON public.export_audit_logs FOR SELECT TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));

DROP POLICY IF EXISTS export_audit_logs_tenant_update ON public.export_audit_logs;
CREATE POLICY export_audit_logs_tenant_update ON public.export_audit_logs FOR UPDATE TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())) WITH CHECK ((tenant_id = public.current_tenant_id()));

DROP POLICY IF EXISTS export_requests_tenant_delete ON public.export_requests;
CREATE POLICY export_requests_tenant_delete ON public.export_requests FOR DELETE TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));

DROP POLICY IF EXISTS export_requests_tenant_insert ON public.export_requests;
CREATE POLICY export_requests_tenant_insert ON public.export_requests FOR INSERT TO authenticated WITH CHECK ((tenant_id = public.current_tenant_id()));

DROP POLICY IF EXISTS export_requests_tenant_select ON public.export_requests;
CREATE POLICY export_requests_tenant_select ON public.export_requests FOR SELECT TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()));

DROP POLICY IF EXISTS export_requests_tenant_update ON public.export_requests;
CREATE POLICY export_requests_tenant_update ON public.export_requests FOR UPDATE TO authenticated USING (((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())) WITH CHECK ((tenant_id = public.current_tenant_id()));

DROP POLICY IF EXISTS privacy_consents_insert_own ON public.privacy_consents;
CREATE POLICY privacy_consents_insert_own ON public.privacy_consents FOR INSERT TO authenticated WITH CHECK ((user_id = (SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS privacy_consents_select_own_or_super_admin ON public.privacy_consents;
CREATE POLICY privacy_consents_select_own_or_super_admin ON public.privacy_consents FOR SELECT TO authenticated USING (((user_id = (SELECT auth.uid() AS uid)) OR public.is_super_admin((SELECT auth.uid() AS uid))));

DROP POLICY IF EXISTS privacy_consents_update_own ON public.privacy_consents;
CREATE POLICY privacy_consents_update_own ON public.privacy_consents FOR UPDATE TO authenticated USING ((user_id = (SELECT auth.uid() AS uid))) WITH CHECK ((user_id = (SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS privacy_incidents_select_admin ON public.privacy_incidents;
CREATE POLICY privacy_incidents_select_admin ON public.privacy_incidents FOR SELECT TO authenticated USING (public.is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS privacy_incidents_write_admin ON public.privacy_incidents;
CREATE POLICY privacy_incidents_write_admin ON public.privacy_incidents TO authenticated USING (public.is_platform_admin((SELECT auth.uid() AS uid))) WITH CHECK (public.is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS retention_policies_select_public ON public.retention_policies;
CREATE POLICY retention_policies_select_public ON public.retention_policies FOR SELECT TO authenticated, anon USING ((is_active = true));

DROP POLICY IF EXISTS retention_policies_write_super_admin ON public.retention_policies;
CREATE POLICY retention_policies_write_super_admin ON public.retention_policies TO authenticated USING (public.is_super_admin((SELECT auth.uid() AS uid))) WITH CHECK (public.is_super_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS sub_processors_select_public ON public.sub_processors;
CREATE POLICY sub_processors_select_public ON public.sub_processors FOR SELECT TO authenticated, anon USING ((is_active = true));

DROP POLICY IF EXISTS sub_processors_write_super_admin ON public.sub_processors;
CREATE POLICY sub_processors_write_super_admin ON public.sub_processors TO authenticated USING (public.is_super_admin((SELECT auth.uid() AS uid))) WITH CHECK (public.is_super_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS user_data_exports_insert_own ON public.user_data_exports;
CREATE POLICY user_data_exports_insert_own ON public.user_data_exports FOR INSERT TO authenticated WITH CHECK ((user_id = (SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS user_data_exports_select_own ON public.user_data_exports;
CREATE POLICY user_data_exports_select_own ON public.user_data_exports FOR SELECT TO authenticated USING ((user_id = (SELECT auth.uid() AS uid)));

-- Table grants
GRANT ALL ON TABLE public.account_deletion_requests TO authenticated;
GRANT ALL ON TABLE public.account_deletion_requests TO service_role;
GRANT SELECT ON TABLE public.account_deletion_requests TO anon;

GRANT ALL ON TABLE public.consent_versions TO authenticated;
GRANT ALL ON TABLE public.consent_versions TO service_role;
GRANT SELECT ON TABLE public.consent_versions TO anon;

GRANT ALL ON TABLE public.cookie_consent_logs TO authenticated;
GRANT ALL ON TABLE public.cookie_consent_logs TO service_role;
GRANT SELECT ON TABLE public.cookie_consent_logs TO anon;

GRANT ALL ON TABLE public.data_subject_requests TO authenticated;
GRANT ALL ON TABLE public.data_subject_requests TO service_role;
GRANT SELECT ON TABLE public.data_subject_requests TO anon;

GRANT ALL ON TABLE public.export_audit_logs TO authenticated;
GRANT ALL ON TABLE public.export_audit_logs TO service_role;
GRANT SELECT ON TABLE public.export_audit_logs TO anon;

GRANT ALL ON TABLE public.export_requests TO authenticated;
GRANT ALL ON TABLE public.export_requests TO service_role;
GRANT SELECT ON TABLE public.export_requests TO anon;

GRANT ALL ON TABLE public.privacy_consents TO authenticated;
GRANT ALL ON TABLE public.privacy_consents TO service_role;
GRANT SELECT ON TABLE public.privacy_consents TO anon;

GRANT ALL ON TABLE public.privacy_incidents TO authenticated;
GRANT ALL ON TABLE public.privacy_incidents TO service_role;
GRANT SELECT ON TABLE public.privacy_incidents TO anon;

GRANT ALL ON TABLE public.retention_policies TO authenticated;
GRANT ALL ON TABLE public.retention_policies TO service_role;
GRANT SELECT ON TABLE public.retention_policies TO anon;

GRANT ALL ON TABLE public.sub_processors TO authenticated;
GRANT ALL ON TABLE public.sub_processors TO service_role;
GRANT SELECT ON TABLE public.sub_processors TO anon;

GRANT ALL ON TABLE public.user_data_exports TO authenticated;
GRANT ALL ON TABLE public.user_data_exports TO service_role;
GRANT SELECT ON TABLE public.user_data_exports TO anon;

-- RPC definitions

CREATE OR REPLACE FUNCTION public.get_data_subject_requests_for_admin()
RETURNS TABLE(id uuid, user_id uuid, request_type text, status text, details text, admin_notes text, created_at timestamp with time zone)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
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
ALTER FUNCTION public.get_data_subject_requests_for_admin() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_data_subject_requests_for_admin() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_data_subject_requests_for_admin() FROM anon;
GRANT ALL ON FUNCTION public.get_data_subject_requests_for_admin() TO authenticated;
GRANT ALL ON FUNCTION public.get_data_subject_requests_for_admin() TO service_role;

CREATE OR REPLACE FUNCTION public.get_my_cookie_consent_history()
RETURNS TABLE(id uuid, consent_version text, policy_version text, categories_accepted text[], categories_rejected text[], source_page text, created_at timestamp with time zone)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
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
ALTER FUNCTION public.get_my_cookie_consent_history() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_my_cookie_consent_history() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_my_cookie_consent_history() FROM anon;
GRANT ALL ON FUNCTION public.get_my_cookie_consent_history() TO authenticated;
GRANT ALL ON FUNCTION public.get_my_cookie_consent_history() TO service_role;

CREATE OR REPLACE FUNCTION public.get_my_data_subject_requests()
RETURNS TABLE(id uuid, request_type text, status text, details text, admin_notes text, created_at timestamp with time zone)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  RETURN QUERY
  SELECT r.id, r.request_type, r.status, r.details, r.admin_notes, r.created_at
  FROM public.data_subject_requests r
  WHERE r.user_id = auth.uid()
  ORDER BY r.created_at DESC;
END;
$$;
ALTER FUNCTION public.get_my_data_subject_requests() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_my_data_subject_requests() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_my_data_subject_requests() FROM anon;
GRANT ALL ON FUNCTION public.get_my_data_subject_requests() TO authenticated;
GRANT ALL ON FUNCTION public.get_my_data_subject_requests() TO service_role;

CREATE OR REPLACE FUNCTION public.get_my_export_download_url("p_export_id" uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_export RECORD;
  v_user_id UUID := auth.uid();
BEGIN
  SELECT * INTO v_export
  FROM public.user_data_exports
  WHERE id = p_export_id AND user_id = v_user_id;

  IF v_export IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Export not found');
  END IF;

  IF v_export.status != 'ready' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Export is not ready yet', 'status', v_export.status);
  END IF;

  IF v_export.expires_at < NOW() THEN
    UPDATE public.user_data_exports
    SET status = 'expired'
    WHERE id = p_export_id;

    RETURN jsonb_build_object('success', false, 'error', 'Export link has expired. Please request a new export.');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'export_id', v_export.id,
    'status', v_export.status,
    'requested_at', v_export.requested_at,
    'expires_at', v_export.expires_at,
    'data', v_export.metadata->'data'
  );
END;
$$;
ALTER FUNCTION public.get_my_export_download_url("p_export_id" uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_my_export_download_url("p_export_id" uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_my_export_download_url("p_export_id" uuid) FROM anon;
GRANT ALL ON FUNCTION public.get_my_export_download_url("p_export_id" uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_my_export_download_url("p_export_id" uuid) TO service_role;

CREATE OR REPLACE FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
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
ALTER FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
) FROM anon;
GRANT ALL ON FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
) TO authenticated;
GRANT ALL ON FUNCTION public.log_cookie_consent(
  "p_anonymous_session_id" text,
  "p_consent_version" text,
  "p_policy_version" text,
  "p_categories_accepted" text[],
  "p_categories_rejected" text[],
  "p_source_page" text,
  "p_ip_address_hash" text,
  "p_user_agent_hash" text
) TO service_role;

CREATE OR REPLACE FUNCTION public.request_my_data_export()
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_export_id UUID;
  v_existing_export_id UUID;
  v_profile_data JSONB;
  v_applications_data JSONB;
  v_connections_data JSONB;
  v_event_registrations_data JSONB;
  v_mentorships_data JSONB;
  v_groups_data JSONB;
  v_dm_messages_data JSONB;
  v_news_comments_data JSONB;
  v_support_tickets_data JSONB;
  v_sessions_history_data JSONB;
  v_giving_contributions_data JSONB;
  v_privacy_consents_data JSONB;
  v_full_export JSONB;
  v_file_path TEXT;
  v_file_size INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Check if user has a recent export (< 24 hours old)
  SELECT id INTO v_existing_export_id
  FROM public.user_data_exports
  WHERE user_id = v_user_id
    AND status = 'ready'
    AND requested_at > NOW() - INTERVAL '24 hours'
    AND expires_at > NOW()
  ORDER BY requested_at DESC
  LIMIT 1;

  IF v_existing_export_id IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', true,
      'export_id', v_existing_export_id,
      'status', 'ready',
      'message', 'A recent export is available. You can request a new one after 24 hours.',
      'existing', true
    );
  END IF;

  INSERT INTO public.user_data_exports (user_id, status)
  VALUES (v_user_id, 'processing')
  RETURNING id INTO v_export_id;

  -- Profile data
  SELECT jsonb_build_object(
    'id', p.id, 'email', u.email, 'full_name', p.full_name,
    'first_name', p.first_name, 'last_name', p.last_name,
    'batch', p.batch, 'department', p.department, 'location', p.location,
    'bio', p.bio, 'phone', p.phone, 'linkedin_url', p.linkedin_url,
    'github_url', p.github_url, 'website', p.website,
    'created_at', p.created_at, 'updated_at', p.updated_at,
    'role', p.role, 'approval_status', p.approval_status
  )
  INTO v_profile_data
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  WHERE p.id = v_user_id;

  -- Job applications
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', ja.id, 'job_id', ja.job_id, 'status', ja.status,
    'created_at', ja.created_at, 'updated_at', ja.updated_at,
    'rejection_reason', ja.rejection_reason, 'job_title', j.title, 'company_name', j.company_name
  )), '[]'::jsonb)
  INTO v_applications_data
  FROM public.job_applications ja
  LEFT JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.applicant_id = v_user_id;

  -- Connections
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', c.id, 'status', c.status, 'created_at', c.created_at,
    'direction', CASE WHEN c.requester_id = v_user_id THEN 'sent' ELSE 'received' END
  )), '[]'::jsonb)
  INTO v_connections_data
  FROM public.connections c
  WHERE c.requester_id = v_user_id OR c.recipient_id = v_user_id;

  -- Event registrations
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', ea.id, 'event_id', ea.event_id, 'status', ea.status,
    'event_title', e.title, 'event_date', e.event_date
  )), '[]'::jsonb)
  INTO v_event_registrations_data
  FROM public.event_attendees ea
  LEFT JOIN public.events e ON e.id = ea.event_id
  WHERE ea.user_id = v_user_id OR ea.attendee_id = v_user_id;

  -- Mentorships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', mr.id, 'status', mr.status, 'request_message', mr.request_message,
    'created_at', mr.created_at,
    'role', CASE WHEN mr.mentor_id = v_user_id THEN 'mentor' ELSE 'mentee' END
  )), '[]'::jsonb)
  INTO v_mentorships_data
  FROM public.mentorship_requests mr
  WHERE mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id;

  -- Group memberships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', gm.id, 'group_id', gm.group_id, 'role', gm.role,
    'joined_at', gm.joined_at, 'group_name', g.name
  )), '[]'::jsonb)
  INTO v_groups_data
  FROM public.group_members gm
  LEFT JOIN public.groups g ON g.id = gm.group_id
  WHERE gm.user_id = v_user_id;

  -- DM messages (GDPR: include user's messages)
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', dm.id, 'thread_id', dm.thread_id, 'content', dm.content,
      'created_at', dm.created_at
    )), '[]'::jsonb)
    INTO v_dm_messages_data
    FROM public.dm_messages dm
    WHERE dm.sender_id = v_user_id;
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_dm_messages_data := '[]'::jsonb;
  END;

  -- News comments
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', nc.id, 'news_id', nc.news_id, 'content', nc.content,
      'created_at', nc.created_at
    )), '[]'::jsonb)
    INTO v_news_comments_data
    FROM public.news_comments nc
    WHERE nc.user_id = v_user_id;
  EXCEPTION WHEN undefined_table THEN
    v_news_comments_data := '[]'::jsonb;
  END;

  -- Support tickets
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', st.id, 'subject', st.subject, 'description', st.description,
      'status', st.status, 'created_at', st.created_at
    )), '[]'::jsonb)
    INTO v_support_tickets_data
    FROM public.support_tickets st
    WHERE st.user_id = v_user_id;
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_support_tickets_data := '[]'::jsonb;
  END;

  -- Session history
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', sh.id, 'scheduled_start_time', sh.scheduled_start_time,
      'duration_minutes', sh.duration_minutes, 'session_notes', sh.session_notes,
      'session_status', sh.session_status
    )), '[]'::jsonb)
    INTO v_sessions_history_data
    FROM public.sessions_history sh
    WHERE sh.mentor_id = v_user_id OR sh.mentee_id = v_user_id;
  EXCEPTION WHEN undefined_table THEN
    v_sessions_history_data := '[]'::jsonb;
  END;

  -- Alumni giving contributions
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', agc.id, 'amount', agc.amount, 'currency', agc.currency,
      'status', agc.status, 'is_anonymous', agc.is_anonymous,
      'contributor_note', agc.contributor_note, 'submitted_at', agc.submitted_at
    )), '[]'::jsonb)
    INTO v_giving_contributions_data
    FROM public.alumni_giving_contributions agc
    WHERE agc.contributor_id = v_user_id;
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_giving_contributions_data := '[]'::jsonb;
  END;

  -- Privacy consents
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', pc.id, 'consent_type', pc.consent_type, 'granted', pc.granted,
      'consent_version', pc.consent_version, 'created_at', pc.created_at
    )), '[]'::jsonb)
    INTO v_privacy_consents_data
    FROM public.privacy_consents pc
    WHERE pc.user_id = v_user_id;
  EXCEPTION WHEN undefined_table THEN
    v_privacy_consents_data := '[]'::jsonb;
  END;

  -- Combine all data
  v_full_export := jsonb_build_object(
    'export_info', jsonb_build_object(
      'export_id', v_export_id, 'user_id', v_user_id, 'requested_at', NOW(),
      'platform', 'ForgeCircle Alumni Platform', 'version', '2.0',
      'legal_basis', 'GDPR Article 15 / DPDP Section 11'
    ),
    'profile', COALESCE(v_profile_data, '{}'::jsonb),
    'job_applications', v_applications_data,
    'connections', v_connections_data,
    'event_registrations', v_event_registrations_data,
    'mentorships', v_mentorships_data,
    'groups_memberships', v_groups_data,
    'dm_messages', v_dm_messages_data,
    'news_comments', v_news_comments_data,
    'support_tickets', v_support_tickets_data,
    'sessions_history', v_sessions_history_data,
    'alumni_giving_contributions', v_giving_contributions_data,
    'privacy_consents', v_privacy_consents_data,
    'export_schema', jsonb_build_object(
      'profile', 'User profile information',
      'job_applications', 'Jobs applied to and statuses',
      'connections', 'Connection requests',
      'event_registrations', 'Event registrations',
      'mentorships', 'Mentorship requests and relationships',
      'groups_memberships', 'Group memberships',
      'dm_messages', 'Direct messages sent by user',
      'news_comments', 'Comments on news articles',
      'support_tickets', 'Support tickets',
      'sessions_history', 'Mentorship session history',
      'alumni_giving_contributions', 'Alumni giving contributions',
      'privacy_consents', 'Privacy consent history'
    )
  );

  v_file_size := pg_column_size(v_full_export);
  v_file_path := v_user_id::text || '/' || v_export_id::text || '.json';

  UPDATE public.user_data_exports
  SET status = 'ready',
      file_path = v_file_path,
      file_size_bytes = v_file_size,
      completed_at = NOW(),
      expires_at = NOW() + INTERVAL '7 days',
      metadata = jsonb_build_object('data', v_full_export, 'download_url', '/api/exports/' || v_export_id)
  WHERE id = v_export_id;

  RETURN jsonb_build_object(
    'success', true, 'export_id', v_export_id, 'status', 'ready',
    'file_path', v_file_path, 'file_size_bytes', v_file_size,
    'expires_at', NOW() + INTERVAL '7 days',
    'download_url', '/api/exports/' || v_export_id,
    'message', 'Your data export is ready. Link expires in 7 days.'
  );
END;
$$;
ALTER FUNCTION public.request_my_data_export() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.request_my_data_export() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.request_my_data_export() FROM anon;
GRANT ALL ON FUNCTION public.request_my_data_export() TO authenticated;
GRANT ALL ON FUNCTION public.request_my_data_export() TO service_role;

CREATE OR REPLACE FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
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
ALTER FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text) FROM anon;
GRANT ALL ON FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text) TO authenticated;
GRANT ALL ON FUNCTION public.submit_data_subject_request("p_request_type" text, "p_details" text) TO service_role;

CREATE OR REPLACE FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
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
ALTER FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text) FROM anon;
GRANT ALL ON FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text) TO authenticated;
GRANT ALL ON FUNCTION public.update_data_subject_request("p_request_id" uuid, "p_status" text, "p_admin_notes" text) TO service_role;

-- Feature flags
INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('privacy_center_enabled', true),
  ('gdpr_rights_enabled', true),
  ('breach_workflow_enabled', true),
  ('cookie_consent_enabled', true),
  ('consent_management_enabled', true),
  ('export_control_enabled', true),
  ('subprocessor_registry_enabled', true),
  ('retention_policy_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = EXCLUDED.enabled;

COMMIT;
