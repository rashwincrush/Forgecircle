-- Security Hardening Round 9 (2026-07-23)
-- Fixes from 8 security audit personas
--
-- P0 fixes:
--   1. Race condition: SELECT FOR UPDATE on payment confirmation functions
--   2. Race condition: advisory lock on event RSVP/attendee capacity
--   3. admin_delete_user_rpc: revoke from authenticated (grant only service_role)
--
-- P1 fixes:
--   4. Consent audit tables: add immutability trigger
--   5. revoke_oauth_tokens RPC: add OAuth token revocation capability
--   6. Maintenance mode table + RPC for incident response
--   7. GDPR breach report table + RPC for 72-hour notification workflow
--   8. Incident notifications table for user breach notification
--
-- P2 fixes:
--   9. pg_cron job for expired session cleanup

-- ============================================================================
-- P0-1: Race condition — SELECT FOR UPDATE on payment confirmation functions
-- ============================================================================

-- Drop and recreate with FOR UPDATE + idempotency guard (preserving return type)
DROP FUNCTION IF EXISTS "public"."confirm_alumni_giving_contribution"("p_contribution_id" "uuid");

CREATE OR REPLACE FUNCTION "public"."confirm_alumni_giving_contribution"("p_contribution_id" "uuid")
RETURNS "alumni_giving_contributions"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  PERFORM public.require_feature_flag('alumni_giving_enabled');

  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- P0-SEC: Lock the row to prevent race condition (double-confirmation)
  SELECT * INTO v_contribution FROM public.alumni_giving_contributions
  WHERE id = p_contribution_id
    AND (tenant_id = v_tenant OR public.is_platform_admin())
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  -- Idempotency: if already confirmed, return the row without re-processing
  IF v_contribution.status = 'confirmed' THEN
    RETURN v_contribution;
  END IF;

  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source, tenant_id
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_confirmation_attempt_blocked', 'Self-confirmation attempt blocked',
      jsonb_build_object('reason', 'Confirmer cannot confirm their own contribution'),
      'rpc', v_tenant
    );
    RETURN NULL;
  END IF;

  IF v_contribution.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm contributions with status admin_verified. Current: %', v_contribution.status;
  END IF;

  v_old_status := v_contribution.status;

  UPDATE public.alumni_giving_contributions
  SET status = 'confirmed',
      verified_by = auth.uid(),
      verified_at = now(),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role, action_code, action_label, old_values, new_values, source, tenant_id
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_confirmed', 'Contribution confirmed by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', 'confirmed', 'verified_by', auth.uid()),
    'rpc', v_tenant
  );

  RETURN v_contribution;
END;
$$;

ALTER FUNCTION "public"."confirm_alumni_giving_contribution"("uuid") OWNER TO "postgres";

-- Same fix for confirm_campaign_contribution
DROP FUNCTION IF EXISTS "public"."confirm_campaign_contribution"("p_contribution_id" "uuid");

CREATE OR REPLACE FUNCTION "public"."confirm_campaign_contribution"("p_contribution_id" "uuid")
RETURNS "campaign_contributions"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
  v_record public.campaign_contributions;
  v_campaign public.group_campaigns;
  v_old_status public.contribution_status;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  -- P0-SEC: Lock the row to prevent race condition
  SELECT * INTO v_record FROM public.campaign_contributions
  WHERE id = p_contribution_id
    AND (tenant_id = v_tenant OR public.is_platform_admin())
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  -- Idempotency: if already confirmed, return the row without re-processing
  IF v_record.status = 'confirmed' THEN
    RETURN v_record;
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = v_record.campaign_id;

  IF NOT (
    public.app_is_admin_of(auth.uid())
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  IF auth.uid() = v_record.contributor_id THEN
    RAISE EXCEPTION 'You cannot confirm your own contribution';
  END IF;

  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified contributions. Current: %', v_record.status;
  END IF;

  v_old_status := v_record.status;

  UPDATE public.campaign_contributions
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'campaign_contribution_confirmed', 'Campaign contribution confirmed',
    'group', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('contribution_id', p_contribution_id, 'campaign_id', v_record.campaign_id),
    v_tenant
  );

  RETURN v_record;
