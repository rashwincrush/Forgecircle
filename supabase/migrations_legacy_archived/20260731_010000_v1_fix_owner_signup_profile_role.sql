-- ============================================================================
-- Fix owner sign-up profile creation
-- Date: 2026-07-31
-- Purpose:
--   The profiles table dropped the legacy `role` column in favor of
--   `primary_role`. The auth user creation triggers still referenced `role`,
--   so every new sign-up/invite (including provision-tenant-owner invitations)
--   failed with "column profiles.role does not exist".
--
--   1. Update ensure_profile_for_new_user to write to `primary_role`.
--   2. Update handle_new_user_tenant_membership to read `primary_role`.
-- ============================================================================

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
    id, email, first_name, last_name, phone, primary_role,
    tenant_id,
    graduation_year, expected_graduation_year, degree_code, department_id,
    company_name, current_job_title, location, student_id,
    industry, company_size, company_website,
    about, linkedin_url, facebook_id, website
  )
  VALUES (
    NEW.id, NEW.email, v_first_name, v_last_name, v_meta->>'phone', v_role,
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
  'Creates a profiles row for a new auth.users record. Writes the app role to primary_role (canonical column). Sets tenant_id/default_tenant_id when provided in metadata.';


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

  IF v_meta_tenant_role IS NULL THEN
    SELECT raw_user_meta_data->>'tenant_role'
      INTO v_meta_tenant_role
      FROM auth.users
      WHERE id = NEW.id;
  END IF;

  v_profile_role := COALESCE(NEW.primary_role, NEW.account_type, 'student');

  -- Determine the final tenant role
  IF v_meta_tenant_role IS NOT NULL AND length(trim(v_meta_tenant_role)) > 0 THEN
    -- Use the role specified in auth metadata (e.g., 'institute_owner')
    v_tenant_role := trim(v_meta_tenant_role);
  ELSE
    -- Map profile primary_role/account_type to tenant_role_enum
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
  'Creates a tenant_memberships row for a new profile. Reads tenant_role from auth metadata first, then falls back to profiles.primary_role/account_type. Uses canonical tenant_role column.';


-- ============================================================================
-- 3. Fix get_admin_recipient_ids — stop using dropped profiles.role column
-- ============================================================================
-- notify_admins_new_user_pending fires on every new profiles row and calls
-- get_admin_recipient_ids(). The legacy implementation read profiles.role,
-- which no longer exists, so the trigger raised an error and the transaction
-- aborted. Use canonical platform_memberships instead.

CREATE OR REPLACE FUNCTION public.get_admin_recipient_ids()
RETURNS SETOF uuid
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT DISTINCT pm.user_id
  FROM public.platform_memberships pm
  WHERE pm.is_active = true
    AND pm.platform_role::text IN ('platform_owner', 'platform_admin');
$$;

COMMENT ON FUNCTION public.get_admin_recipient_ids() IS
  'Returns user_ids of active platform owners/admins using canonical platform_memberships. Replaces legacy profiles.role read.';


-- ============================================================================
-- 4. Fix notification digest for tenant-less contexts
-- ============================================================================
-- notify_admins_new_user_pending fires on new profiles inserts (including the
-- auth trigger path used by provision-tenant-owner). It calls
-- accumulate_notification_digest, which used current_tenant_id(). In the auth
-- trigger context there is no tenant header, so current_tenant_id() returns
-- NULL and the insert into notification_digest_queue fails its NOT NULL
-- tenant_id constraint, aborting the entire owner sign-up transaction.

CREATE OR REPLACE FUNCTION public.accumulate_notification_digest(
  p_recipient_id uuid,
  p_category text,
  p_severity notification_severity DEFAULT 'P4_bulk'::notification_severity,
  p_metadata jsonb DEFAULT '{}'::jsonb,
  p_tenant_id uuid DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_existing_id uuid;
  v_tenant_id uuid := COALESCE(p_tenant_id, current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
BEGIN
  SELECT id INTO v_existing_id
  FROM notification_digest_queue
  WHERE recipient_id = p_recipient_id
    AND category = p_category
    AND digest_sent = false
    AND window_expires_at > now()
    AND tenant_id = v_tenant_id
  LIMIT 1;

  IF v_existing_id IS NOT NULL THEN
    UPDATE notification_digest_queue
    SET item_count = item_count + 1,
        metadata = metadata || p_metadata
    WHERE id = v_existing_id;
    RETURN v_existing_id;
  ELSE
    INSERT INTO notification_digest_queue (
      recipient_id, category, severity, item_count,
      first_item_at, window_expires_at, digest_sent, metadata, tenant_id
    ) VALUES (
      p_recipient_id, p_category, p_severity, 1,
      now(), now() + interval '30 minutes', false, p_metadata, v_tenant_id
    )
    RETURNING id INTO v_existing_id;
    RETURN v_existing_id;
  END IF;
END;
$$;

COMMENT ON FUNCTION public.accumulate_notification_digest(uuid,text,notification_severity,jsonb,uuid) IS
  'Accumulates a notification digest for a recipient. If p_tenant_id is omitted, falls back to current_tenant_id(), then the default system tenant. Prevents NULL tenant_id errors during auth-trigger profile creation.';


CREATE OR REPLACE FUNCTION public.notify_admins_new_user_pending()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  admin_id uuid;
BEGIN
  FOR admin_id IN SELECT public.get_admin_recipient_ids()
  LOOP
    PERFORM public.accumulate_notification_digest(
      admin_id,
      'profile_approval',
      'P4_bulk',
      jsonb_build_object(
        'user_id', NEW.id,
        'first_name', COALESCE(NEW.first_name, 'Someone'),
        'last_name', COALESCE(NEW.last_name, ''),
        'email', NEW.email,
        'created_at', to_char(NEW.created_at, 'Mon DD, YYYY HH12:MI AM')
      ),
      NEW.tenant_id
    );
  END LOOP;
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.notify_admins_new_user_pending() IS
  'Notifies platform admins that a new user is pending approval. Passes the new profile tenant_id to the digest accumulator so the NOT NULL constraint is satisfied even outside a tenant context.';
