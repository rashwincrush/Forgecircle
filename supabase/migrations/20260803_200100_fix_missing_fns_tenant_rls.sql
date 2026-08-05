-- ============================================================
-- Migration: Fix Missing Functions + tenant_id Null Violations + Storage RLS
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3)
-- Bugs fixed: 2 missing functions, 2 tenant_id null violations, 1 storage RLS
-- ============================================================

-- ── Fix 6: Create missing is_mentee_below_program_limit function ──
-- Bug: mentorship_request_create calls is_mentee_below_program_limit which doesn't exist
CREATE OR REPLACE FUNCTION public.is_mentee_below_program_limit(p_mentee_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.mentorship_requests mr
  WHERE mr.mentee_id = p_mentee_id
    AND mr.status IN ('pending', 'approved', 'active')
    AND mr.created_at >= now() - interval '90 days';
  RETURN v_count < 5;
END;
$function$;

-- ── Fix 7: Create missing is_mentor_selectable function ──
-- Bug: mentorship_request_create calls is_mentor_selectable which doesn't exist
CREATE OR REPLACE FUNCTION public.is_mentor_selectable(p_mentor_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_ok boolean;
BEGIN
  SELECT (
    p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false
    AND COALESCE(p.is_active, true) = true
    AND p.is_available_for_mentorship = true
  ) INTO v_ok
  FROM public.profiles p
  WHERE p.id = p_mentor_id;

  RETURN COALESCE(v_ok, false);
END;
$function$;

-- ── Fix 8: toggle_job_bookmark — add tenant_id to INSERT ──
-- Bug: tenant_id is NOT NULL but INSERT doesn't set it
CREATE OR REPLACE FUNCTION public.toggle_job_bookmark(p_job_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_exists boolean;
  v_tenant_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT tenant_id INTO v_tenant_id
  FROM public.profiles
  WHERE id = auth.uid()
  LIMIT 1;

  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT EXISTS (
    SELECT 1
    FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id
  )
  INTO v_exists;

  IF v_exists THEN
    DELETE FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id;
    RETURN FALSE;
  ELSE
    INSERT INTO public.job_bookmarks(user_id, job_id, tenant_id)
    VALUES (auth.uid(), p_job_id, v_tenant_id)
    ON CONFLICT (job_id, user_id) DO NOTHING;
    RETURN TRUE;
  END IF;
END;
$function$;

-- ── Fix 9: increment_group_rate_limit — add tenant_id to INSERT ──
-- Bug: tenant_id is NOT NULL in group_rate_limits but INSERT doesn't set it
CREATE OR REPLACE FUNCTION public.increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval DEFAULT '1 day'::interval)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_now timestamptz := now();
  v_row public.group_rate_limits;
  v_tenant_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id
  FROM public.profiles
  WHERE id = auth.uid()
  LIMIT 1;

  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT * INTO v_row
  FROM public.group_rate_limits
  WHERE user_id = auth.uid()
    AND action_type = p_action_type
    AND window_start >= v_now - p_window_interval
  ORDER BY window_start DESC
  LIMIT 1;

  IF v_row.id IS NULL THEN
    INSERT INTO public.group_rate_limits (user_id, action_type, window_start, count, tenant_id)
    VALUES (auth.uid(), p_action_type, date_trunc('day', v_now), 1, v_tenant_id);
    RETURN;
  END IF;

  IF v_row.count >= p_max_per_window THEN
    RAISE EXCEPTION 'RATE_LIMIT: Too many % actions in this window', p_action_type
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.group_rate_limits
  SET count = count + 1
  WHERE id = v_row.id;
END;
$function$;

-- ── Fix 10: Storage RLS policies for resumes bucket ──
-- Bug: resumes bucket has no RLS policies, so uploads fail with 403
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('resumes', 'resumes', false, 10485760, ARRAY['application/pdf'])
ON CONFLICT (id) DO UPDATE SET public = false, file_size_limit = 10485760;

-- Allow authenticated users to upload to their own tenant-scoped path
CREATE POLICY "resumes_upload_own"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (
      SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid()
    )
  );

-- Allow users to read their own resumes
CREATE POLICY "resumes_read_own"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (
      SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid()
    )
  );

-- Allow users to delete their own resumes
CREATE POLICY "resumes_delete_own"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (
      SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid()
    )
  );

-- Allow users to update their own resumes
CREATE POLICY "resumes_update_own"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (
      SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid()
    )
  );
