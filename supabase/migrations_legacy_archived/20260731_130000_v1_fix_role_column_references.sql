-- CIRCLE-1034: Fix non-existent role column references in update_institution_branding and update_tenant
-- Date: 2026-07-31
-- Issue: update_institution_branding references tenant_memberships.role (should be tenant_role)
--        update_tenant references profiles.role (should use is_super_admin() / has_platform_permission_for_user)

-- Fix 1: update_institution_branding — use tenant_role instead of role, use canonical roles
CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL::uuid,
  p_name text DEFAULT NULL::text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT NULL::text,
  p_logo_url text DEFAULT NULL::text,
  p_sidebar_background text DEFAULT NULL::text,
  p_discipline text DEFAULT NULL::text
)
RETURNS tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  -- Verify caller is an admin of the target tenant (CIRCLE-1034: use tenant_role, not role)
  SELECT EXISTS (
    SELECT 1 FROM tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND tenant_role IN ('institute_owner', 'admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE tenants
  SET
    name = coalesce(p_name, name),
    domain = coalesce(p_domain, domain),
    primary_color = coalesce(p_primary_color, primary_color),
    logo_url = coalesce(p_logo_url, logo_url),
    settings = case
      when p_discipline is null then settings
      else settings || jsonb_build_object('discipline', p_discipline)
    end,
    updated_at = now()
  WHERE id = v_tenant_id
  RETURNING * INTO v_tenant;

  IF p_primary_color IS NOT NULL THEN
    INSERT INTO tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_logo_url IS NOT NULL THEN
    INSERT INTO tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_sidebar_background IS NOT NULL THEN
    INSERT INTO tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', p_sidebar_background))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  RETURN v_tenant;
END;
$function$;

-- Fix 2: update_tenant — use canonical authorization instead of profiles.role
CREATE OR REPLACE FUNCTION public.update_tenant(
  p_tenant_id uuid,
  p_name text DEFAULT NULL::text,
  p_plan text DEFAULT NULL::text,
  p_primary_color text DEFAULT NULL::text,
  p_domain text DEFAULT NULL::text,
  p_logo_url text DEFAULT NULL::text,
  p_is_active boolean DEFAULT NULL::boolean,
  p_settings jsonb DEFAULT NULL::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_can_manage boolean;
BEGIN
  -- CIRCLE-1034: Use canonical authorization pattern instead of profiles.role
  v_can_manage := public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
                  OR public.is_super_admin();

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform admins can update tenants' USING ERRCODE = '42501';
  END IF;

  UPDATE tenants SET
    name = COALESCE(p_name, name),
    plan = COALESCE(p_plan, plan),
    primary_color = COALESCE(p_primary_color, primary_color),
    domain = COALESCE(p_domain, domain),
    logo_url = COALESCE(p_logo_url, logo_url),
    is_active = COALESCE(p_is_active, is_active),
    settings = COALESCE(p_settings, settings),
    updated_at = now()
  WHERE id = p_tenant_id;
END;
$function$;
