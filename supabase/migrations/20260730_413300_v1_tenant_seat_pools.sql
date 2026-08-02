-- Migration: Restore tenant_seat_pools table, billing helpers, and refresh triggers
-- Date: 2026-07-30

BEGIN;

-- 1. Table
CREATE TABLE IF NOT EXISTS public.tenant_seat_pools (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  package_id uuid NOT NULL,
  seats_limit integer NOT NULL DEFAULT 100,
  seats_used integer NOT NULL DEFAULT 0,
  seats_reserved integer NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active',
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

-- 2. Constraints / indexes
ALTER TABLE public.tenant_seat_pools
  ADD CONSTRAINT tenant_seat_pools_tenant_id_package_id_key UNIQUE (tenant_id, package_id);

CREATE INDEX IF NOT EXISTS tenant_seat_pools_tenant_id_idx ON public.tenant_seat_pools(tenant_id);
CREATE INDEX IF NOT EXISTS tenant_seat_pools_package_id_idx ON public.tenant_seat_pools(package_id);

ALTER TABLE public.tenant_seat_pools
  ADD CONSTRAINT tenant_seat_pools_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;

ALTER TABLE public.tenant_seat_pools
  ADD CONSTRAINT tenant_seat_pools_package_id_fkey FOREIGN KEY (package_id) REFERENCES public.packages(id) ON DELETE CASCADE;

-- 3. RLS
ALTER TABLE public.tenant_seat_pools ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "tenant_seat_pools_select" ON public.tenant_seat_pools;
DROP POLICY IF EXISTS "tenant_seat_pools_write" ON public.tenant_seat_pools;

CREATE POLICY "tenant_seat_pools_select"
  ON public.tenant_seat_pools
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_platform_permission('platform.tenants.manage')
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

CREATE POLICY "tenant_seat_pools_write"
  ON public.tenant_seat_pools
  FOR ALL
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

-- 4. Helpers
CREATE OR REPLACE FUNCTION public.get_tenant_billing_package(p_tenant_id uuid)
RETURNS uuid
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (
      SELECT te.package_id
      FROM public.tenant_entitlements te
      JOIN public.packages p ON p.id = te.package_id
      WHERE te.tenant_id = p_tenant_id
        AND te.is_active = true
        AND p.package_type = 'base'
      ORDER BY p.is_default ASC, p.tier_order DESC
      LIMIT 1
    ),
    (SELECT id FROM public.packages WHERE package_key = 'default' AND is_active = true LIMIT 1)
  );
$$;

CREATE OR REPLACE FUNCTION public.compute_tenant_billable_seats(p_tenant_id uuid)
RETURNS bigint
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COUNT(*)::bigint
  FROM public.tenant_memberships tm
  JOIN public.profiles p ON p.id = tm.user_id
  WHERE tm.tenant_id = p_tenant_id
    AND tm.is_active = true
    AND tm.tenant_role IN ('alumni', 'student')
    AND p.approval_status = 'approved'
    AND p.is_deleted IS DISTINCT FROM true;
$$;

CREATE OR REPLACE FUNCTION public.refresh_tenant_seat_pool(p_tenant_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package_id uuid;
  v_seats_used bigint;
  v_seats_limit int;
BEGIN
  v_package_id := public.get_tenant_billing_package(p_tenant_id);
  IF v_package_id IS NULL THEN
    RETURN;
  END IF;

  v_seats_used := public.compute_tenant_billable_seats(p_tenant_id);

  SELECT COALESCE((metadata->>'max_users')::int, 100)
    INTO v_seats_limit
  FROM public.packages
  WHERE id = v_package_id;

  IF v_seats_limit IS NULL OR v_seats_limit <= 0 THEN
    v_seats_limit := 100;
  END IF;

  INSERT INTO public.tenant_seat_pools (
    tenant_id, package_id, seats_limit, seats_used, seats_reserved, status
  )
  VALUES (
    p_tenant_id, v_package_id, v_seats_limit, v_seats_used::int, 0, 'active'
  )
  ON CONFLICT (tenant_id, package_id)
  DO UPDATE SET
    seats_limit    = EXCLUDED.seats_limit,
    seats_used     = EXCLUDED.seats_used,
    seats_reserved = 0,
    status         = 'active',
    updated_at     = now();
END;
$$;

-- 5. Triggers
CREATE OR REPLACE FUNCTION public.tenant_memberships_billing_refresh()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF (TG_OP = 'DELETE') THEN
    PERFORM public.refresh_tenant_seat_pool(OLD.tenant_id);
    RETURN OLD;
  ELSIF (TG_OP = 'UPDATE' AND OLD.tenant_id IS DISTINCT FROM NEW.tenant_id) THEN
    PERFORM public.refresh_tenant_seat_pool(OLD.tenant_id);
    PERFORM public.refresh_tenant_seat_pool(NEW.tenant_id);
    RETURN NEW;
  ELSE
    PERFORM public.refresh_tenant_seat_pool(NEW.tenant_id);
    RETURN NEW;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS tenant_memberships_billing_refresh_trigger ON public.tenant_memberships;
CREATE TRIGGER tenant_memberships_billing_refresh_trigger
  AFTER INSERT OR UPDATE OR DELETE ON public.tenant_memberships
  FOR EACH ROW EXECUTE FUNCTION public.tenant_memberships_billing_refresh();

CREATE OR REPLACE FUNCTION public.profiles_billing_refresh()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  r record;
BEGIN
  IF OLD.approval_status IS DISTINCT FROM NEW.approval_status OR OLD.is_deleted IS DISTINCT FROM NEW.is_deleted THEN
    FOR r IN
      SELECT DISTINCT tenant_id
      FROM public.tenant_memberships
      WHERE user_id = NEW.id AND is_active = true
    LOOP
      PERFORM public.refresh_tenant_seat_pool(r.tenant_id);
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_billing_refresh_trigger ON public.profiles;
CREATE TRIGGER profiles_billing_refresh_trigger
  AFTER UPDATE OF approval_status, is_deleted ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.profiles_billing_refresh();

-- 6. Backfill seat pools for every tenant
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT id FROM public.tenants LOOP
    PERFORM public.refresh_tenant_seat_pool(r.id);
  END LOOP;
END $$;

-- 7. Revoke anon/public grants
REVOKE EXECUTE ON FUNCTION public.get_tenant_billing_package(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.compute_tenant_billable_seats(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.refresh_tenant_seat_pool(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.tenant_memberships_billing_refresh() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.profiles_billing_refresh() FROM anon, PUBLIC;

COMMIT;
