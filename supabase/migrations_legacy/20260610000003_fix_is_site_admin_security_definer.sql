-- FIX: is_site_admin() and is_super_admin() lack SECURITY DEFINER
--
-- Root Cause:
--   set_application_status() and other SECURITY DEFINER RPC functions call
--   is_site_admin() to check if the caller is an admin for authorization bypass.
--
--   is_site_admin() is NOT SECURITY DEFINER, so when called from within a
--   SECURITY DEFINER context, it runs as the function owner (postgres/supabase_admin).
--
--   The profiles table has FORCE ROW SECURITY = TRUE, meaning RLS is enforced
--   even for superusers. All profiles SELECT policies are scoped to 'authenticated' role.
--
--   When current_user = postgres (not 'authenticated'), no policies match,
--   so SELECT FROM profiles WHERE id = auth.uid() returns ZERO ROWS.
--
--   is_site_admin() then returns COALESCE(NULL, FALSE) = FALSE.
--
--   This causes the authorization check in set_application_status() to fail with
--   'Not authorized' even for legitimate admin users.
--
-- Additional Fix:
--   bulk_set_application_status() was calling is_platform_super_admin() which
--   does not exist. Changed to use is_site_admin() for consistency.
--
-- Functions fixed:
--   1. is_site_admin()                 — add SECURITY DEFINER
--   2. is_super_admin()                — add SECURITY DEFINER (both overloads)
--   3. bulk_set_application_status()   — fix admin check to use is_site_admin()

begin;

-- 1. Fix is_site_admin()
CREATE OR REPLACE FUNCTION public.is_site_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
  SELECT COALESCE(
    (SELECT
      (is_admin = true OR role IN ('admin'::app_role_enum, 'super_admin'::app_role_enum))
     FROM public.profiles
     WHERE id = auth.uid()),
    FALSE
  );
$function$;

-- 2. Fix is_super_admin() — overload 1 (no params, uses auth.uid())
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = 'super_admin'
  );
$function$;

-- 3. Fix is_super_admin(uid) — overload 2 (with explicit user ID param)
CREATE OR REPLACE FUNCTION public.is_super_admin(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = uid
      AND p.role = 'super_admin'
  );
$function$;

-- 4. Fix bulk_set_application_status() — change is_platform_super_admin() to is_site_admin()
CREATE OR REPLACE FUNCTION public.bulk_set_application_status(p_application_ids uuid[], p_status text, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID;
    v_app_id UUID;
    v_succeeded_ids UUID[] := '{}';
    v_failed_ids UUID[] := '{}';
    v_failed_errors TEXT[] := '{}';
    v_total_count INT;
    v_success_count INT := 0;
    v_fail_count INT := 0;
    v_job_owner_id UUID;
    v_application_rec RECORD;
BEGIN
    v_user_id := auth.uid();

    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'Not authenticated',
            'succeeded_count', 0,
            'failed_count', 0
        );
    END IF;

    -- Validate status
    IF p_status NOT IN ('submitted', 'under_review', 'shortlisted', 'interviewing', 'offered', 'hired', 'rejected', 'withdrawn', 'reviewed') THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', 'Invalid status value',
            'succeeded_count', 0,
            'failed_count', array_length(p_application_ids, 1)
        );
    END IF;

    v_total_count := array_length(p_application_ids, 1);

    IF v_total_count IS NULL OR v_total_count = 0 THEN
        RETURN jsonb_build_object(
            'success', true,
            'message', 'No applications to update',
            'succeeded_count', 0,
            'failed_count', 0,
            'succeeded_ids', v_succeeded_ids,
            'failed_ids', v_failed_ids
        );
    END IF;

    -- Loop through each application ID
    FOREACH v_app_id IN ARRAY p_application_ids
    LOOP
        BEGIN
            -- Check if application exists and user is the job owner
            SELECT j.posted_by, ja.id INTO v_job_owner_id, v_application_rec.id
            FROM public.job_applications ja
            JOIN public.jobs j ON ja.job_id = j.id
            WHERE ja.id = v_app_id;

            IF v_application_rec.id IS NULL THEN
                v_failed_ids := array_append(v_failed_ids, v_app_id);
                v_failed_errors := array_append(v_failed_errors, 'Application not found');
                v_fail_count := v_fail_count + 1;
                CONTINUE;
            END IF;

            -- Check ownership (job owner or admin) — FIXED: use is_site_admin()
            IF v_job_owner_id != v_user_id AND NOT public.is_site_admin() THEN
                v_failed_ids := array_append(v_failed_ids, v_app_id);
                v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application');
                v_fail_count := v_fail_count + 1;
                CONTINUE;
            END IF;

            -- Update the application status
            UPDATE public.job_applications
            SET status = p_status,
                updated_at = now()
            WHERE id = v_app_id;

            v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
            v_success_count := v_success_count + 1;

        EXCEPTION WHEN OTHERS THEN
            v_failed_ids := array_append(v_failed_ids, v_app_id);
            v_failed_errors := array_append(v_failed_errors, SQLERRM);
            v_fail_count := v_fail_count + 1;
        END;
    END LOOP;

    -- Build result
    RETURN jsonb_build_object(
        'success', v_fail_count = 0,
        'message', CASE
            WHEN v_fail_count = 0 THEN format('Updated %s applications to %s', v_success_count, p_status)
            WHEN v_success_count = 0 THEN format('Failed to update all %s applications', v_fail_count)
            ELSE format('%s updated, %s failed', v_success_count, v_fail_count)
        END,
        'succeeded_count', v_success_count,
        'failed_count', v_fail_count,
        'succeeded_ids', v_succeeded_ids,
        'failed_ids', v_failed_ids,
        'failed_errors', v_failed_errors,
        'status', p_status
    );
END;
$function$;

commit;
