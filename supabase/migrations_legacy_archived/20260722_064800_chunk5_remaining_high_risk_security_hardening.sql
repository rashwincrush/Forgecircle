-- Chunk 5 of broad SECURITY DEFINER audit:
-- Final high-risk authenticated SD functions and shared helpers.

BEGIN;

-- 1. Global group cleanup: admin/service_role only; tenant-scoped for admin.
CREATE OR REPLACE FUNCTION public.delete_expired_archived_groups()
RETURNS TABLE(deleted_group_id uuid, group_name text, days_archived integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH candidates AS (
    SELECT g.id, g.name, g.archived_at, g.archive_ttl_days
    FROM public.groups g
    WHERE g.is_archived = true
      AND g.archived_at IS NOT NULL
      AND g.archived_at < (now() - (g.archive_ttl_days || ' days')::interval)
      AND (auth.role() = 'service_role' OR g.tenant_id = public.current_tenant_id())
  ), deleted AS (
    DELETE FROM public.groups
    WHERE id IN (SELECT id FROM candidates)
    RETURNING id, name
  )
  SELECT d.id, d.name, EXTRACT(DAY FROM (now() - c.archived_at))::int
  FROM deleted d
  JOIN candidates c ON c.id = d.id;
END;
$function$;

-- 2. Directory plan features: hide internal flags from non-admins.
CREATE OR REPLACE FUNCTION public.get_directory_plan_features()
RETURNS TABLE(feature_key text, enabled boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT key::text, enabled
  FROM public.feature_flags
  WHERE key LIKE 'directory_%'
    AND (public.app_is_admin() OR NOT public.is_internal_feature_flag(key));
$function$;

-- 3. Email template by key: admin or service_role only (templates are global).
CREATE OR REPLACE FUNCTION public.get_email_template(p_template_key text)
RETURNS TABLE(subject text, html_body text, text_body text, from_email text, from_name text)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT t.subject, t.html_body, t.text_body, t.from_email, t.from_name
  FROM public.email_templates t
  WHERE t.template_key = p_template_key
    AND t.is_active = true;
END;
$function$;

-- 4. Event attendance counts: tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_event_attendance_counts(p_event_ids uuid[])
RETURNS TABLE(event_id uuid, total_attendees integer)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT requested.id AS event_id,
         COALESCE(COUNT(r.*) FILTER (WHERE LOWER(r.attendance_status) = 'going'), 0)::int AS total_attendees
  FROM UNNEST(p_event_ids) AS requested(id)
  JOIN public.events e ON e.id = requested.id AND e.tenant_id = public.current_tenant_id()
  LEFT JOIN public.event_rsvps r ON r.event_id = requested.id
  WHERE public.app_is_admin()
     OR (e.is_public = true AND e.status = 'approved')
  GROUP BY requested.id;
$function$;

-- 5. News admin stats: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_news_admin_stats()
RETURNS TABLE(status text, count bigint)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END AS status,
    COUNT(*)::bigint AS count
  FROM public.news n
  WHERE auth.role() = 'service_role' OR n.tenant_id = public.current_tenant_id()
  GROUP BY
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END;
END;
$function$;

-- 6. News views over time: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_news_views_over_time(p_days integer DEFAULT 30)
RETURNS TABLE(view_date date, view_count bigint)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT DATE(nv.viewed_at) AS view_date,
         COUNT(*)::bigint AS view_count
  FROM public.news_views nv
  WHERE nv.viewed_at >= (now() - (p_days || ' days')::interval)
    AND (
      auth.role() = 'service_role'
      OR nv.news_id IN (SELECT id FROM public.news WHERE tenant_id = public.current_tenant_id())
    )
  GROUP BY DATE(nv.viewed_at)
  ORDER BY view_date;
END;
$function$;

-- 7. Role lookup: admin or service_role only.
CREATE OR REPLACE FUNCTION public.get_role_by_name(role_name text)
RETURNS TABLE(id uuid, name text, description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT r.id, r.name, r.description
  FROM public.roles r
  WHERE r.name = role_name;
END;
$function$;

-- 8. List all roles: admin or service_role only.
CREATE OR REPLACE FUNCTION public.get_roles()
RETURNS TABLE(id uuid, name text, description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT r.id, r.name, r.description
  FROM public.roles r;
END;
$function$;

-- 9. List public tables: admin or service_role only.
CREATE OR REPLACE FUNCTION public.list_tables()
RETURNS TABLE(table_name text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT t.table_name::text
  FROM information_schema.tables t
  WHERE t.table_schema = 'public'
    AND t.table_type = 'BASE TABLE';
END;
$function$;

-- 10. Signed avatar URLs: caller-tenant-scoped + visibility helper.
CREATE OR REPLACE FUNCTION public.get_signed_avatar_urls(p_user_ids uuid[])
RETURNS TABLE(user_id uuid, avatar_url text)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT p.id AS user_id, p.avatar_url
  FROM public.profiles p
  WHERE p.id = ANY(p_user_ids)
    AND p.tenant_id = public.current_tenant_id()
    AND public.can_view_profile_avatar(p.id);
$function$;

-- 11. Avatar visibility helper: also enforce same-tenant.
CREATE OR REPLACE FUNCTION public.can_view_profile_avatar(p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_me       uuid := auth.uid();
  v_is_admin boolean := false;
  v_target   public.profiles%rowtype;
begin
  if v_me is null then
    return false;
  end if;

  select exists (
    select 1
    from public.profiles p
    where p.id = v_me
      and p.role in ('admin','super_admin')
  ) into v_is_admin;

  select * into v_target
  from public.profiles
  where id = p_user_id;

  if not found then
    return false;
  end if;

  -- Cross-tenant guard
  if v_target.tenant_id is distinct from public.current_tenant_id() then
    return false;
  end if;

  if v_is_admin then
    return true;
  end if;

  if v_target.id = v_me then
    return true;
  end if;

  if coalesce(v_target.is_deleted, false) then
    return false;
  end if;

  if coalesce((v_target.approval_status)::text, 'pending') <> 'approved' then
    return false;
  end if;

  if coalesce(v_target.is_active, true) = false then
    return false;
  end if;

  if coalesce(v_target.show_in_directory, true) = false then
    return false;
  end if;

  if coalesce(v_target.is_hidden, false) = true then
    return false;
  end if;

  return true;
end;
$function$;

-- 12. User permissions: self/admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_user_permissions(profile_uuid uuid)
RETURNS TABLE(permission_name text, permission_description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.role() <> 'service_role'
     AND profile_uuid != auth.uid()
     AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these permissions' USING ERRCODE = '42501';
  END IF;

  IF auth.role() <> 'service_role'
     AND NOT EXISTS (
       SELECT 1 FROM public.profiles WHERE id = profile_uuid AND tenant_id = public.current_tenant_id()
     ) THEN
    RAISE EXCEPTION 'Profile not in current tenant' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT perms.name, perms.description
  FROM public.permissions perms
  WHERE perms.id IN (
    SELECT rp.permission_id
    FROM public.role_permissions rp
    WHERE rp.role_id IN (
      SELECT ur.role_id
      FROM public.user_roles ur
      WHERE ur.profile_id = profile_uuid
    )
  );
END;
$function$;

-- 13. User roles bypass RLS: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_user_roles_bypass_rls(profile_uuid uuid)
RETURNS TABLE(role_name text, role_description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not public.app_is_admin() and auth.role() <> 'service_role' then
    raise exception 'insufficient_privilege' using errcode = '42501';
  end if;

  return query
  select r.name, r.description
  from public.roles r
  join public.user_roles ur on r.id = ur.role_id
  join public.profiles p on p.id = ur.profile_id
  where ur.profile_id = profile_uuid
    and (auth.role() = 'service_role' or p.tenant_id = public.current_tenant_id());
end;
$function$;

-- 14. Lookup profiles by email: caller-tenant only, active/approved users.
CREATE OR REPLACE FUNCTION public.lookup_profiles_by_email(p_emails text[])
RETURNS TABLE(id uuid, full_name text, role text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT p.id, p.full_name, p.role::text
  FROM public.profiles p
  WHERE p.email = ANY(p_emails)
    AND p.tenant_id = public.current_tenant_id()
    AND p.is_deleted = false
    AND p.is_active = true
    AND p.approval_status = 'approved';
$function$;

COMMIT;
