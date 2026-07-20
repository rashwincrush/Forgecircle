-- ============================================================================
-- CIRCLE-230: LF-2 Approval gate
-- Date: 2026-07-21
-- Project: ForgeCircle (sjksibkuxvduuuvakwqx)
-- Source: supabase/main_schema.sql (canonical)
--
-- Adds the missing jobs approval columns, approval_status enum,
-- admin_set_job_approval RPC overloads, and trg_guard_job_approval_fields
-- trigger to any ForgeCircle database that does not yet have them.
--
-- Safety: idempotent (IF NOT EXISTS / CREATE OR REPLACE / DROP IF EXISTS).
-- No data is modified or deleted.
-- ============================================================================

-- 1. approval_status enum (used by jobs.approval_status)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public'
      AND t.typname = 'approval_status'
  ) THEN
    CREATE TYPE public.approval_status AS ENUM (
      'pending',
      'approved',
      'rejected'
    );
  END IF;
END $$;

ALTER TYPE public.approval_status OWNER TO postgres;

-- 2. Jobs approval columns
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS is_approved boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS approval_status public.approval_status DEFAULT 'pending'::public.approval_status NOT NULL,
  ADD COLUMN IF NOT EXISTS reviewed_by uuid,
  ADD COLUMN IF NOT EXISTS reviewed_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS is_rejected boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS rejection_reason text;

-- 3. admin_set_job_approval 3-argument wrapper (calls 4-arg overload)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM public.require_feature_flag('jobs_enabled');
  PERFORM public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
END;
$$;

ALTER FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) TO authenticated, service_role;

-- 4. admin_set_job_approval 4-argument implementation (canonical from main_schema.sql)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status public.approval_status;
  v_new_status public.approval_status;
BEGIN
  PERFORM public.require_feature_flag('jobs_enabled');

  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not allowed' USING errcode = '42501';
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
    RAISE EXCEPTION 'Job not found' USING errcode = 'P0001';
  END IF;

  IF p_approved AND NOT p_rejected THEN
    v_new_status := 'approved';
  ELSIF p_rejected AND NOT p_approved THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := v_old_status;
  END IF;

  UPDATE public.jobs
  SET approval_status = v_new_status,
      is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_uid,
    CASE WHEN p_approved THEN 'approve_job' WHEN p_rejected THEN 'reject_job' ELSE 'review_job' END,
    'job',
    p_job_id,
    CASE WHEN p_approved THEN 'Admin approved job' WHEN p_rejected THEN 'Admin rejected job' ELSE 'Admin reviewed job' END,
    jsonb_build_object(
      'previous_status', v_old_status::text,
      'new_status', v_new_status::text,
      'reason', p_reason
    )
  );
END;
$$;

ALTER FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) TO authenticated, service_role;

-- 5. Trigger function that guards invalid approval_status + is_approved combinations
CREATE OR REPLACE FUNCTION public.guard_job_approval_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid  uuid := auth.uid();
  v_role text := public.get_user_role(v_uid);
BEGIN
  -- Admins, super_admins, and placement officers may set any approval field
  IF v_role IN ('admin', 'super_admin', 'placement_officer') THEN
    RETURN NEW;
  END IF;

  -- Non-admins must not set is_approved = true
  IF NEW.is_approved IS TRUE THEN
    RAISE EXCEPTION 'Only admins may approve jobs' USING ERRCODE = '42501';
  END IF;

  -- Non-admins must not set approval_status = 'approved'
  IF NEW.approval_status = 'approved' THEN
    RAISE EXCEPTION 'Only admins may approve jobs' USING ERRCODE = '42501';
  END IF;

  -- Non-admins must not clear is_rejected once it has been set
  IF TG_OP = 'UPDATE' AND OLD.is_rejected IS TRUE AND NEW.is_rejected IS FALSE THEN
    RAISE EXCEPTION 'Only admins may un-reject jobs' USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

ALTER FUNCTION public.guard_job_approval_fields() OWNER TO postgres;

-- 6. Trigger on public.jobs
DROP TRIGGER IF EXISTS trg_guard_job_approval_fields ON public.jobs;
CREATE TRIGGER trg_guard_job_approval_fields
  BEFORE INSERT OR UPDATE ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_job_approval_fields();
