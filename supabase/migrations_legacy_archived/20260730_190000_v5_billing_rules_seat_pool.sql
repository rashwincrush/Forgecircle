BEGIN;

-- 1. Determine the active base package for a tenant, preferring higher tiers.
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
        AND te.is_addon = false
        AND te.status = 'active'
      ORDER BY
        CASE p.package_key
          WHEN 'enterprise' THEN 1
          WHEN 'growth'     THEN 2
          WHEN 'starter'    THEN 3
          ELSE 4
        END
      LIMIT 1
    ),
    (SELECT id FROM public.packages WHERE package_key = 'starter' AND is_custom = false LIMIT 1)
  );
$$;

-- 2. Count billable seats per tenant: only approved alumni and students.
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

-- 3. Refresh (or create) the active seat-pool row for a tenant.
CREATE OR REPLACE FUNCTION public.refresh_tenant_seat_pool(p_tenant_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package_id uuid;
  v_seats_used bigint;
BEGIN
  v_package_id := public.get_tenant_billing_package(p_tenant_id);
  IF v_package_id IS NULL THEN
    RETURN;
  END IF;

  v_seats_used := public.compute_tenant_billable_seats(p_tenant_id);

  INSERT INTO public.tenant_seat_pools (
    tenant_id, package_id, seats_limit, seats_used, seats_reserved, status
  )
  VALUES (
    p_tenant_id, v_package_id, 100, v_seats_used, 0, 'active'
  )
  ON CONFLICT (tenant_id, package_id)
  DO UPDATE SET
    seats_used = EXCLUDED.seats_used,
    seats_reserved = 0,
    status = 'active',
    updated_at = now();
END;
$$;

-- 4. Trigger function: keep tenant_seat_pools in sync when memberships change.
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

-- 5. Trigger function: keep tenant_seat_pools in sync when profile approval status changes.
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

-- 6. Backfill seat pools for every tenant that has memberships.
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT DISTINCT tenant_id FROM public.tenant_memberships LOOP
    PERFORM public.refresh_tenant_seat_pool(r.tenant_id);
  END LOOP;
END;
$$;

-- 7. Lock down the billing helper functions from anon / PUBLIC invocation.
REVOKE EXECUTE ON FUNCTION public.get_tenant_billing_package(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.compute_tenant_billable_seats(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.refresh_tenant_seat_pool(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.tenant_memberships_billing_refresh() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.profiles_billing_refresh() FROM anon, PUBLIC;

COMMIT;
