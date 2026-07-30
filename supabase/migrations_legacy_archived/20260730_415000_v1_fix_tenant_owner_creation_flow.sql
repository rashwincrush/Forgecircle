-- ============================================================================
-- Fix Tenant Owner Creation Flow — Triggers, Role Assignment, Schema
-- Date: 2026-07-30
-- Purpose:
--   1. Fix ensure_profile_for_new_user to set tenant_id from user metadata
--   2. Fix handle_new_user_tenant_membership to use tenant_role (not role) column
--      and read intended role from auth.users.raw_user_meta_data
--   3. Add first_name/last_name columns to tenant_invitations
--   4. Update provision_tenant_with_package to store owner names in invitation
-- Note: create_institution was already fixed in the live DB (assigns institute_owner,
--       has rate limiting, has package parameters). No changes needed for it.
-- Bugs fixed:
--   - handle_new_user_tenant_membership inserted into non-existent 'role' column
--     (table has 'tenant_role'), silently failing for every new user
--   - ensure_profile_for_new_user never set profiles.tenant_id from metadata
--   - provision_tenant_with_package didn't store owner first_name/last_name
-- ============================================================================

-- ============================================================================
-- 1. Fix ensure_profile_for_new_user — set tenant_id from user metadata
-- ============================================================================
-- The original function creates a profiles row but never sets tenant_id.
-- When a user is invited via inviteUserByEmail with tenant_id in metadata,
-- the profile should be anchored to that tenant.

CREATE OR REPLACE FUNCTION public.ensure_profile_for_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_meta jsonb := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
  v_first_name text;
  v_last_name text;
  v_role text;
  v_tenant_id text;
