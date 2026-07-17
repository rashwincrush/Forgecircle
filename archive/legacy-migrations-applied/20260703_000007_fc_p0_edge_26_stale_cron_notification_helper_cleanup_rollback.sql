-- ============================================================================
-- FC-P0-EDGE-2.6 Rollback: Recreate stale cron and broken helper
-- Description: Re-creates the original process-job-alerts-ai cron and the
--              broken create_group_notification(jsonb) overload.
-- Date: 2026-07-03
-- Scope: Non-production ForgeCircle project (sjksibkuxvduuuvakwqx) only
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Recreate process-job-alerts-ai cron job
-- ---------------------------------------------------------------------------
SELECT cron.schedule(
  'process-job-alerts-ai',
  '0 * * * *',
  $$
    SELECT net.http_post(
      url := 'https://sjksibkuxvduuuvakwqx.supabase.co/functions/v1/process-job-alerts-ai',
      headers := jsonb_build_object(
        'Authorization', 'Bearer ' || current_setting('app.service_role_key', true),
        'Content-Type', 'application/json'
      ),
      body := '{}'::jsonb
    );
  $$
);

-- ---------------------------------------------------------------------------
-- 2. Recreate broken create_group_notification(jsonb) overload
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_group_notification(
  p_user_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_group_id uuid DEFAULT NULL::uuid,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_notification_id UUID;
BEGIN
  -- FC-P0-EDGE-2: guard group notifications by groups flag
  PERFORM public.require_feature_flag('groups_enabled');

  INSERT INTO public.notifications (
    user_id,
    type,
    title,
    message,
    module,
    reference_id,
    metadata,
    is_read
  ) VALUES (
    p_user_id,
    p_type,
    p_title,
    p_message,
    'groups',
    p_group_id,
    p_metadata,
    false
  )
  RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
EXCEPTION WHEN OTHERS THEN
  -- Don't fail main operation if notification fails
  RETURN NULL;
END;
$$;

COMMIT;
