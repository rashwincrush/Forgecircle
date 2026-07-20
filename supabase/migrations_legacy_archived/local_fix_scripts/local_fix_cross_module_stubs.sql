-- Cross-module stub RPCs for local dev compatibility
-- These are intentionally minimal; modules may extend/replace them.
BEGIN;

-- Admin recipient lookup (used by alumni giving, groups, events, placements)
DROP FUNCTION IF EXISTS public.get_admin_recipient_ids();
CREATE OR REPLACE FUNCTION public.get_admin_recipient_ids()
RETURNS SETOF uuid
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT p.id
  FROM public.profiles p
  WHERE p.tenant_id = (SELECT current_tenant_id())
    AND p.role IN ('admin','super_admin')
    AND COALESCE(p.is_deleted, false) = false;
$$;

-- Generic user notification insert (used by groups, events, placements, alumni giving)
DROP FUNCTION IF EXISTS public.notify_user(uuid, text, text, text, jsonb);
CREATE OR REPLACE FUNCTION public.notify_user(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO public.notifications (tenant_id, user_id, channel, notification_type, title, body, payload, status, is_read)
  VALUES ((SELECT current_tenant_id()), p_recipient_id, 'in_app', p_type, p_title, p_message, COALESCE(p_metadata, '{}'::jsonb), 'sent', false)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$$;

-- Notification RPCs used by UI
DROP FUNCTION IF EXISTS public.get_notifications_paginated(integer, integer, boolean);
CREATE OR REPLACE FUNCTION public.get_notifications_paginated(
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_is_read boolean DEFAULT NULL
)
RETURNS TABLE (
  id uuid,
  recipient_id uuid,
  type text,
  title text,
  message text,
  link text,
  metadata jsonb,
  is_read boolean,
  read_at timestamptz,
  created_at timestamptz
)
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT
    n.id,
    n.user_id AS recipient_id,
    n.notification_type AS type,
    n.title,
    n.body AS message,
    NULL::text AS link,
    n.payload AS metadata,
    n.is_read,
    n.read_at,
    n.created_at
  FROM public.notifications n
  WHERE n.tenant_id = (SELECT current_tenant_id())
    AND n.user_id = (SELECT auth.uid())
    AND (p_is_read IS NULL OR n.is_read = p_is_read)
  ORDER BY n.created_at DESC
  LIMIT p_limit OFFSET p_offset;
$$;

DROP FUNCTION IF EXISTS public.mark_notification_read(uuid);
CREATE OR REPLACE FUNCTION public.mark_notification_read(p_notification_id uuid)
RETURNS void
SECURITY DEFINER
LANGUAGE sql
AS $$
  UPDATE public.notifications
  SET is_read = true, read_at = now()
  WHERE id = p_notification_id
    AND user_id = (SELECT auth.uid());
$$;

DROP FUNCTION IF EXISTS public.mark_notification_unread(uuid);
CREATE OR REPLACE FUNCTION public.mark_notification_unread(p_notification_id uuid)
RETURNS void
SECURITY DEFINER
LANGUAGE sql
AS $$
  UPDATE public.notifications
  SET is_read = false, read_at = NULL
  WHERE id = p_notification_id
    AND user_id = (SELECT auth.uid());
$$;

DROP FUNCTION IF EXISTS public.mark_all_notifications_read();
CREATE OR REPLACE FUNCTION public.mark_all_notifications_read()
RETURNS void
SECURITY DEFINER
LANGUAGE sql
AS $$
  UPDATE public.notifications
  SET is_read = true, read_at = now()
  WHERE user_id = (SELECT auth.uid())
    AND tenant_id = (SELECT current_tenant_id());
$$;

DROP FUNCTION IF EXISTS public.get_unread_notification_count();
CREATE OR REPLACE FUNCTION public.get_unread_notification_count()
RETURNS bigint
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT COUNT(*)::bigint
  FROM public.notifications
  WHERE user_id = (SELECT auth.uid())
    AND tenant_id = (SELECT current_tenant_id())
    AND is_read = false;
$$;

DROP FUNCTION IF EXISTS public.get_admin_unread_count();
CREATE OR REPLACE FUNCTION public.get_admin_unread_count()
RETURNS bigint
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT 0::bigint;
$$;

-- Directory secure search (5-arg) used by messaging/group participant picker
DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer, text, text);
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0,
  p_sort_field text DEFAULT 'name',
  p_sort_dir text DEFAULT 'asc'
)
RETURNS TABLE (
  id uuid,
  full_name text,
  email text,
  role text,
  avatar_url text,
  company_name text,
  current_job_title text,
  location_city text,
  location_country text,
  location text,
  is_approved boolean,
  is_public boolean
)
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT
    p.id,
    p.full_name,
    u.email,
    p.role,
    p.avatar_url,
    p.company_name,
    p.current_job_title,
    NULL::text AS location_city,
    NULL::text AS location_country,
    p.location,
    (p.approval_status = 'approved') AS is_approved,
    COALESCE(p.show_in_directory, false) AS is_public
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  WHERE p.tenant_id = (SELECT current_tenant_id())
    AND p.id <> (SELECT auth.uid())
    AND p.is_active = true AND COALESCE(p.is_deleted, false) = false
    AND (p.show_in_directory = true OR p.approval_status = 'approved')
    AND (p_search IS NULL OR p_search = ''
         OR p.full_name ILIKE '%' || p_search || '%'
         OR u.email ILIKE '%' || p_search || '%'
         OR p.company_name ILIKE '%' || p_search || '%'
         OR p.current_job_title ILIKE '%' || p_search || '%')
  ORDER BY
    CASE WHEN p_sort_field = 'name' AND p_sort_dir = 'asc' THEN p.full_name END ASC NULLS LAST,
    CASE WHEN p_sort_field = 'name' AND p_sort_dir = 'desc' THEN p.full_name END DESC NULLS LAST,
    CASE WHEN p_sort_field NOT IN ('name') OR p_sort_dir NOT IN ('asc','desc') THEN p.full_name END ASC NULLS LAST
  LIMIT p_limit OFFSET p_offset;
$$;

-- 3-arg fallback overload
DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer);
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  full_name text,
  email text,
  role text,
  avatar_url text,
  company_name text,
  current_job_title text,
  location_city text,
  location_country text,
  location text,
  is_approved boolean,
  is_public boolean
)
SECURITY DEFINER
LANGUAGE sql
AS $$
  SELECT * FROM public.get_directory_profiles_secure(p_search, p_limit, p_offset, 'name', 'asc');
$$;

-- Grants
REVOKE ALL ON FUNCTION public.get_admin_recipient_ids() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_recipient_ids() TO authenticated;

REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, jsonb) TO authenticated;

REVOKE ALL ON FUNCTION public.get_notifications_paginated(integer, integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_notifications_paginated(integer, integer, boolean) TO authenticated;

REVOKE ALL ON FUNCTION public.mark_notification_read(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_notification_read(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.mark_notification_unread(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_notification_unread(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.mark_all_notifications_read() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mark_all_notifications_read() TO authenticated;

REVOKE ALL ON FUNCTION public.get_unread_notification_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_unread_notification_count() TO authenticated;

REVOKE ALL ON FUNCTION public.get_admin_unread_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_unread_count() TO authenticated;

REVOKE ALL ON FUNCTION public.get_directory_profiles_secure(text, integer, integer, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer, text, text) TO authenticated;

REVOKE ALL ON FUNCTION public.get_directory_profiles_secure(text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer) TO authenticated;

COMMIT;
