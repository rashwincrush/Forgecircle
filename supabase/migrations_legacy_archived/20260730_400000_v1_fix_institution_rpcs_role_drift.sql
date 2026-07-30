-- Migration: 20260730_400000_v1_fix_institution_rpcs_role_drift
-- Date: 2026-07-30
-- Purpose: Epic 3 Phase 0 — fix self-serve institution RPCs that still reference
--          the legacy `role` column in `profiles` / `tenant_memberships`, and add
--          the stub `apply_template_pack` engine that will be implemented in the
--          next migration.
-- Safety: CREATE OR REPLACE, additive column, re-runnable.

BEGIN;

-- tenant_invitations currently stores `status` + `token` but the invitation
-- creation RPC also needs to remember the intended role for the invitee.
ALTER TABLE public.tenant_invitations
  ADD COLUMN IF NOT EXISTS role text;

-- =============================================================================
-- apply_template_pack (stub)
-- =============================================================================
CREATE OR REPLACE FUNCTION public.apply_template_pack(
  p_tenant_id uuid,
  p_discipline text DEFAULT 'generic'
) RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_tenant public.tenants%ROWTYPE;
BEGIN
  UPDATE public.tenants
  SET
    settings = COALESCE(settings, '{}'::jsonb) || jsonb_build_object('discipline', p_discipline),
    updated_at = now()
  WHERE id = p_tenant_id
  RETURNING * INTO v_tenant;

  RETURN v_tenant;
END;
$$;

-- =============================================================================
-- create_institution
-- Creates a self-serve institution, sets the creator as institute_owner, and
-- applies the selected discipline template pack.
-- =============================================================================
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic'
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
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

  INSERT INTO public.tenants (
    id,
    name,
    slug,
    domain,
    plan,
    status,
    primary_color,
    logo_url,
    settings
  ) VALUES (
    v_tenant_id,
    p_name,
    v_slug,
    p_domain,
    'starter',
    'active',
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

  -- Creator of the institution is the institute_owner
  INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'institute_owner', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    tenant_role = 'institute_owner',
    is_default = true,
    is_active = true,
    updated_at = now();

  -- Align profiles.tenant_id with the new current tenant so RLS remains consistent
  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  -- Apply the selected discipline template pack (engine stub for now)
  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  RETURN v_tenant_id;
END;
$$;

-- =============================================================================
-- create_tenant
-- Platform admin / owner / implementation officer provisioned tenant.
-- =============================================================================
CREATE OR REPLACE FUNCTION public.create_tenant(
  p_slug text,
  p_name text,
  p_plan text DEFAULT 'starter',
  p_primary_color text DEFAULT '#2563EB',
  p_domain text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_settings jsonb DEFAULT '{}'
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_tenant_id uuid;
  v_is_admin boolean;
BEGIN
  -- Platform permission check (replaces broken profiles.role = 'super_admin')
  v_is_admin := public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage');

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only platform admins can create tenants' USING ERRCODE = '42501';
  END IF;

  -- Validate plan
  IF p_plan NOT IN ('starter', 'growth', 'enterprise') THEN
    RAISE EXCEPTION 'Invalid plan: %. Must be starter, growth, or enterprise', p_plan;
  END IF;

  -- Create tenant
  INSERT INTO public.tenants (slug, name, plan, primary_color, domain, logo_url, settings)
  VALUES (p_slug, p_name, p_plan, p_primary_color, p_domain, p_logo_url, p_settings)
  RETURNING id INTO v_tenant_id;

  RETURN v_tenant_id;
END;
$$;

-- =============================================================================
-- create_tenant_invitation
-- =============================================================================
CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'student'
) RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = p_tenant_id
      AND is_active = true
      AND tenant_role IN ('institute_owner', 'tenant_admin', 'admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_invitations (tenant_id, email, role, status, token, invited_by)
  VALUES (
    p_tenant_id,
    lower(trim(p_email)),
    p_role,
    'pending',
    encode(gen_random_bytes(32), 'hex'),
    v_user_id
  )
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;

-- =============================================================================
-- update_institution_branding
-- =============================================================================
CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL,
  p_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_sidebar_background text DEFAULT NULL,
  p_discipline text DEFAULT NULL
) RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, public.current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  -- Verify caller is an admin of the target tenant
  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND tenant_role IN ('admin', 'super_admin', 'institute_owner', 'tenant_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenants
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
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_logo_url IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_sidebar_background IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', p_sidebar_background))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  -- Apply / re-apply the discipline template pack when discipline changes
  IF p_discipline IS NOT NULL THEN
    PERFORM public.apply_template_pack(v_tenant_id, p_discipline);
  END IF;

  RETURN v_tenant;
END;
$$;

COMMIT;
