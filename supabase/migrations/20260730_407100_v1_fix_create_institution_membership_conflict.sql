-- Migration: 20260730_407100_v1_fix_create_institution_membership_conflict
-- Purpose: tenant_memberships unique key is (tenant_id, user_id, tenant_role),
--          not (tenant_id, user_id). Recreate create_institution with the
--          correct ON CONFLICT target and set granted_by.

BEGIN;

CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text,
  p_package_key text DEFAULT 'starter',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly'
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
    id, tenant_id, slug, name, legal_name, display_name, plan, domain, primary_domain,
    status, primary_color, logo_url, settings, created_by, onboarding_owner_id, activated_at
  ) VALUES (
    v_tenant_id, v_tenant_id, v_slug, p_name, p_name, p_name, p_package_key, p_domain, p_domain,
    'active', p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now()),
    v_user_id, v_user_id, now()
  );

  PERFORM public.assign_tenant_package(v_tenant_id, p_package_key, p_addon_keys, p_billing_cycle, v_user_id);

  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_default, is_active, granted_by)
  VALUES (v_tenant_id, v_user_id, 'institute_owner', true, true, v_user_id)
  ON CONFLICT (tenant_id, user_id, tenant_role) DO UPDATE SET
    is_default = true,
    is_active = true,
    granted_at = now();

  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      default_tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  RETURN v_tenant_id;
END;
$$;

COMMIT;
