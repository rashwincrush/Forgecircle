-- ============================================================================
-- Gate 1: Secure Tenant Foundation
-- ============================================================================
-- Scope:
--   - Add tenant_memberships.is_default for explicit tenant selection.
--   - Replace current_tenant_id() silent oldest-membership fallback with
--     is_default based selection.
--   - Make is_tenant_admin() per-tenant (checks tenant_memberships for the
--     current tenant, not the global profiles.role).
--   - Ensure profiles.tenant_id is set on insert and protected by a
--     RESTRICTIVE tenant-scope RLS policy.
--
-- Safety:
--   - multi_tenant_enabled stays false; current_tenant_id() returns the
--     default tenant in single-tenant mode, so existing behavior is preserved.
--   - Existing memberships are marked is_default = true (one per user today).
--   - A trigger ensures a user always has at least one default membership.
--   - Tenant_id IS NULL is allowed during the transition for any stragglers.
-- ============================================================================

-- ─── 1. tenant_memberships.is_default ───────────────────────────────────────

ALTER TABLE public.tenant_memberships
  ADD COLUMN IF NOT EXISTS is_default boolean DEFAULT false;

-- Mark every existing membership as default. Today each user has exactly one.
UPDATE public.tenant_memberships
SET is_default = true
WHERE is_default = false OR is_default IS NULL;

ALTER TABLE public.tenant_memberships
  ALTER COLUMN is_default SET NOT NULL;

-- One default membership per user.
DROP INDEX IF EXISTS idx_tenant_memberships_default_per_user;
CREATE UNIQUE INDEX idx_tenant_memberships_default_per_user
  ON public.tenant_memberships (user_id)
  WHERE is_default = true;

-- Trigger: ensure a user always has a default membership.
CREATE OR REPLACE FUNCTION public.trg_ensure_default_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.tenant_memberships
      WHERE user_id = NEW.user_id AND is_default = true
    ) THEN
      NEW.is_default := true;
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.is_default = true AND NEW.is_default = false THEN
      IF NOT EXISTS (
        SELECT 1 FROM public.tenant_memberships
        WHERE user_id = NEW.user_id
          AND is_default = true
          AND id <> NEW.id
      ) THEN
        NEW.is_default := true;
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS ensure_default_membership ON public.tenant_memberships;
CREATE TRIGGER ensure_default_membership
  BEFORE INSERT OR UPDATE ON public.tenant_memberships
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_ensure_default_membership();

-- ─── 2. current_tenant_id() — explicit default selection, no silent fallback ─

CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_default = true
      LIMIT 1
    )
  END;
$$;

COMMENT ON FUNCTION public.current_tenant_id() IS
  'Returns the caller''s explicitly selected tenant. Single-tenant mode returns the default tenant. Multi-tenant mode requires a tenant_memberships row with is_default=true; returns NULL if none exists (RLS denies). No silent oldest-membership fallback.';

-- ─── 3. is_tenant_admin() — per-tenant admin check ──────────────────────────

CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$$;

COMMENT ON FUNCTION public.is_tenant_admin() IS
  'True when the caller has an admin or super_admin membership for the current tenant. Uses tenant_memberships, not the global profiles.role.';

-- ─── 4. profiles.tenant_id backfill + insert safety ─────────────────────────

-- Backfill any NULL values to the default tenant (should already be set).
UPDATE public.profiles
SET tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
WHERE tenant_id IS NULL;

-- Trigger: set tenant_id on insert if the client did not provide one.
CREATE OR REPLACE FUNCTION public.trg_profiles_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := public.current_tenant_id();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_set_tenant_id ON public.profiles;
CREATE TRIGGER profiles_set_tenant_id
  BEFORE INSERT ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_profiles_set_tenant_id();

-- Index for the new RLS policy.
CREATE INDEX IF NOT EXISTS idx_profiles_tenant_id
  ON public.profiles (tenant_id);

-- ─── 5. RESTRICTIVE tenant-scope RLS on profiles ────────────────────────────

DROP POLICY IF EXISTS "profiles_tenant_scope" ON public.profiles;
CREATE POLICY "profiles_tenant_scope"
  ON public.profiles
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    OR tenant_id IS NULL
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    OR tenant_id IS NULL
  );

-- Refresh the view cache so the new policy is visible immediately.
NOTIFY pgrst, 'reload schema';
