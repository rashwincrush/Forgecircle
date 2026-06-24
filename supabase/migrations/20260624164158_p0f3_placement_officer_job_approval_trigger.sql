-- ============================================================================
-- P0-F3: Allow placement_officer to create pre-approved jobs for placement drives
-- ============================================================================
-- The baseline guard_job_approval_fields and protect_jobs_admin_columns triggers
-- only permit admin/super_admin to set approval/admin fields. Placement officers
-- need to create approved jobs as part of the drive lifecycle, so this migration
-- extends both triggers to treat placement_officer the same as admin.

CREATE OR REPLACE FUNCTION public.guard_job_approval_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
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

CREATE OR REPLACE FUNCTION public.protect_jobs_admin_columns()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = 'public', 'auth', 'extensions'
AS $$
DECLARE
  v_role text;
BEGIN
  v_role := public.current_role_text();

  IF coalesce(v_role, '') NOT IN ('admin','super_admin','placement_officer') THEN
    IF TG_OP = 'INSERT' THEN
      IF coalesce(NEW.is_approved, false)
         OR coalesce(NEW.is_rejected, false)
         OR NEW.approval_status IS DISTINCT FROM 'pending'::public.approval_status
         OR NEW.reviewed_by IS NOT NULL
         OR NEW.reviewed_at IS NOT NULL
      THEN
        RAISE EXCEPTION 'Admin fields on jobs are read-only for non-admins';
      END IF;
    ELSE
      -- UPDATE
      IF (NEW.is_approved IS DISTINCT FROM OLD.is_approved)
         OR (coalesce(NEW.is_rejected,false) IS DISTINCT FROM coalesce(OLD.is_rejected,false))
         OR (NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by)
         OR (NEW.reviewed_at IS DISTINCT FROM OLD.reviewed_at)
         OR (NEW.approval_status IS DISTINCT FROM OLD.approval_status)
      THEN
        RAISE EXCEPTION 'Admin fields on jobs are read-only for non-admins';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
