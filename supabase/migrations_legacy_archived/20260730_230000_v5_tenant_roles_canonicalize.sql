-- Migration: v5 Tenant Roles — sunset 6 legacy tenant_role_enum values
-- Objective: Reduce tenant_role_enum from 13 values to the canonical 7 v5 roles:
--   institute_owner, tenant_admin, admin, placement_officer, student, alumni, employer.
--   Sunsets: moderator, staff, faculty, recruiter, mentor, viewer.

BEGIN;

-- 1. Create the v5 enum alongside the legacy one
CREATE TYPE tenant_role_enum_v5 AS ENUM (
  'institute_owner',
  'tenant_admin',
  'admin',
  'placement_officer',
  'student',
  'alumni',
  'employer'
);

-- 2. Drop views and functions that depend on tenant_memberships.tenant_role
DROP VIEW IF EXISTS public.v_my_dm_threads, public.v_effective_role;
DROP FUNCTION IF EXISTS public.assign_tenant_role(uuid, uuid, tenant_role_enum, text);
DROP FUNCTION IF EXISTS public.get_user_tenant_role(uuid);

-- 3. Migrate the tenant_memberships column to the new enum and fix the default
ALTER TABLE tenant_memberships
  ALTER COLUMN tenant_role DROP DEFAULT;

ALTER TABLE tenant_memberships
  ALTER COLUMN tenant_role TYPE tenant_role_enum_v5
  USING tenant_role::text::tenant_role_enum_v5;

ALTER TABLE tenant_memberships
  ALTER COLUMN tenant_role SET DEFAULT 'alumni'::tenant_role_enum_v5;

-- 4. Remove the legacy enum and rename the new one into its place
DROP TYPE tenant_role_enum;
ALTER TYPE tenant_role_enum_v5 RENAME TO tenant_role_enum;

-- 5. Recreate dependent views (cast tenant_role to text; no enum dependency)
CREATE OR REPLACE VIEW public.v_effective_role AS
SELECT p.id AS user_id,
  (pm.platform_role)::text AS platform_role,
  tm.tenant_id,
  (tm.tenant_role)::text AS tenant_role,
  tm.module_scope,
  CASE
    WHEN (pm.platform_role)::text = 'platform_owner'::text THEN 'platform_owner'::text
    WHEN (pm.platform_role)::text = 'platform_admin'::text THEN 'platform_admin'::text
    WHEN (pm.platform_role)::text = 'implementation_officer'::text THEN 'implementation_officer'::text
    WHEN (pm.platform_role)::text = 'customer_success_manager'::text THEN 'customer_success_manager'::text
    WHEN (pm.platform_role)::text = 'account_manager'::text THEN 'account_manager'::text
    WHEN (tm.tenant_role)::text = 'institute_owner'::text THEN 'institute_owner'::text
    WHEN (tm.tenant_role IS NOT NULL) THEN (tm.tenant_role)::text
    ELSE NULL::text
  END AS effective_role
FROM ((profiles p
  LEFT JOIN platform_memberships pm ON ((pm.user_id = p.id) AND (pm.is_active = true)))
  LEFT JOIN tenant_memberships tm ON ((tm.user_id = p.id) AND (tm.is_active = true)));

CREATE OR REPLACE VIEW public.v_my_dm_threads AS
SELECT t.id AS thread_id,
  t.user_a,
  t.user_b,
  CASE
    WHEN (t.user_a = auth.uid()) THEN t.user_b
    ELSE t.user_a
  END AS other_user_id,
  COALESCE(p.full_name, NULLIF(TRIM(BOTH FROM ((COALESCE(p.first_name, ''::text) || ' '::text) || COALESCE(p.last_name, ''::text))), ''::text), 'User'::text) AS other_user_name,
  p.avatar_url AS other_user_avatar_url,
  CASE
    WHEN (COALESCE((tm.tenant_role)::text, 'alumni'::text) = 'employer'::text) THEN p.company_name
    ELSE p.current_job_title
  END AS other_user_title,
  CASE
    WHEN (COALESCE((tm.tenant_role)::text, 'alumni'::text) = 'employer'::text) THEN NULL::text
    ELSE p.company
  END AS other_user_company,
  COALESCE((tm.tenant_role)::text, 'alumni'::text) AS other_user_role,
  are_connected(auth.uid(),
    CASE
      WHEN (t.user_a = auth.uid()) THEN t.user_b
      ELSE t.user_a
    END) AS can_send,
  (SELECT count(*) AS count
     FROM dm_messages m
     WHERE m.thread_id = t.id AND m.sender_id =
       CASE
         WHEN (t.user_a = auth.uid()) THEN t.user_b
         ELSE t.user_a
       END AND m.read_at IS NULL) AS unread_count,
  t.created_at,
  t.last_message_at,
  t.last_message_excerpt,
  t.context_type
FROM ((dm_threads t
  JOIN profiles p ON (p.id =
    CASE
      WHEN (t.user_a = auth.uid()) THEN t.user_b
      ELSE t.user_a
    END))
  LEFT JOIN tenant_memberships tm ON ((tm.user_id = p.id) AND (tm.tenant_id = current_tenant_id()) AND (tm.is_active = true)));

-- 6. Recreate the canonical functions with the now-renamed tenant_role_enum
CREATE OR REPLACE FUNCTION public.assign_tenant_role(
  p_tenant_id uuid,
  p_target_user_id uuid,
  p_new_role tenant_role_enum,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role tenant_role_enum;
BEGIN
  IF NOT is_service_role() AND NOT can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  SELECT tenant_role INTO v_previous_role
  FROM tenant_memberships
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
  LIMIT 1;

  INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role, granted_by, granted_at)
  VALUES (p_tenant_id, p_target_user_id, p_new_role, v_assignor_id, now())
  ON CONFLICT (tenant_id, user_id) WHERE is_active = true
  DO UPDATE SET
    tenant_role = EXCLUDED.tenant_role,
    granted_by = EXCLUDED.granted_by,
    granted_at = EXCLUDED.granted_at,
    updated_at = now();

  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'grant', p_reason);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_user_tenant_role(p_tenant_id uuid)
RETURNS tenant_role_enum
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT tm.tenant_role
  FROM tenant_memberships tm
  WHERE tm.tenant_id = p_tenant_id
    AND tm.user_id = auth.uid()
    AND tm.is_active = true
  LIMIT 1;
$function$;

-- 7. Lock down the recreated SECURITY DEFINER functions: grant authenticated/service,
--    revoke PUBLIC/anon (P22 pattern)
REVOKE ALL ON FUNCTION public.assign_tenant_role(uuid, uuid, tenant_role_enum, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_user_tenant_role(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assign_tenant_role(uuid, uuid, tenant_role_enum, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_tenant_role(uuid) TO authenticated, service_role;

COMMIT;