END;
$$;

ALTER FUNCTION "public"."confirm_campaign_contribution"("uuid") OWNER TO "postgres";

-- ============================================================================
-- P0-2: Event capacity race condition — advisory lock on RSVP insert
-- ============================================================================

CREATE OR REPLACE FUNCTION "public"."enforce_event_capacity_lock"()
RETURNS "trigger"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
  v_event_id uuid;
  v_max_attendees integer;
  v_current_count integer;
BEGIN
  v_event_id := NEW.event_id;

  -- Acquire transaction-scoped advisory lock on this event
  PERFORM pg_advisory_xact_lock(hashtext('event_capacity'::text) # hashtext(v_event_id::text));

  -- Get event capacity
  SELECT COALESCE(max_attendees, 0) INTO v_max_attendees
  FROM public.events
  WHERE id = v_event_id;

  -- Only enforce if capacity is set (> 0)
  IF v_max_attendees > 0 THEN
    SELECT COUNT(*) INTO v_current_count
    FROM public.event_attendees
    WHERE event_id = v_event_id
      AND COALESCE(is_waitlisted, false) = false;

    IF v_current_count >= v_max_attendees AND COALESCE(NEW.is_waitlisted, false) = false THEN
      RAISE EXCEPTION 'Event is at full capacity (%/%). Attendee would be waitlisted.', v_current_count, v_max_attendees;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

ALTER FUNCTION "public"."enforce_event_capacity_lock"() OWNER TO "postgres";

DROP TRIGGER IF EXISTS trg_enforce_event_capacity_lock ON public.event_attendees;
CREATE TRIGGER trg_enforce_event_capacity_lock
  BEFORE INSERT ON public.event_attendees
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_event_capacity_lock();

-- ============================================================================
-- P0-3: admin_delete_user_rpc — revoke from authenticated
-- ============================================================================

REVOKE ALL ON FUNCTION "public"."admin_delete_user_rpc"("target" "uuid") FROM "authenticated";
REVOKE ALL ON FUNCTION "public"."admin_delete_user_rpc"("target" "uuid") FROM "anon";
REVOKE ALL ON FUNCTION "public"."admin_delete_user_rpc"("target" "uuid") FROM "public";
GRANT EXECUTE ON FUNCTION "public"."admin_delete_user_rpc"("target" "uuid") TO "service_role";

-- ============================================================================
-- P1-4: Consent audit tables — add immutability trigger
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE event_object_table = 'consent_versions' AND trigger_name = 'trg_consent_versions_immutable') THEN
    CREATE TRIGGER trg_consent_versions_immutable BEFORE UPDATE OR DELETE ON public.consent_versions FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE event_object_table = 'cookie_consent_logs' AND trigger_name = 'trg_cookie_consent_logs_immutable') THEN
    CREATE TRIGGER trg_cookie_consent_logs_immutable BEFORE UPDATE OR DELETE ON public.cookie_consent_logs FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE event_object_table = 'email_consent_audit' AND trigger_name = 'trg_email_consent_audit_immutable') THEN
    CREATE TRIGGER trg_email_consent_audit_immutable BEFORE UPDATE OR DELETE ON public.email_consent_audit FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE event_object_table = 'calendar_consent_audit' AND trigger_name = 'trg_calendar_consent_audit_immutable') THEN
    CREATE TRIGGER trg_calendar_consent_audit_immutable BEFORE UPDATE OR DELETE ON public.calendar_consent_audit FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();
  END IF;
END;
$$;

-- ============================================================================
-- P1-5: revoke_oauth_tokens RPC — OAuth token revocation
-- ============================================================================

CREATE OR REPLACE FUNCTION "public"."revoke_oauth_tokens"("p_user_id" "uuid", "p_provider" "text" DEFAULT NULL)
RETURNS "jsonb"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
  v_revoked_count integer;
  v_caller_id uuid;
