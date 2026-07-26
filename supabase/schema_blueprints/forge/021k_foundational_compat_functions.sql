-- 021k_foundational_compat_functions.sql
-- Foundational compatibility functions used by many legacy public RPCs.
-- These let us port public SECURITY DEFINER RPCs to forge without rewriting
-- every approval/role/rate-limit check.

SET search_path = forge, public;

-- -----------------------------------------------------------------------------
-- group_rate_limits
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.group_rate_limits (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id     uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  user_id       uuid NOT NULL,
  action_type   text NOT NULL,
  window_start  timestamptz NOT NULL DEFAULT date_trunc('day', now()),
  count         integer NOT NULL DEFAULT 1,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.group_rate_limits ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  CREATE POLICY group_rate_limits_service_admin_select
    ON forge.group_rate_limits
    FOR SELECT
    TO service_role
    USING (true);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE POLICY group_rate_limits_authenticated_insert
    ON forge.group_rate_limits
    FOR INSERT
    TO authenticated
    WITH CHECK (user_id = (SELECT auth.uid() AS uid));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE POLICY group_rate_limits_authenticated_update
    ON forge.group_rate_limits
    FOR UPDATE
    TO authenticated
    USING (user_id = (SELECT auth.uid() AS uid))
    WITH CHECK (user_id = (SELECT auth.uid() AS uid));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- -----------------------------------------------------------------------------
-- app_role_of: legacy role string derived from forge memberships
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COALESCE(
    (
      SELECT
        CASE
          -- platform-level super admin
          WHEN pm.platform_role IN ('platform_owner', 'platform_admin') THEN 'super_admin'
          -- tenant/institute admins
          WHEN tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin', 'moderator', 'staff') THEN 'admin'
          -- legacy-specific roles
          WHEN tm.tenant_role = 'placement_officer' THEN 'placement_officer'
          WHEN tm.tenant_role IN ('employer', 'recruiter') THEN 'employer'
          WHEN tm.tenant_role IN ('faculty', 'mentor', 'alumni') THEN 'alumni'
          WHEN tm.tenant_role = 'student' THEN 'student'
          WHEN tm.tenant_role = 'viewer' THEN 'alumni'
          ELSE 'alumni'
        END
      FROM forge.tenant_memberships tm
      LEFT JOIN forge.platform_memberships pm ON pm.user_id = tm.user_id AND pm.is_active = true
      WHERE tm.user_id = p_user_id
        AND tm.is_active = true
      ORDER BY
        CASE tm.tenant_role
          WHEN 'institute_owner' THEN 1
          WHEN 'tenant_admin' THEN 2
          WHEN 'admin' THEN 3
          WHEN 'moderator' THEN 4
          WHEN 'staff' THEN 5
          WHEN 'placement_officer' THEN 6
          WHEN 'employer' THEN 7
          WHEN 'recruiter' THEN 7
          WHEN 'faculty' THEN 8
          WHEN 'mentor' THEN 8
          WHEN 'alumni' THEN 9
          WHEN 'student' THEN 10
          WHEN 'viewer' THEN 11
          ELSE 99
        END
      LIMIT 1
    ),
    'alumni'
  );
$$;

REVOKE ALL ON FUNCTION forge.app_role_of(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.app_role_of(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- fc_is_fully_approved: canonical lifecycle_status='active' check
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.fc_is_fully_approved(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COALESCE(
    (SELECT lifecycle_status = 'active'
     FROM forge.profiles
     WHERE id = p_user_id),
    false
  );
$$;

REVOKE ALL ON FUNCTION forge.fc_is_fully_approved(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.fc_is_fully_approved(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- app_profile_is_rejected: canonical lifecycle_status='rejected' check
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.app_profile_is_rejected()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM forge.profiles
    WHERE id = auth.uid()
      AND lifecycle_status = 'rejected'
  );
$$;

REVOKE ALL ON FUNCTION forge.app_profile_is_rejected() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.app_profile_is_rejected() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- increment_group_rate_limit
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.increment_group_rate_limit(
  p_action_type text,
  p_max_per_window integer,
  p_window_interval interval DEFAULT '1 day'::interval
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_now timestamptz := now();
  v_row forge.group_rate_limits;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row
  FROM forge.group_rate_limits
  WHERE user_id = auth.uid()
    AND action_type = p_action_type
    AND window_start >= v_now - p_window_interval
  ORDER BY window_start DESC
  LIMIT 1;

  IF v_row.id IS NULL THEN
    INSERT INTO forge.group_rate_limits (user_id, action_type, window_start, count)
    VALUES (auth.uid(), p_action_type, date_trunc('day', v_now), 1);
    RETURN;
  END IF;

  IF v_row.count >= p_max_per_window THEN
    RAISE EXCEPTION 'RATE_LIMIT: Too many % actions in this window', p_action_type
      USING ERRCODE = '42901';
  END IF;

  UPDATE forge.group_rate_limits
  SET count = v_row.count + 1, updated_at = now()
  WHERE id = v_row.id;
END;
$$;

REVOKE ALL ON FUNCTION forge.increment_group_rate_limit(text, integer, interval) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.increment_group_rate_limit(text, integer, interval) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- get_user_role: alias used by some public RPCs
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_user_role(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT forge.app_role_of(p_user_id);
$$;

REVOKE ALL ON FUNCTION forge.get_user_role(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_user_role(uuid) TO authenticated, service_role;
