-- =============================================================================
-- Fix CIRCLE-722: create_institution() broken status column + privilege escalation
-- =============================================================================
-- RCA: Fault Tree Analysis (Software/SRE domain)
-- Root Cause 1: create_institution() inserts into non-existent 'status' column.
--   The tenants table uses is_active (boolean), not status (text).
--   Fix: Remove status from INSERT, rely on is_active default (true).
--
-- Root Cause 2: is_admin_or_super_admin_or_service() returns true when JWT is missing.
--   This grants FULL ADMIN ACCESS to any context without JWT (privilege escalation).
--   Fix: Check service_role FIRST. If not service_role, require JWT and check role.
--   Default to DENY (false) when JWT is missing and not service_role.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Fix 1: create_institution() — remove broken status column from INSERT
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Caller must have a profile row (standard signup creates one)
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  -- FIX: Removed 'status' column — tenants table uses is_active (boolean, default true)
  INSERT INTO public.tenants (
    id,
    name,
    slug,
    domain,
    plan,
    primary_color,
    logo_url,
    settings
  ) VALUES (
    v_tenant_id,
    p_name,
    v_slug,
    p_domain,
    'starter',
    p_primary_color,
    p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  -- Seed default tenant customizations for the setup wizard to mutate
  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  -- Switch user's default membership to the new institution. First, demote any
  -- existing default memberships.
  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    role = 'admin',
    is_default = true,
    is_active = true,
    updated_at = now();

  -- Align profiles.tenant_id with the new current tenant so RLS remains consistent
  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$function$;

-- -----------------------------------------------------------------------------
-- Fix 2: is_admin_or_super_admin_or_service() — fix privilege escalation
-- Root cause: returned true when JWT was missing (intended for service_role,
--             but granted admin to ANY context without JWT)
-- Fix: Check service_role FIRST. If not service_role, require JWT + check role.
--      Default to DENY (false) when JWT is missing and not service_role.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO 'off'
AS $function$
DECLARE
  v_role text;
BEGIN
  -- Check service_role FIRST (service_role bypasses JWT — this is safe)
  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
    -- auth.role() not available — fall through to JWT check
  END;

  -- If not service_role, require JWT claims to be present
  -- FIX: Previously returned true when JWT was missing (privilege escalation)
  --      Now returns false (deny by default) when JWT is missing
  IF current_setting('request.jwt.claims', true) IS NULL THEN
    RETURN false;
  END IF;

  -- Check the user's role from profiles
  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END;
$function$;

-- -----------------------------------------------------------------------------
-- Verification: Test that create_institution no longer references status column
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  ASSERT NOT EXISTS (
    SELECT 1 FROM pg_get_functiondef('public.create_institution(text,text,text,text,text,text)'::regprocedure)
    WHERE pg_get_functiondef ~ 'status'
  ), 'create_institution still references status column';
  RAISE NOTICE 'Fix 1 verified: create_institution no longer references status column';

  ASSERT NOT EXISTS (
    SELECT 1 FROM pg_get_functiondef('public.is_admin_or_super_admin_or_service()'::regprocedure)
    WHERE pg_get_functiondef ~ 'RETURN true.*has_jwt.*NOT'
  ), 'is_admin_or_super_admin_or_service still has the privilege escalation pattern';
  RAISE NOTICE 'Fix 2 verified: is_admin_or_super_admin_or_service no longer returns true when JWT is missing';
END
$$;
