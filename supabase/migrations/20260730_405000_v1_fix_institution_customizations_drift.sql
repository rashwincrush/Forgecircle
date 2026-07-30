-- Migration: 20260730_405000_v1_fix_institution_customizations_drift
-- Purpose: Remove the old (customization_type, key, value) inserts from
--          create_institution and update_institution_branding. The
--          tenant_customizations table was normalized to
--          (tenant_id, catalog_table, catalog_record_id, override_data) in the
--          canonical baseline, so the old inserts would fail at runtime.
--          Branding is already stored on the tenants row and in settings.

BEGIN;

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

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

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
    id, name, slug, domain, plan, status, primary_color, logo_url, settings
  ) VALUES (
    v_tenant_id, p_name, v_slug, p_domain, 'starter', 'active',
    p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  -- Switch user's default membership to the new institution. First, demote any
  -- existing default memberships.
  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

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

  -- Apply the selected discipline template pack
  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  RETURN v_tenant_id;
END;
$$;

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

  -- Apply / re-apply the discipline template pack when discipline changes
  IF p_discipline IS NOT NULL THEN
    PERFORM public.apply_template_pack(v_tenant_id, p_discipline);
  END IF;

  RETURN v_tenant;
END;
$$;

COMMIT;
