-- =============================================================================
-- CIRCLE-23 Notifications module local fix
-- =============================================================================
-- Fixes identified during CIRCLE-23 verification of the local Supabase DB:
--   1. admin_notifications table is missing entirely; create it with a
--      recipient_id column, index, and admin-only RLS policies.
--   2. admin_bell_notifications view is missing; create it to expose
--      admin-audience notifications (payload->audience = 'admin').
--   3. get_admin_unread_count is a stub (SELECT 0); replace it with a
--      SECURITY DEFINER function that counts unread rows from
--      admin_bell_notifications for the current admin user.
--   4. Ensure notifications_enabled remains true and smart_digest_enabled
--      exists in feature_flags.
--
-- Run via: psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -1 -f supabase/scripts/local_fix_circle23_notifications.sql
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Feature flags
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_flags (key, enabled, description)
VALUES
  ('smart_digest_enabled', true, 'Enable smart digest notifications for users.')
ON CONFLICT (key) DO NOTHING;

UPDATE public.feature_flags
SET enabled = true
WHERE key = 'notifications_enabled';

-- ---------------------------------------------------------------------------
-- 2. admin_notifications table (with recipient_id), index, and RLS
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.admin_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  recipient_id uuid,
  notification_type text NOT NULL DEFAULT 'event_created',
  entity_type text,
  entity_id uuid,
  message text,
  created_by uuid,
  is_read boolean DEFAULT false NOT NULL,
  tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
  CONSTRAINT chk_admin_notifications_entity_type CHECK (
    entity_type IS NULL
    OR entity_type = ANY(ARRAY['event','job','group','profile','mentorship_request'])
  )
);

CREATE INDEX IF NOT EXISTS idx_admin_notifications_recipient_id
  ON public.admin_notifications USING btree (recipient_id);

CREATE INDEX IF NOT EXISTS idx_admin_notifications_tenant_id
  ON public.admin_notifications USING btree (tenant_id);

ALTER TABLE public.admin_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_notifications FORCE ROW LEVEL SECURITY;

-- revoke defaults and grant only to authenticated/service roles
REVOKE ALL ON public.admin_notifications FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.admin_notifications TO authenticated, service_role;

DROP POLICY IF EXISTS admin_notifications_select ON public.admin_notifications;
CREATE POLICY admin_notifications_select
  ON public.admin_notifications
  FOR SELECT TO authenticated
  USING (
    public.get_user_role((SELECT auth.uid() AS uid)) IN ('admin','super_admin')
    AND (
      recipient_id IS NULL
      OR recipient_id = (SELECT auth.uid() AS uid)
      OR public.is_platform_admin()
    )
  );

DROP POLICY IF EXISTS admin_notifications_insert ON public.admin_notifications;
CREATE POLICY admin_notifications_insert
  ON public.admin_notifications
  FOR INSERT TO authenticated
  WITH CHECK (
    public.get_user_role((SELECT auth.uid() AS uid)) IN ('admin','super_admin')
    AND tenant_id = public.current_tenant_id()
  );

DROP POLICY IF EXISTS admin_notifications_update ON public.admin_notifications;
CREATE POLICY admin_notifications_update
  ON public.admin_notifications
  FOR UPDATE TO authenticated
  USING (
    public.get_user_role((SELECT auth.uid() AS uid)) IN ('admin','super_admin')
    AND (
      recipient_id IS NULL
      OR recipient_id = (SELECT auth.uid() AS uid)
      OR public.is_platform_admin()
    )
  )
  WITH CHECK (
    public.get_user_role((SELECT auth.uid() AS uid)) IN ('admin','super_admin')
    AND tenant_id = public.current_tenant_id()
  );

DROP POLICY IF EXISTS admin_notifications_delete ON public.admin_notifications;
CREATE POLICY admin_notifications_delete
  ON public.admin_notifications
  FOR DELETE TO authenticated
  USING (
    public.get_user_role((SELECT auth.uid() AS uid)) IN ('admin','super_admin')
    AND (
      recipient_id IS NULL
      OR recipient_id = (SELECT auth.uid() AS uid)
      OR public.is_platform_admin()
    )
  );

-- ---------------------------------------------------------------------------
-- 3. admin_bell_notifications view
-- ---------------------------------------------------------------------------
DROP VIEW IF EXISTS public.admin_bell_notifications;

CREATE OR REPLACE VIEW public.admin_bell_notifications
WITH (security_invoker = on) AS
SELECT
  n.id,
  n.user_id AS recipient_id,
  n.notification_type AS type,
  n.title,
  n.body AS message,
  n.payload ->> 'link' AS link,
  n.payload AS metadata,
  n.is_read,
  n.read_at,
  n.created_at,
  n.payload ->> 'severity' AS severity,
  n.payload ->> 'entity_type' AS entity_type,
  n.payload ->> 'entity_id' AS entity_id,
  CASE
    WHEN n.payload ->> 'action_required' = 'true' THEN true
    ELSE false
  END AS action_required
FROM public.notifications n
WHERE n.payload ->> 'audience' = 'admin'
  AND n.user_id = auth.uid()
  AND n.tenant_id = public.current_tenant_id()
  AND public.get_user_role(auth.uid()) IN ('admin','super_admin')
ORDER BY
  CASE n.payload ->> 'severity'
    WHEN 'critical' THEN 1
    WHEN 'warning' THEN 2
    ELSE 3
  END,
  n.created_at DESC;

COMMENT ON VIEW public.admin_bell_notifications IS
  'Admin-only bell feed: admin-audience notifications for the current admin user.';

-- revoke defaults and grant select to authenticated/service roles
REVOKE ALL ON public.admin_bell_notifications FROM PUBLIC, anon;
GRANT SELECT ON public.admin_bell_notifications TO authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 4. get_admin_unread_count RPC
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.get_admin_unread_count();

CREATE OR REPLACE FUNCTION public.get_admin_unread_count()
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_role text;
  v_count bigint;
BEGIN
  IF v_uid IS NULL THEN
    RETURN 0;
  END IF;

  v_role := public.get_user_role(v_uid);

  IF v_role NOT IN ('admin','super_admin') THEN
    RETURN 0;
  END IF;

  SELECT COUNT(*)
  INTO v_count
  FROM public.admin_bell_notifications
  WHERE recipient_id = v_uid
    AND is_read = false;

  RETURN COALESCE(v_count, 0);
END;
$$;

ALTER FUNCTION public.get_admin_unread_count() OWNER TO postgres;

REVOKE ALL ON FUNCTION public.get_admin_unread_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_unread_count() TO authenticated, service_role;
