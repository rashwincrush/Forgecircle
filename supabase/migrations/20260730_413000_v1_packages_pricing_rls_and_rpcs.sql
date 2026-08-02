-- Migration: Add packages pricing/custom columns, tighten RLS, and create package management RPCs
-- Date: 2026-07-30
-- Verifies: db_health_check.sql

BEGIN;

-- 1. Add missing columns to packages
ALTER TABLE public.packages
  ADD COLUMN IF NOT EXISTS price_monthly_cents integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS price_annual_cents integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS currency text NOT NULL DEFAULT 'INR',
  ADD COLUMN IF NOT EXISTS is_custom boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS is_public boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS is_default boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS metadata jsonb NOT NULL DEFAULT '{}'::jsonb;

-- 2. Backfill existing packages (pricing is deferred, so all prices are 0; currency is INR)
UPDATE public.packages
SET
  is_custom = false,
  is_public = CASE WHEN package_key = 'default' THEN false ELSE true END,
  is_default = CASE WHEN package_key = 'default' THEN true ELSE false END,
  price_monthly_cents = 0,
  price_annual_cents = 0,
  currency = 'INR',
  metadata = '{}'::jsonb
WHERE price_monthly_cents = 0 AND price_annual_cents = 0; -- idempotent guard

-- 3. Tighten packages RLS
DROP POLICY IF EXISTS "packages_select" ON public.packages;
DROP POLICY IF EXISTS "packages_platform_write" ON public.packages;

-- Public packages visible to everyone (used by tenant setup, pricing page)
CREATE POLICY "packages_select"
  ON public.packages
  FOR SELECT
  TO anon, authenticated
  USING (
    is_active = true
    AND is_public = true
    AND is_custom = false
  );

-- Package management for platform admins and tenant managers
CREATE POLICY "packages_platform_manage"
  ON public.packages
  FOR ALL
  TO authenticated
  USING (
    public.has_platform_permission('platform.packages.manage')
    OR public.has_platform_permission('platform.tenants.manage')
  )
  WITH CHECK (
    public.has_platform_permission('platform.packages.manage')
    OR public.has_platform_permission('platform.tenants.manage')
  );

-- 4. create_package RPC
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
  p_is_public boolean DEFAULT true,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package public.packages;
  v_platform_tenant_id uuid := '00000000-0000-0000-0000-000000000001'::uuid;
BEGIN
  IF NOT (
    public.has_platform_permission('platform.packages.manage')
    OR public.has_platform_permission('platform.tenants.manage')
  ) THEN
    RAISE EXCEPTION 'Permission denied: platform package management required' USING ERRCODE = '42501';
  END IF;

  IF p_package_type NOT IN ('base', 'addon') THEN
    RAISE EXCEPTION 'Invalid package_type: % (expected base or addon)', p_package_type USING ERRCODE = '23514';
  END IF;

  INSERT INTO public.packages (
    package_key,
    display_name,
    package_type,
    tier_order,
    price_monthly_cents,
    price_annual_cents,
    currency,
    description,
    is_active,
    is_custom,
    is_public,
    is_default,
    metadata,
    tenant_id
  ) VALUES (
    p_package_key,
    p_display_name,
    p_package_type,
    p_tier_order,
    p_price_monthly_cents,
    p_price_annual_cents,
    p_currency,
    p_description,
    p_is_active,
    p_is_custom,
    p_is_public,
    false,
    p_metadata,
    v_platform_tenant_id
  )
  RETURNING * INTO v_package;

  RETURN v_package;
END;
$$;

-- 5. update_package RPC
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
  p_is_public boolean DEFAULT NULL,
  p_metadata jsonb DEFAULT NULL
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package public.packages;
BEGIN
  IF NOT (
    public.has_platform_permission('platform.packages.manage')
    OR public.has_platform_permission('platform.tenants.manage')
  ) THEN
    RAISE EXCEPTION 'Permission denied: platform package management required' USING ERRCODE = '42501';
  END IF;

  IF p_package_type IS NOT NULL AND p_package_type NOT IN ('base', 'addon') THEN
    RAISE EXCEPTION 'Invalid package_type: % (expected base or addon)', p_package_type USING ERRCODE = '23514';
  END IF;

  UPDATE public.packages
  SET
    package_key = COALESCE(p_package_key, package_key),
    display_name = COALESCE(p_display_name, display_name),
    package_type = COALESCE(p_package_type, package_type),
    tier_order = COALESCE(p_tier_order, tier_order),
    price_monthly_cents = COALESCE(p_price_monthly_cents, price_monthly_cents),
    price_annual_cents = COALESCE(p_price_annual_cents, price_annual_cents),
    currency = COALESCE(p_currency, currency),
    description = COALESCE(p_description, description),
    is_active = COALESCE(p_is_active, is_active),
    is_custom = COALESCE(p_is_custom, is_custom),
    is_public = COALESCE(p_is_public, is_public),
    metadata = COALESCE(p_metadata, metadata),
    updated_at = now()
  WHERE id = p_package_id
  RETURNING * INTO v_package;

  IF v_package IS NULL THEN
    RAISE EXCEPTION 'Package % not found', p_package_id USING ERRCODE = 'no_data_found';
  END IF;

  RETURN v_package;
END;
$$;

-- 6. Lock down package management RPCs from anon/public
REVOKE EXECUTE ON FUNCTION public.create_package FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.update_package FROM anon, PUBLIC;

COMMIT;
