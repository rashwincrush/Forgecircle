/**
 * @fileoverview Job Portal pg_cron Monitoring & Failure Alerting
 * Creates a monitoring function that checks the last execution of the
 * purge-expired-job-data cron job and logs failures.
 * Date: 2026-06-15
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- =============================================================================
-- 1. Cron execution history tracking table
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.cron_execution_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  job_name TEXT NOT NULL,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at TIMESTAMPTZ,
  status TEXT NOT NULL CHECK (status IN ('running', 'success', 'failed', 'timeout')),
  error_message TEXT,
  rows_affected JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Only admins can read cron logs; no one can modify directly (inserted via function)
ALTER TABLE public.cron_execution_log ENABLE ROW LEVEL SECURITY;
CREATE POLICY IF NOT EXISTS cron_log_admin_read ON public.cron_execution_log
  FOR SELECT TO authenticated USING (public.app_is_admin_of(auth.uid()));

-- =============================================================================
-- 2. Monitored wrapper for purge function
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
BEGIN
  -- Log start
  INSERT INTO public.cron_execution_log (job_name, status)
  VALUES ('purge-expired-job-data', 'running')
  RETURNING id INTO v_log_id;

  BEGIN
    -- Run the actual purge
    SELECT public.purge_expired_job_data() INTO v_result;

    -- Log success
    UPDATE public.cron_execution_log
    SET status = 'success',
        finished_at = NOW()
    WHERE id = v_log_id;

    RETURN jsonb_build_object('success', true, 'log_id', v_log_id, 'duration_ms', EXTRACT(EPOCH FROM (NOW() - v_start)) * 1000);

  EXCEPTION WHEN OTHERS THEN
    -- Log failure
    UPDATE public.cron_execution_log
    SET status = 'failed',
        finished_at = NOW(),
        error_message = SQLERRM
    WHERE id = v_log_id;

    -- Also write to audit log for broader visibility
    INSERT INTO public.job_portal_audit_log (table_name, record_id, action, old_data, performed_by)
    VALUES ('cron_failure', v_log_id, 'ALERT',
            jsonb_build_object('job_name', 'purge-expired-job-data', 'error', SQLERRM, 'sqlstate', SQLSTATE),
            NULL);

    RETURN jsonb_build_object('success', false, 'error', SQLERRM, 'log_id', v_log_id);
  END;
END;
$$;

-- =============================================================================
-- 3. Health check for cron jobs (can be polled from frontend or external monitor)
-- =============================================================================

CREATE OR REPLACE FUNCTION public.cron_health_check()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_last_success TIMESTAMPTZ;
  v_last_failure TIMESTAMPTZ;
  v_fail_count INTEGER;
  v_hours_since_success INTEGER;
BEGIN
  SELECT MAX(started_at) INTO v_last_success
  FROM public.cron_execution_log
  WHERE job_name = 'purge-expired-job-data' AND status = 'success';

  SELECT MAX(started_at) INTO v_last_failure
  FROM public.cron_execution_log
  WHERE job_name = 'purge-expired-job-data' AND status = 'failed';

  SELECT COUNT(*) INTO v_fail_count
  FROM public.cron_execution_log
  WHERE job_name = 'purge-expired-job-data' AND status = 'failed'
    AND started_at > NOW() - INTERVAL '7 days';

  v_hours_since_success := EXTRACT(EPOCH FROM (NOW() - COALESCE(v_last_success, '1970-01-01'::timestamptz))) / 3600;

  RETURN jsonb_build_object(
    'job_name', 'purge-expired-job-data',
    'last_success', v_last_success,
    'last_failure', v_last_failure,
    'failure_count_7d', v_fail_count,
    'hours_since_success', v_hours_since_success,
    'healthy', (v_fail_count = 0 AND v_hours_since_success < 168), -- 7 days
    'alert_needed', (v_fail_count > 0 OR v_hours_since_success >= 168)
  );
END;
$$;

-- =============================================================================
-- 4. Update the cron schedule to use the monitored wrapper
-- =============================================================================

DO $$
BEGIN
  PERFORM cron.unschedule('purge-expired-job-data');
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;

SELECT cron.schedule(
  'purge-expired-job-data',
  '0 0 * * 0',
  'SELECT public.purge_expired_job_data_monitored()'
);
