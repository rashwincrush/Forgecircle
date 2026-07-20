-- Local compatibility stubs for cross-module RPCs used by Alumni Giving.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- app_is_admin_of: check whether a user is an admin in the current tenant.
DROP FUNCTION IF EXISTS public.app_is_admin_of(uuid);

CREATE OR REPLACE FUNCTION public.app_is_admin_of(p_user uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = p_user
        AND p.role IN ('admin', 'super_admin')
    )
    OR EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.user_id = p_user
        AND tm.tenant_id = (SELECT current_tenant_id())
        AND tm.is_active = true
        AND tm.role IN ('tenant_owner', 'tenant_admin', 'alumni_admin')
    ),
    false
  );
$$;

REVOKE ALL ON FUNCTION public.app_is_admin_of(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.app_is_admin_of(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.app_is_admin_of(uuid) TO authenticated;

-- is_user_blocked: returns true if the user's profile is inactive.
DROP FUNCTION IF EXISTS public.is_user_blocked(uuid);

CREATE OR REPLACE FUNCTION public.is_user_blocked(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(NOT is_active, false)
  FROM public.profiles
  WHERE id = uid;
$$;

REVOKE ALL ON FUNCTION public.is_user_blocked(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_user_blocked(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.is_user_blocked(uuid) TO authenticated;

-- is_mock_payment_allowed: allow mock payments in non-production environments.
DROP FUNCTION IF EXISTS public.is_mock_payment_allowed();

CREATE OR REPLACE FUNCTION public.is_mock_payment_allowed()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_env text;
BEGIN
  v_env := lower(coalesce(current_setting('app.environment', true), 'production'));
  RETURN v_env IN ('development', 'dev', 'staging', 'demo', 'local', 'test', 'testing');
END;
$$;

REVOKE ALL ON FUNCTION public.is_mock_payment_allowed() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_mock_payment_allowed() FROM anon;
GRANT EXECUTE ON FUNCTION public.is_mock_payment_allowed() TO authenticated;

-- get_admin_recipient_ids: return admin/super_admin profile IDs in the current tenant.
DROP FUNCTION IF EXISTS public.get_admin_recipient_ids();

CREATE OR REPLACE FUNCTION public.get_admin_recipient_ids()
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT p.id
  FROM public.profiles p
  WHERE p.role IN ('admin', 'super_admin')
    AND p.is_active = true
    AND p.tenant_id = (SELECT current_tenant_id());
$$;

REVOKE ALL ON FUNCTION public.get_admin_recipient_ids() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_admin_recipient_ids() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_admin_recipient_ids() TO authenticated;

-- notify_user: safe user notification creation (used by contribution submission flow).
DROP FUNCTION IF EXISTS public.notify_user(uuid, text, text, text, text, jsonb);

CREATE OR REPLACE FUNCTION public.notify_user(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_notification_id uuid;
  v_safe_metadata jsonb;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = p_recipient_id
      AND p.tenant_id = (SELECT current_tenant_id())
  ) THEN
    RAISE EXCEPTION 'Invalid recipient_id: %', p_recipient_id;
  END IF;

  v_safe_metadata := p_metadata || jsonb_build_object('audience', 'user');

  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, is_read, created_at
  ) VALUES (
    p_recipient_id, p_type, p_title, p_message, p_link, v_safe_metadata, false, now()
  )
  RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
END;
$$;

REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) FROM anon;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) TO authenticated;

COMMIT;
