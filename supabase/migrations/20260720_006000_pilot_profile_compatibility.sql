-- =============================================================================
-- Pilot Profile Compatibility (Option A)
-- Date: 2026-07-20
-- =============================================================================
-- Adds legacy compatibility columns to public.profiles for the pilot, so the
-- existing frontend can read role and status fields while the long-term V2
-- authority remains platform_memberships / tenant_memberships.
--
-- Compatibility columns are marked PILOT COMPATIBILITY in comments and should
-- be removed or deprecated after the frontend is fully migrated.
-- =============================================================================

BEGIN;

-- 1. Add compatibility columns to public.profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS role text,
  ADD COLUMN IF NOT EXISTS is_active boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS is_approved boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS approval_status text NOT NULL DEFAULT 'approved',
  ADD COLUMN IF NOT EXISTS alumni_verification_status text,
  ADD COLUMN IF NOT EXISTS blocked_at timestamptz,
  ADD COLUMN IF NOT EXISTS blocked_reason text,
  ADD COLUMN IF NOT EXISTS warned_until timestamptz,
  ADD COLUMN IF NOT EXISTS warning_reason text;

COMMENT ON COLUMN public.profiles.role IS
  'PILOT COMPATIBILITY: denormalized legacy role derived from platform_memberships and tenant_memberships. Long-term authority remains in those tables.';
COMMENT ON COLUMN public.profiles.is_active IS
  'PILOT COMPATIBILITY: legacy active flag. Long-term lifecycle state is lifecycle_status.';
COMMENT ON COLUMN public.profiles.is_approved IS
  'PILOT COMPATIBILITY: legacy approval flag. Long-term approval state is lifecycle_status / verification tables.';
COMMENT ON COLUMN public.profiles.approval_status IS
  'PILOT COMPATIBILITY: legacy approval status string.';
COMMENT ON COLUMN public.profiles.alumni_verification_status IS
  'PILOT COMPATIBILITY: legacy alumni verification status.';
COMMENT ON COLUMN public.profiles.blocked_at IS
  'PILOT COMPATIBILITY: legacy moderation timestamp.';
COMMENT ON COLUMN public.profiles.blocked_reason IS
  'PILOT COMPATIBILITY: legacy moderation reason.';
COMMENT ON COLUMN public.profiles.warned_until IS
  'PILOT COMPATIBILITY: legacy warning expiration.';
COMMENT ON COLUMN public.profiles.warning_reason IS
  'PILOT COMPATIBILITY: legacy warning reason.';

UPDATE public.profiles
SET is_active = true,
    is_approved = true,
    approval_status = 'approved'
WHERE is_active IS NULL OR is_approved IS NULL OR approval_status IS NULL;

-- 2. Derive a legacy role string from V2 membership tables
CREATE OR REPLACE FUNCTION public.derive_legacy_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    -- Platform roles take precedence
    (
      SELECT CASE pm.role::text
        WHEN 'platform_owner' THEN 'super_admin'
        WHEN 'platform_admin' THEN 'super_admin'
        WHEN 'implementation_admin' THEN 'admin'
        WHEN 'support_admin' THEN 'admin'
        WHEN 'billing_admin' THEN 'admin'
        WHEN 'auditor' THEN 'admin'
      END
      FROM public.platform_memberships pm
      WHERE pm.user_id = p_user_id
        AND pm.is_active = true
      ORDER BY array_position(
        ARRAY['platform_owner','platform_admin','implementation_admin','support_admin','billing_admin','auditor']::text[],
        pm.role::text
      )
      LIMIT 1
    ),
    -- Then tenant roles
    (
      SELECT CASE tm.role::text
        WHEN 'tenant_owner' THEN 'admin'
        WHEN 'tenant_admin' THEN 'admin'
        WHEN 'alumni_admin' THEN 'admin'
        WHEN 'content_moderator' THEN 'admin'
        WHEN 'placement_admin' THEN 'placement_officer'
        WHEN 'placement_officer' THEN 'placement_officer'
        WHEN 'employer' THEN 'employer'
        WHEN 'mentor' THEN 'alumni'
        WHEN 'alumni' THEN 'alumni'
        WHEN 'student' THEN 'student'
        WHEN 'member' THEN 'alumni'
      END
      FROM public.tenant_memberships tm
      WHERE tm.user_id = p_user_id
        AND tm.is_active = true
      ORDER BY array_position(
        ARRAY['tenant_owner','tenant_admin','alumni_admin','content_moderator','placement_admin','placement_officer','employer','mentor','alumni','student','member']::text[],
        tm.role::text
      )
      LIMIT 1
    )
  );
$$;

COMMENT ON FUNCTION public.derive_legacy_role(uuid) IS
  'PILOT COMPATIBILITY: maps V2 platform/tenant roles to legacy role strings.';

-- 3. Sync profiles.role from membership tables
CREATE OR REPLACE FUNCTION public.sync_profile_role(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  UPDATE public.profiles
  SET role = public.derive_legacy_role(p_user_id),
      updated_at = now()
  WHERE id = p_user_id;
END;
$$;

-- 4. Trigger to keep profiles.role in sync when memberships change
CREATE OR REPLACE FUNCTION public.trg_sync_profile_role()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
  ELSE
    v_user_id := NEW.user_id;
  END IF;

  PERFORM public.sync_profile_role(v_user_id);
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_platform_memberships_sync_role ON public.platform_memberships;
CREATE TRIGGER trg_platform_memberships_sync_role
  AFTER INSERT OR UPDATE OR DELETE ON public.platform_memberships
  FOR EACH ROW EXECUTE FUNCTION public.trg_sync_profile_role();

DROP TRIGGER IF EXISTS trg_tenant_memberships_sync_role ON public.tenant_memberships;
CREATE TRIGGER trg_tenant_memberships_sync_role
  AFTER INSERT OR UPDATE OR DELETE ON public.tenant_memberships
  FOR EACH ROW EXECUTE FUNCTION public.trg_sync_profile_role();

-- 5. get_my_profile_full() RPC used by AuthContext and Profile components
CREATE OR REPLACE FUNCTION public.get_my_profile_full()
RETURNS SETOF public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM public.sync_profile_role(auth.uid());
  RETURN QUERY
  SELECT *
  FROM public.profiles
  WHERE id = auth.uid();
END;
$$;

-- Restrict execute so only authenticated/service_role can call it
REVOKE ALL ON FUNCTION public.get_my_profile_full() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_profile_full() TO authenticated, service_role;

-- Helper functions are internal; do not expose to app roles
REVOKE ALL ON FUNCTION public.derive_legacy_role(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.sync_profile_role(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.derive_legacy_role(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.sync_profile_role(uuid) TO service_role;

COMMIT;
