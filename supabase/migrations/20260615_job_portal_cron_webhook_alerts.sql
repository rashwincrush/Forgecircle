/**
 * @fileoverview Job Portal Cron Failure Webhook Alerting
 * Wires cron_health_check() and purge_expired_job_data_monitored() to an
 * external webhook (PagerDuty, Slack, Opsgenie, etc.) when failures occur.
 *
 * Setup:
 *   INSERT INTO public.job_portal_config (key, value) VALUES ('cron_alert_webhook_url', 'https://hooks.slack.com/services/YOUR/WEBHOOK/URL');
 *
 * Date: 2026-06-15
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- =============================================================================
-- 1. Config table for webhook URLs (admin-only read/write)
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.job_portal_config (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  key TEXT NOT NULL UNIQUE,
  value TEXT NOT NULL,
  description TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.job_portal_config ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS job_portal_config_admin_all ON public.job_portal_config;
CREATE POLICY job_portal_config_admin_all ON public.job_portal_config
  FOR ALL TO authenticated USING (public.app_is_admin_of(auth.uid()));

-- =============================================================================
-- 2. Webhook alert function (uses http extension)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.send_cron_failure_alert(
  p_job_name TEXT,
  p_error_message TEXT,
  p_sqlstate TEXT DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_webhook_url TEXT;
  v_payload TEXT;
  v_source TEXT := 'job-portal';
  v_response RECORD;
BEGIN
  -- Read webhook URL from config
  SELECT value INTO v_webhook_url
  FROM public.job_portal_config
  WHERE key = 'cron_alert_webhook_url';

  -- Silently skip if no webhook configured
  IF v_webhook_url IS NULL OR v_webhook_url = '' THEN
    RETURN false;
  END IF;

  -- Build generic JSON payload compatible with Slack, PagerDuty, and generic webhooks
  v_payload := jsonb_build_object(
    'source', v_source,
    'severity', 'critical',
    'title', 'Cron job failed: ' || p_job_name,
    'message', p_error_message,
    'job_name', p_job_name,
    'sqlstate', p_sqlstate,
    'timestamp', NOW(),
    'environment', COALESCE(current_setting('app.environment', true), 'production')
  )::TEXT;

  -- Send POST via http extension (installed on Supabase by default)
  BEGIN
    SELECT * INTO v_response
    FROM extensions.http(('
      POST',
      v_webhook_url,
      ARRAY[
        extensions.http_header('Content-Type', 'application/json')
      ],
      'application/json',
      v_payload
    )::extensions.http_request);

    -- Log the alert attempt
    INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
    VALUES ('cron_alert', gen_random_uuid(), 'SENT',
            jsonb_build_object('job_name', p_job_name, 'status', v_response.status, 'webhook', v_webhook_url),
            NULL);

    RETURN v_response.status BETWEEN 200 AND 299;

  EXCEPTION WHEN OTHERS THEN
    -- If webhook itself fails, at least log the attempt
    INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
    VALUES ('cron_alert', gen_random_uuid(), 'FAILED',
            jsonb_build_object('job_name', p_job_name, 'webhook_error', SQLERRM, 'webhook', v_webhook_url),
            NULL);
    RETURN false;
  END;
END;
$$;

-- =============================================================================
-- 3. Update monitored purge function to call webhook alert on failure
-- =============================================================================

CREATE OR REPLACE FUNCTION public.purge_expired_job_data_monitored()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_start TIMESTAMPTZ := NOW();
  v_log_id UUID;
  v_result JSONB;
  v_alert_sent BOOLEAN := false;
BEGIN
  INSERT INTO public.cron_execution_log (job_name, status)
  VALUES ('purge-expired-job-data', 'running')
  RETURNING id INTO v_log_id;

  BEGIN
    SELECT public.purge_expired_job_data() INTO v_result;

    UPDATE public.cron_execution_log
    SET status = 'success', finished_at = NOW()
    WHERE id = v_log_id;

    RETURN jsonb_build_object('success', true, 'log_id', v_log_id, 'duration_ms', EXTRACT(EPOCH FROM (NOW() - v_start)) * 1000);

  EXCEPTION WHEN OTHERS THEN
    UPDATE public.cron_execution_log
    SET status = 'failed', finished_at = NOW(), error_message = SQLERRM
    WHERE id = v_log_id;

    -- Write to audit log
    INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
    VALUES ('cron_failure', v_log_id, 'ALERT',
            jsonb_build_object('job_name', 'purge-expired-job-data', 'error', SQLERRM, 'sqlstate', SQLSTATE),
            NULL);

    -- Send webhook alert (best-effort; never block on failure)
    v_alert_sent := public.send_cron_failure_alert('purge-expired-job-data', SQLERRM, SQLSTATE);

    RETURN jsonb_build_object('success', false, 'error', SQLERRM, 'log_id', v_log_id, 'alert_sent', v_alert_sent);
  END;
END;
$$;

-- =============================================================================
-- 4. Health check alert function (can be polled by external monitor)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.cron_health_check_with_alert()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_health JSONB;
  v_alert_sent BOOLEAN := false;
BEGIN
  v_health := public.cron_health_check();

  IF (v_health->>'alert_needed')::BOOLEAN THEN
    v_alert_sent := public.send_cron_failure_alert(
      'purge-expired-job-data',
      'Cron health check failed: ' || (v_health->>'hours_since_success') || ' hours since last success. Failures in last 7 days: ' || (v_health->>'failure_count_7d'),
      NULL
    );
  END IF;

  RETURN v_health || jsonb_build_object('alert_sent', v_alert_sent);
END;
$$;