BEGIN
  v_first_name := v_meta->>'first_name';
  v_last_name := v_meta->>'last_name';

  IF v_first_name IS NULL OR v_first_name = '' THEN
    v_first_name := split_part(
      COALESCE(
        v_meta->>'full_name',
        v_meta->>'display_name',
        NEW.email
      ),
      ' ',
      1
    );
  END IF;

  v_role := v_meta->>'role';
  v_tenant_id := v_meta->>'tenant_id';

  INSERT INTO public.profiles (
    id, email, first_name, last_name, phone, role,
    tenant_id, default_tenant_id,
    graduation_year, expected_graduation_year, degree_code, department_id,
    company_name, current_job_title, location, student_id,
    industry, company_size, company_website,
    about, linkedin_url, facebook_id, website
  )
  VALUES (
    NEW.id, NEW.email, v_first_name, v_last_name, v_meta->>'phone', v_role::app_role_enum,
    NULLIF(v_tenant_id, '')::uuid,
    NULLIF(v_tenant_id, '')::uuid,
    NULLIF(v_meta->>'graduation_year', '')::integer,
    NULLIF(v_meta->>'expected_graduation_year', '')::integer,
    v_meta->>'degree_code',
    NULLIF(v_meta->>'department_id', '')::uuid,
    v_meta->>'company_name', v_meta->>'current_job_title', v_meta->>'location',
    v_meta->>'student_id', v_meta->>'industry', v_meta->>'company_size',
    v_meta->>'company_website', v_meta->>'about', v_meta->>'linkedin_url',
    v_meta->>'facebook_id', v_meta->>'website'
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.ensure_profile_for_new_user() IS
  'Creates a profiles row for a new auth.users record. Reads first_name, last_name, role, and tenant_id from raw_user_meta_data. Sets tenant_id and default_tenant_id when provided in metadata (e.g., from inviteUserByEmail).';


-- ============================================================================
-- 2. Fix handle_new_user_tenant_membership — use tenant_role, read from metadata
-- ============================================================================
-- CRITICAL BUG: The original function inserted into tenant_memberships(role, ...)
-- but the table column is tenant_role (tenant_role_enum). The INSERT silently
-- failed for every new user because the EXCEPTION handler swallowed the error.
--
-- Fix: Read the intended tenant_role from auth.users.raw_user_meta_data.
-- If tenant_role is present in metadata (e.g., 'institute_owner'), use it.
-- Otherwise, map profiles.role (app_role_enum) to a valid tenant_role_enum.

CREATE OR REPLACE FUNCTION public.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_tenant_id uuid;
  v_tenant_role text;
  v_meta_tenant_role text;
  v_profile_role text;
  v_existing_count integer;
BEGIN
  -- Prefer tenant_id from the profile (set by ensure_profile_for_new_user)
  v_tenant_id := COALESCE(NEW.tenant_id, v_default_tenant);

  -- Read the intended tenant_role from auth.users metadata
  SELECT raw_app_meta_data->>'tenant_role'
    INTO v_meta_tenant_role
    FROM auth.users
    WHERE id = NEW.id;

  -- Also read raw_user_meta_data as fallback (inviteUserByEmail stores in user_meta)
  IF v_meta_tenant_role IS NULL THEN
    SELECT raw_user_meta_data->>'tenant_role'
      INTO v_meta_tenant_role
      FROM auth.users
      WHERE id = NEW.id;
  END IF;

  v_profile_role := COALESCE(NEW.role::text, 'student');

  -- Determine the final tenant role
  IF v_meta_tenant_role IS NOT NULL AND length(trim(v_meta_tenant_role)) > 0 THEN
    -- Use the role specified in auth metadata (e.g., 'institute_owner')
    v_tenant_role := trim(v_meta_tenant_role);
  ELSE
    -- Map profiles.role (app_role_enum) to tenant_role_enum
    v_tenant_role := CASE v_profile_role
      WHEN 'admin' THEN 'admin'
      WHEN 'super_admin' THEN 'tenant_admin'
      WHEN 'placement_officer' THEN 'placement_officer'
      WHEN 'student' THEN 'student'
      WHEN 'alumni' THEN 'alumni'
      WHEN 'employer' THEN 'employer'
      ELSE 'student'
    END;
  END IF;

  -- Only create a membership if one does not already exist for this tenant/user.
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.tenant_id = v_tenant_id
    AND tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_active, is_default)
      VALUES (v_tenant_id, NEW.id, v_tenant_role::public.tenant_role_enum, true, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.handle_new_user_tenant_membership() IS
  'Creates a tenant_memberships row for a new profile. Reads the intended tenant_role from auth.users metadata (tenant_role field) when available, otherwise maps profiles.role to tenant_role_enum. Uses tenant_role column (NOT role — the table has tenant_role).';


-- ============================================================================
-- 3. Add first_name/last_name columns to tenant_invitations
-- ============================================================================
-- The TenantSetupWizard collects owner first/last name but tenant_invitations
-- has no columns to store them. Add them so invitation records are complete.

ALTER TABLE public.tenant_invitations
  ADD COLUMN IF NOT EXISTS first_name text,
  ADD COLUMN IF NOT EXISTS last_name text;

COMMENT ON COLUMN public.tenant_invitations.first_name IS 'First name of the invited user (optional, used for personalized emails).';
COMMENT ON COLUMN public.tenant_invitations.last_name IS 'Last name of the invited user (optional, used for personalized emails).';


-- ============================================================================
-- 5. Update provision_tenant_with_package to store owner names in invitation
-- ============================================================================
-- The RPC accepts p_owner_first_name and p_owner_last_name but doesn't store
-- them in the tenant_invitations row. Fix the INSERT to include them.

CREATE OR REPLACE FUNCTION public.provision_tenant_with_package(
  p_slug text,
  p_name text,
  p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_owner_email text DEFAULT NULL,
  p_owner_first_name text DEFAULT NULL,
  p_owner_last_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic',
  p_settings jsonb DEFAULT '{}'::jsonb
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_can_manage boolean;
  v_invitation_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                  OR public.is_super_admin();

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform admins can provision tenants' USING ERRCODE = '42501';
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

  INSERT INTO public.tenants (
    slug, name, plan, domain, status, primary_color, logo_url, settings
  ) VALUES (
    v_slug, p_name, p_package_key, p_domain, 'active', p_primary_color, p_logo_url,
    p_settings || jsonb_build_object('discipline', p_discipline)
  )
  RETURNING id INTO v_tenant_id;

  PERFORM public.assign_tenant_package(v_tenant_id, p_package_key, p_addon_keys, p_billing_cycle, v_user_id);
  PERFORM public.apply_template_pack(v_tenant_id, p_discipline);

  IF p_owner_email IS NOT NULL AND length(trim(p_owner_email)) > 0 THEN
    INSERT INTO public.tenant_invitations (
      tenant_id, email, role, invited_by, status, first_name, last_name
    ) VALUES (
      v_tenant_id,
      lower(trim(p_owner_email)),
      'institute_owner',
      v_user_id,
      'pending',
      NULLIF(trim(p_owner_first_name), ''),
      NULLIF(trim(p_owner_last_name), '')
    )
    RETURNING id INTO v_invitation_id;
  END IF;

  RETURN v_tenant_id;
END;
$$;

COMMENT ON FUNCTION public.provision_tenant_with_package(text, text, text, text[], text, text, text, text, text, text, text, jsonb) IS
  'Provisions a new tenant with a base package and optional add-ons. Creates a tenant_invitations row for the owner with first_name/last_name. The frontend must call the provision-tenant-owner edge function after this RPC to send the invitation email via Supabase Auth.';