BEGIN
  v_caller_id := auth.uid();
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING errcode = '42501'; END IF;
  IF v_caller_id != p_user_id AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Unauthorized: can only revoke your own tokens' USING errcode = '42501';
  END IF;
  DELETE FROM public.oauth_tokens WHERE user_id = p_user_id AND (p_provider IS NULL OR provider = p_provider);
  GET DIAGNOSTICS v_revoked_count = ROW_COUNT;
  INSERT INTO public.security_events (event_type, severity, user_id, details)
  VALUES ('oauth_token_revoked', 'high', p_user_id, jsonb_build_object('provider', p_provider, 'revoked_count', v_revoked_count, 'revoked_by', v_caller_id));
  RETURN jsonb_build_object('revoked_count', v_revoked_count, 'provider', p_provider);
END;
$$;
ALTER FUNCTION "public"."revoke_oauth_tokens"("uuid", "text") OWNER TO "postgres";
REVOKE EXECUTE ON FUNCTION "public"."revoke_oauth_tokens"("uuid", "text") FROM "anon", "public";
GRANT EXECUTE ON FUNCTION "public"."revoke_oauth_tokens"("uuid", "text") TO "authenticated", "service_role";

-- ============================================================================
-- P1-6: Maintenance mode table + RPC for incident response
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.maintenance_mode (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  is_enabled boolean NOT NULL DEFAULT false,
  enabled_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  enabled_at timestamptz,
  message text,
  allowed_roles text[] DEFAULT ARRAY['admin', 'super_admin']
);
ALTER TABLE public.maintenance_mode ENABLE ROW LEVEL SECURITY;
CREATE POLICY "maintenance_mode_admin_select" ON public.maintenance_mode FOR SELECT TO authenticated USING (public.app_is_admin());
CREATE POLICY "maintenance_mode_admin_all" ON public.maintenance_mode FOR ALL TO authenticated USING (public.app_is_admin()) WITH CHECK (public.app_is_admin());

CREATE OR REPLACE FUNCTION "public"."toggle_maintenance_mode"("p_enabled" boolean, "p_message" "text" DEFAULT NULL)
RETURNS "jsonb"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Admin access required' USING errcode = '42501'; END IF;
  INSERT INTO public.maintenance_mode (is_enabled, enabled_by, enabled_at, message)
  VALUES (p_enabled, auth.uid(), now(), p_message)
  ON CONFLICT (id) DO UPDATE SET is_enabled = EXCLUDED.is_enabled, enabled_by = EXCLUDED.enabled_by, enabled_at = EXCLUDED.enabled_at, message = EXCLUDED.message;
  INSERT INTO public.security_events (event_type, severity, details)
  VALUES ('maintenance_mode_toggled', 'high', jsonb_build_object('enabled', p_enabled, 'message', p_message, 'toggled_by', auth.uid()));
  RETURN jsonb_build_object('maintenance_mode', p_enabled, 'message', p_message);
END;
$$;
ALTER FUNCTION "public"."toggle_maintenance_mode"("boolean", "text") OWNER TO "postgres";
REVOKE EXECUTE ON FUNCTION "public"."toggle_maintenance_mode"("boolean", "text") FROM "anon", "public";
GRANT EXECUTE ON FUNCTION "public"."toggle_maintenance_mode"("boolean", "text") TO "authenticated", "service_role";

-- ============================================================================
-- P1-7: GDPR breach report table + RPC
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.gdpr_breach_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id text NOT NULL UNIQUE,
  breach_detected_at timestamptz NOT NULL DEFAULT now(),
  breach_scope text NOT NULL,
  affected_user_count integer,
  data_categories text[],
  notification_sent_to_authority boolean DEFAULT false,
  notification_sent_at timestamptz,
  authority_reference text,
  status text NOT NULL DEFAULT 'investigating',
  reported_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz DEFAULT now()
);
ALTER TABLE public.gdpr_breach_reports ENABLE ROW LEVEL SECURITY;
CREATE POLICY "gdpr_breach_reports_admin_all" ON public.gdpr_breach_reports FOR ALL TO authenticated USING (public.app_is_admin()) WITH CHECK (public.app_is_admin());
CREATE TRIGGER trg_gdpr_breach_reports_immutable BEFORE UPDATE OR DELETE ON public.gdpr_breach_reports FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

