-- Epic 2 Phase 4 — Package Management Redesign
-- Adds super-admin-only RPCs to create and update packages.
-- Direct package/package_feature DML is blocked from the client by RLS,
-- so these SECURITY DEFINER functions are the canonical write path.

BEGIN;

CREATE OR REPLACE FUNCTION public.create_package(
  p_package_key text,
  p_display_name text,
  p_package_type text DEFAULT 'base',
  p_tier_order integer DEFAULT 0,
  p_price_monthly_cents integer DEFAULT 0,
  p_price_annual_cents integer DEFAULT 0,
  p_currency text DEFAULT 'INR',
  p_description text DEFAULT NULL,
  p_is_active boolean DEFAULT true,
  p_is_custom boolean DEFAULT false,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result public.packages%ROWTYPE;
BEGIN
  PERFORM public.require_super_admin();

  IF p_package_type NOT IN ('base', 'addon', 'individual', 'legacy') THEN
    RAISE EXCEPTION 'Invalid package_type: %', p_package_type USING ERRCODE = '23514';
  END IF;

  INSERT INTO public.packages (
    package_key, display_name, package_type, tier_order,
    price_monthly_cents, price_annual_cents, currency, description,
    is_active, is_custom, metadata
  ) VALUES (
    lower(regexp_replace(coalesce(p_package_key, ''), '\s+', '-', 'g')),
    p_display_name,
    p_package_type,
    p_tier_order,
    p_price_monthly_cents,
    p_price_annual_cents,
    upper(coalesce(p_currency, 'INR')),
    p_description,
    p_is_active,
    p_is_custom,
    p_metadata
  )
  RETURNING * INTO v_result;

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_package(
  p_package_id uuid,
  p_package_key text DEFAULT NULL,
  p_display_name text DEFAULT NULL,
  p_package_type text DEFAULT NULL,
  p_tier_order integer DEFAULT NULL,
  p_price_monthly_cents integer DEFAULT NULL,
  p_price_annual_cents integer DEFAULT NULL,
  p_currency text DEFAULT NULL,
  p_description text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_is_custom boolean DEFAULT NULL,
  p_metadata jsonb DEFAULT NULL
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result public.packages%ROWTYPE;
BEGIN
  PERFORM public.require_super_admin();

  IF NOT EXISTS (SELECT 1 FROM public.packages WHERE id = p_package_id) THEN
    RAISE EXCEPTION 'Package not found: %', p_package_id USING ERRCODE = 'P0002';
  END IF;

  IF p_package_type IS NOT NULL AND p_package_type NOT IN ('base', 'addon', 'individual', 'legacy') THEN
    RAISE EXCEPTION 'Invalid package_type: %', p_package_type USING ERRCODE = '23514';
  END IF;

  UPDATE public.packages SET
    package_key = coalesce(p_package_key, package_key),
    display_name = coalesce(p_display_name, display_name),
    package_type = coalesce(p_package_type, package_type),
    tier_order = coalesce(p_tier_order, tier_order),
    price_monthly_cents = coalesce(p_price_monthly_cents, price_monthly_cents),
    price_annual_cents = coalesce(p_price_annual_cents, price_annual_cents),
    currency = coalesce(upper(p_currency), currency),
    description = coalesce(p_description, description),
    is_active = coalesce(p_is_active, is_active),
    is_custom = coalesce(p_is_custom, is_custom),
    metadata = coalesce(p_metadata, metadata),
    updated_at = now()
  WHERE id = p_package_id
  RETURNING * INTO v_result;

  RETURN v_result;
END;
$function$;

GRANT EXECUTE ON FUNCTION public.create_package(text, text, text, integer, integer, integer, text, text, boolean, boolean, jsonb) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.create_package(text, text, text, integer, integer, integer, text, text, boolean, boolean, jsonb) FROM anon, PUBLIC;

GRANT EXECUTE ON FUNCTION public.update_package(uuid, text, text, text, integer, integer, integer, text, text, boolean, boolean, jsonb) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.update_package(uuid, text, text, text, integer, integer, integer, text, text, boolean, boolean, jsonb) FROM anon, PUBLIC;

COMMIT;
