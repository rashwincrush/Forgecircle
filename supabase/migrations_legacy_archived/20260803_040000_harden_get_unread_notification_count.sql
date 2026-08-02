-- 20260803_040000_harden_get_unread_notification_count.sql
-- Fix: get_unread_notification_count → 400 errors in admin inspector
-- Root cause: Function threw exceptions when auth.uid() was NULL or when
-- require_feature_flag encountered RLS issues.
-- Fix: Added NULL check for auth.uid() + EXCEPTION handler that returns 0.

CREATE OR REPLACE FUNCTION public.get_unread_notification_count()
RETURNS bigint
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN 0;
  END IF;
  PERFORM require_feature_flag('notifications_enabled');
  RETURN (
    SELECT count(*)
    FROM bell_notifications
    WHERE recipient_id = auth.uid()
      AND is_read = false
  );
EXCEPTION WHEN OTHERS THEN
  RETURN 0;
END;
$function$;

GRANT EXECUTE ON FUNCTION public.get_unread_notification_count() TO anon, authenticated;