CREATE OR REPLACE FUNCTION "public"."initiate_gdpr_breach_report"("p_incident_id" "text", "p_breach_scope" "text", "p_affected_user_count" integer DEFAULT NULL, "p_data_categories" "text"[] DEFAULT NULL)
RETURNS "jsonb"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Admin access required' USING errcode = '42501'; END IF;
  INSERT INTO public.gdpr_breach_reports (incident_id, breach_detected_at, breach_scope, affected_user_count, data_categories, reported_by)
  VALUES (p_incident_id, now(), p_breach_scope, p_affected_user_count, p_data_categories, auth.uid());
  INSERT INTO public.security_events (event_type, severity, details)
  VALUES ('gdpr_breach_report_initiated', 'critical', jsonb_build_object('incident_id', p_incident_id, 'affected_count', p_affected_user_count, 'data_categories', p_data_categories, 'reported_by', auth.uid()));
  RETURN jsonb_build_object('incident_id', p_incident_id, 'status', 'investigating');
END;
$$;
ALTER FUNCTION "public"."initiate_gdpr_breach_report"("text", "text", "integer", "text"[]) OWNER TO "postgres";
REVOKE EXECUTE ON FUNCTION "public"."initiate_gdpr_breach_report"("text", "text", "integer", "text"[]) FROM "anon", "public";
GRANT EXECUTE ON FUNCTION "public"."initiate_gdpr_breach_report"("text", "text", "integer", "text"[]) TO "authenticated", "service_role";

-- ============================================================================
-- P1-8: Incident notifications table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.incident_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id text NOT NULL,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  notification_type text NOT NULL DEFAULT 'email',
  status text NOT NULL DEFAULT 'pending',
  sent_at timestamptz,
  message text,
  created_at timestamptz DEFAULT now()
);
ALTER TABLE public.incident_notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "incident_notifications_admin_all" ON public.incident_notifications FOR ALL TO authenticated USING (public.app_is_admin()) WITH CHECK (public.app_is_admin());
CREATE TRIGGER trg_incident_notifications_immutable BEFORE DELETE ON public.incident_notifications FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

CREATE OR REPLACE FUNCTION "public"."send_incident_notification"("p_incident_id" "text", "p_affected_users" "uuid"[], "p_message" "text", "p_notification_type" "text" DEFAULT 'email')
RETURNS "jsonb"
LANGUAGE "plpgsql" SECURITY DEFINER
SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_record uuid;
  v_sent_count integer := 0;
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Admin access required' USING errcode = '42501'; END IF;
  FOREACH v_user_record IN ARRAY p_affected_users LOOP
    INSERT INTO public.incident_notifications (incident_id, user_id, notification_type, message, status)
    VALUES (p_incident_id, v_user_record, p_notification_type, p_message, 'pending');
    v_sent_count := v_sent_count + 1;
  END LOOP;
  INSERT INTO public.security_events (event_type, severity, details)
  VALUES ('incident_notification_queued', 'high', jsonb_build_object('incident_id', p_incident_id, 'queued_count', v_sent_count, 'type', p_notification_type));
  RETURN jsonb_build_object('incident_id', p_incident_id, 'queued', v_sent_count);
END;
$$;
ALTER FUNCTION "public"."send_incident_notification"("text", "uuid"[], "text", "text") OWNER TO "postgres";
REVOKE EXECUTE ON FUNCTION "public"."send_incident_notification"("text", "uuid"[], "text", "text") FROM "anon", "public";
GRANT EXECUTE ON FUNCTION "public"."send_incident_notification"("text", "uuid"[], "text", "text") TO "authenticated", "service_role";

-- ============================================================================
-- P2-9: pg_cron job for expired session cleanup
-- ============================================================================

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule('cleanup_expired_revoked_sessions', '0 3 * * *', 'SELECT public.cleanup_expired_revoked_sessions()');
    RAISE NOTICE 'Scheduled pg_cron job for expired session cleanup';
  ELSE
    RAISE NOTICE 'pg_cron not installed — skipping scheduled cleanup';
  END IF;
END;
$$;
