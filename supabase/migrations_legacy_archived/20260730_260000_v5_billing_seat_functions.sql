-- Migration: v5 Billing & Seat Function Verification
-- Objective: Ensure billing/seat functions count only approved alumni and students
-- and that seat pool limits derive from package metadata instead of a hardcoded
-- 100-seat cap.

BEGIN;

-- 1. Add max_users to Complete Campus package metadata (preserving existing keys)
UPDATE packages
SET metadata = metadata || '{"max_users": 50000}'::jsonb
WHERE package_key = 'enterprise'
  AND package_type = 'base'
  AND is_active = true
  AND is_custom = false
  AND currency = 'USD'
  AND (metadata->>'max_users') IS NULL;

-- 2. Ensure starter and growth have numeric max_users metadata (idempotent)
UPDATE packages
SET metadata = jsonb_set(metadata, '{max_users}', to_jsonb(GREATEST((metadata->>'max_users')::int, 100)))
WHERE package_key = 'starter'
  AND package_type = 'base'
  AND is_active = true
  AND is_custom = false
  AND currency = 'USD';

UPDATE packages
SET metadata = jsonb_set(metadata, '{max_users}', to_jsonb(GREATEST((metadata->>'max_users')::int, 1000)))
WHERE package_key = 'growth'
  AND package_type = 'base'
  AND is_active = true
  AND is_custom = false
  AND currency = 'USD';

-- 3. Recreate refresh_tenant_seat_pool so it derives seats_limit from package metadata
CREATE OR REPLACE FUNCTION public.refresh_tenant_seat_pool(p_tenant_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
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
$function$;

-- 4. Refresh seat pools for all tenants
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT id FROM public.tenants LOOP
    PERFORM public.refresh_tenant_seat_pool(r.id);
  END LOOP;
END $$;

COMMIT;
