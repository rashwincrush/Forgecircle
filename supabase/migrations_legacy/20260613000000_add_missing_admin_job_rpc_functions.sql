-- Batch: Add missing admin job moderation RPC functions
--
-- Context: admin_set_job_approval, admin_delete_job, and admin_toggle_job_verification
-- exist in schema.sql but were never captured as migrations. The remote Supabase project
-- returns 404 for these RPCs, causing the admin moderation UI to fail.
--
-- Source: extracted from schema.sql (canonical database dump)

-- ============================================================================
-- 1. admin_delete_job
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
declare
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_job record;
begin
  if v_caller_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  select role into v_caller_role from public.profiles where id = v_caller_id;
  if v_caller_role is distinct from 'super_admin' and v_caller_role is distinct from 'admin' then
    raise exception 'Only admins can delete jobs' using errcode = '42501';
  end if;

  select id, title, created_by into v_job from public.jobs where id = p_job_id;
  if v_job.id is null then
    raise exception 'Job not found' using errcode = 'P0002';
  end if;

  insert into public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) values (
    v_caller_id, 'delete_job', 'job', p_job_id,
    'Admin permanently deleted job',
    jsonb_build_object('job_title', v_job.title, 'created_by', v_job.created_by)
  );

  -- Best-effort cleanup of dependent tables (tolerate missing tables)
  begin delete from public.job_applications where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_bookmarks where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_views where job_id = p_job_id; exception when undefined_table then null; end;
  begin delete from public.job_skills where job_id = p_job_id; exception when undefined_table then null; end;

  delete from public.jobs where id = p_job_id;
end;
$$;

COMMENT ON FUNCTION public.admin_delete_job(uuid) IS 'Hard-delete a job and related data. Admin/super_admin only.';

GRANT EXECUTE ON FUNCTION public.admin_delete_job(uuid) TO authenticated;

-- ============================================================================
-- 2. admin_toggle_job_verification
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_toggle_job_verification(p_job_id uuid, p_verified boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid          uuid := auth.uid();
  v_role         text := public.get_user_role(v_uid);
  v_old_verified boolean;
BEGIN
  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Insufficient role for job verification'
      USING ERRCODE = '42501';
  END IF;

  SELECT is_verified
  INTO v_old_verified
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.jobs
  SET
    is_verified = p_verified,
    updated_at  = now()
  WHERE id = p_job_id;

  INSERT INTO public.activity_logs (
    entity_type,
    entity_id,
    action,
    profile_id,
    metadata,
    created_at
  ) VALUES (
    'job',
    p_job_id,
    'job_verification_toggle',
    v_uid,
    jsonb_build_object(
      'old_verified', v_old_verified,
      'new_verified', p_verified
    ),
    now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_toggle_job_verification(uuid, boolean) TO authenticated;

-- ============================================================================
-- 3. admin_set_job_approval (wrapper overload)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
$$;

GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) TO authenticated;

-- ============================================================================
-- 4. admin_set_job_approval (main implementation)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status public.approval_status;
  v_new_status public.approval_status;
BEGIN
  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not allowed'
      USING errcode = '42501';
  END IF;

  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;

  SELECT approval_status
  INTO v_old_status
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING errcode = 'P0001';
  END IF;

  IF p_approved AND NOT p_rejected THEN
    v_new_status := 'approved';
  ELSIF p_rejected THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := 'pending';
  END IF;

  UPDATE public.jobs
  SET
    approval_status = v_new_status,
    is_active = CASE
                  WHEN v_new_status = 'approved'
                    THEN coalesce(is_active, TRUE)
                  ELSE FALSE
                END,
    reviewed_by = v_uid,
    reviewed_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.activity_logs (id, profile_id, action, entity_type, entity_id, details)
  VALUES (
    uuid_generate_v4(),
    v_uid,
    'job_approval',
    'job',
    p_job_id::text,
    jsonb_build_object(
      'approved',            p_approved,
      'rejected',            p_rejected,
      'old_approval_status', v_old_status,
      'new_approval_status', v_new_status,
      'reason',              p_reason
    )
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) TO authenticated;
