-- ============================================================================
-- Enterprise: Notification Analytics Export RPC
-- Date: 2026-06-16
-- Purpose: Add admin-only RPC for notification delivery analytics + CSV export support
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_notification_analytics(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Admin check
  SELECT public.app_is_admin_of(v_user_id) INTO v_is_admin;
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT jsonb_build_object(
    'rows', coalesce(jsonb_agg(row_data), '[]'::jsonb),
    'generated_at', now()
  ) INTO v_result
  FROM (
    SELECT
      type,
      count(*)::int AS total_sent,
      count(*) FILTER (WHERE is_read = true)::int AS read_count,
      count(*) FILTER (WHERE is_read = false)::int AS unread_count,
      CASE WHEN count(*) > 0
        THEN round(100.0 * count(*) FILTER (WHERE is_read = true) / count(*), 2)
        ELSE 0
      END AS read_rate
    FROM public.notifications
    WHERE created_at >= now() - (p_days || ' days')::interval
    GROUP BY type
    ORDER BY total_sent DESC
  ) row_data;

  RETURN v_result;
END;
$$;

-- Grant execute to authenticated users (enforced by admin check inside function)
GRANT EXECUTE ON FUNCTION public.get_notification_analytics(integer) TO authenticated;

COMMENT ON FUNCTION public.get_notification_analytics IS
  'Admin-only analytics: notification delivery stats by type over N days. Returns JSON with rows array.';
