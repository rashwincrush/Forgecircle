-- ============================================================================
-- Migration: H05 strengthen last-super-admin guards + H02/H06 frontend fixes
-- ============================================================================
-- Created: 2026-06-09
-- Gate: FOUNDER_MANUAL_TESTING_P0_P1_BLOCKER_CLOSURE_GATE
-- Mode: Feature Freeze
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) admin_update_user_role — strengthen guard to active + approved
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_update_user_role(
  p_user_id uuid,
  p_role public.app_role_enum,
  p_reason text DEFAULT NULL
) RETURNS public.profiles
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id          uuid := auth.uid();
  v_old               public.profiles;
  v_new               public.profiles;
  v_super_admin_count integer;
  v_has_activity      boolean;
  v_caller_role       app_role_enum;
BEGIN
  -- 1) Ensure caller is admin / super_admin (coarse check)
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can update user roles'
      USING ERRCODE = '42501';
  END IF;

  -- 2) Load current profile
  SELECT * INTO v_old
  FROM public.profiles
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_user_id
      USING ERRCODE = 'P0002';
  END IF;

  -- 3) Get caller's current app role from profiles (authoritative)
  SELECT p.role
  INTO v_caller_role
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  -- 4) Only super_admin can assign OR revoke super_admin
  IF (p_role = 'super_admin' OR v_old.role = 'super_admin')
     AND v_caller_role IS DISTINCT FROM 'super_admin' THEN
    RAISE EXCEPTION 'Only super_admin can assign or revoke super_admin'
      USING ERRCODE = '42501';
  END IF;

  -- 5) Enforce "no role change after activity" business rule
  SELECT
    (
      EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.applicant_id = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.jobs j
        WHERE j.user_id    = p_user_id
           OR j.created_by = p_user_id
           OR j.posted_by  = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.event_rsvps er
        WHERE er.user_id = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.events e
        WHERE e.created_by = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.group_members gm
        WHERE gm.user_id = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.mentorship_requests mr
        WHERE mr.mentee_id = p_user_id
           OR mr.mentor_id = p_user_id
      )
      OR EXISTS (
        SELECT 1 FROM public.mentorship_relationships mrel
        WHERE mrel.mentee_id = p_user_id
           OR mrel.mentor_id = p_user_id
      )
    )
  INTO v_has_activity;

  IF v_has_activity AND p_role IS DISTINCT FROM v_old.role THEN
    RAISE EXCEPTION
      'Cannot change role: user has existing activity (jobs, events, groups, or mentorship). Role changes are only allowed before any activity.'
      USING ERRCODE = 'P0001';
  END IF;

  -- 6) Last-super-admin safety: cannot demote the last active approved super_admin
  IF v_old.role = 'super_admin'
     AND p_role IS DISTINCT FROM 'super_admin' THEN
    SELECT COUNT(*) INTO v_super_admin_count
    FROM public.profiles
    WHERE role = 'super_admin'
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND approval_status = 'approved'::public.profile_approval_status;

    IF v_super_admin_count = 1 THEN
      RAISE EXCEPTION 'Cannot demote the last active approved super_admin'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;

  -- 7) Self-demotion safety
  IF v_admin_id = p_user_id
     AND v_old.role = 'super_admin'
     AND p_role IS DISTINCT FROM 'super_admin' THEN
    RAISE EXCEPTION 'Super_admins cannot remove their own super_admin role'
      USING ERRCODE = 'P0001';
  END IF;

  -- 8) Perform update (bypass trigger via session flag, local to this xact)
  PERFORM set_config('app.allow_role_update', 'on', true);

  UPDATE public.profiles p
  SET role     = p_role,
      is_admin = (p_role IN ('admin','super_admin'))
  WHERE p.id = p_user_id
  RETURNING * INTO v_new;

  -- 9) Audit
  INSERT INTO public.activity_log(
    description,
    activity_type,
    user_id,
    metadata
  )
  VALUES (
    'Admin updated user role',
    'admin_update_user_role',
    v_admin_id,
    jsonb_build_object(
      'target_user_id', p_user_id,
      'old_role',       v_old.role,
      'new_role',       v_new.role,
      'reason',         p_reason
    )
  );

  RETURN v_new;
END;
$$;

ALTER FUNCTION public.admin_update_user_role(uuid, public.app_role_enum, text) OWNER TO "postgres";

-- ---------------------------------------------------------------------------
-- 2) admin_soft_delete_user — strengthen guard to active + approved
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_soft_delete_user(
  target uuid,
  p_reason text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  caller_id uuid := auth.uid();
  caller_is_admin boolean := public.app_is_admin();
  caller_is_super boolean := public.is_super_admin();
  v_old public.profiles;
  v_super_admin_count integer;
BEGIN
  IF NOT caller_is_admin THEN
    RAISE EXCEPTION 'Only admins can soft-delete users' USING ERRCODE = '42501';
  END IF;

  IF caller_id = target THEN
    RAISE EXCEPTION 'You cannot soft-delete your own account' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_old
  FROM public.profiles
  WHERE id = target;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', target USING ERRCODE = 'P0002';
  END IF;

  IF v_old.role = 'super_admin' THEN
    IF NOT caller_is_super THEN
      RAISE EXCEPTION 'Only super_admin may soft-delete a super_admin' USING ERRCODE = '42501';
    END IF;

    SELECT COUNT(*)
    INTO v_super_admin_count
    FROM public.profiles
    WHERE role = 'super_admin'
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND approval_status = 'approved'::public.profile_approval_status;

    IF v_super_admin_count = 1 THEN
      RAISE EXCEPTION 'Cannot soft-delete the last active approved super_admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE public.profiles
     SET is_deleted = true,
         is_active  = false
   WHERE id = target;

  INSERT INTO public.activity_log(
    description,
    activity_type,
    user_id,
    metadata
  )
  VALUES (
    'Admin soft-deleted user',
    'admin_soft_delete_user',
    caller_id,
    jsonb_build_object(
      'target_user_id', target,
      'old_role', v_old.role,
      'reason', p_reason
    )
  );
END;
$$;

ALTER FUNCTION public.admin_soft_delete_user(uuid, text) OWNER TO "postgres";

-- ---------------------------------------------------------------------------
-- 3) admin_toggle_active — strengthen guard to check approved
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_toggle_active(
  p_user_id uuid,
  p_is_active boolean,
  p_reason text DEFAULT NULL
) RETURNS public.profiles
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id          uuid := auth.uid();
  v_old               public.profiles;
  v_new               public.profiles;
  v_super_admin_count integer;
BEGIN
  -- 1) Caller must be admin/super_admin
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can toggle user activity'
      USING ERRCODE = '42501';
  END IF;

  -- 2) Load current profile
  SELECT * INTO v_old
  FROM public.profiles
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_user_id
      USING ERRCODE = 'P0002';
  END IF;

  -- 3) Last-super-admin safety: cannot deactivate the last active approved super_admin
  IF v_old.role = 'super_admin'
     AND p_is_active = false THEN
    SELECT COUNT(*)
    INTO v_super_admin_count
    FROM public.profiles
    WHERE role = 'super_admin'
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active,  true)  = true
      AND approval_status = 'approved'::public.profile_approval_status;

    IF v_super_admin_count = 1 THEN
      RAISE EXCEPTION 'Cannot deactivate the last active approved super_admin'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;

  -- 4) Self-deactivation safety
  IF v_admin_id = p_user_id AND p_is_active = false THEN
    RAISE EXCEPTION 'You cannot deactivate your own account'
      USING ERRCODE = 'P0001';
  END IF;

  -- 5) Perform update
  UPDATE public.profiles p
  SET is_active = p_is_active
  WHERE p.id = p_user_id
  RETURNING * INTO v_new;

  -- 6) Audit
  INSERT INTO public.activity_log(
    description,
    activity_type,
    user_id,
    metadata
  )
  VALUES (
    'Admin toggled user active status',
    'admin_toggle_active',
    v_admin_id,
    jsonb_build_object(
      'target_user_id', p_user_id,
      'old_is_active',  v_old.is_active,
      'new_is_active',  v_new.is_active,
      'reason',         p_reason
    )
  );

  RETURN v_new;
END;
$$;

ALTER FUNCTION public.admin_toggle_active(uuid, boolean, text) OWNER TO "postgres";

-- ---------------------------------------------------------------------------
-- 4) admin_block_user — add last-super-admin guard
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_block_user(
  target_user_id uuid,
  reason text DEFAULT 'Policy violation'
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  withdrawn_count int := 0;
  cancelled_mentorship_count int := 0;
  removed_organizer_count int := 0;
  cancelled_connections_count int := 0;
  v_super_admin_count integer;
  result jsonb;
BEGIN
  -- Check if caller is admin
  IF NOT EXISTS (
    SELECT 1 FROM profiles
    WHERE id = auth.uid()
    AND is_admin = true
  ) THEN
    RAISE EXCEPTION 'Unauthorized' USING ERRCODE='42501';
  END IF;

  -- Check if user exists
  IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = target_user_id) THEN
    RAISE EXCEPTION 'User not found' USING ERRCODE='P0002';
  END IF;

  -- Check if user is already blocked
  IF EXISTS (
    SELECT 1 FROM profiles
    WHERE id = target_user_id
    AND is_active = false
  ) THEN
    RAISE EXCEPTION 'User is already blocked' USING ERRCODE='23505';
  END IF;

  -- Last-super-admin safety: cannot block the last active approved super_admin
  IF EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = target_user_id AND role = 'super_admin'
  ) THEN
    SELECT COUNT(*) INTO v_super_admin_count
    FROM public.profiles
    WHERE role = 'super_admin'
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND approval_status = 'approved'::public.profile_approval_status;

    IF v_super_admin_count = 1 THEN
      RAISE EXCEPTION 'Cannot block the last active approved super_admin'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;

  -- Block the user
  UPDATE profiles
  SET
    is_active = false,
    blocked_at = now(),
    blocked_reason = reason
  WHERE id = target_user_id;

  -- 1. Withdraw all active job applications
  WITH withdrawn AS (
    UPDATE job_applications
    SET
      status = 'withdrawn',
      updated_at = now()
    WHERE
      applicant_id = target_user_id
      AND status IN ('pending', 'under_review', 'shortlisted', 'interview')
    RETURNING *
  )
  SELECT count(*) INTO withdrawn_count FROM withdrawn;

  -- 2. Cancel all active mentorship relationships
  WITH cancelled AS (
    UPDATE mentorship_relationships
    SET
      status = 'ended',
      ended_at = now()
    WHERE
      (mentor_id = target_user_id OR mentee_id = target_user_id)
      AND status = 'active'
    RETURNING *
  )
  SELECT count(*) INTO cancelled_mentorship_count FROM cancelled;

  -- 3. Remove from event organizer roles (set to NULL)
  WITH removed_organizer AS (
    UPDATE events
    SET
      organizer_id = NULL,
      updated_at = now()
    WHERE organizer_id = target_user_id
    RETURNING *
  )
  SELECT count(*) INTO removed_organizer_count FROM removed_organizer;

  -- 4. Cancel pending connection requests they sent
  WITH cancelled_conn AS (
    UPDATE connections
    SET
      status = 'cancelled',
      updated_at = now()
    WHERE
      requester_id = target_user_id
      AND status = 'pending'
    RETURNING *
  )
  SELECT count(*) INTO cancelled_connections_count FROM cancelled_conn;

  -- Build result summary
  result := jsonb_build_object(
    'user_id', target_user_id,
    'blocked_at', now(),
    'blocked_by', auth.uid(),
    'reason', reason,
    'actions', jsonb_build_object(
      'applications_withdrawn', withdrawn_count,
      'mentorship_relationships_cancelled', cancelled_mentorship_count,
      'removed_as_organizer', removed_organizer_count,
      'connections_cancelled', cancelled_connections_count
    )
  );

  -- Log the action
  INSERT INTO blocked_user_actions_log (user_id, action_type, performed_by, actions_taken)
  VALUES (target_user_id, 'block', auth.uid(), result->'actions');

  -- Log to activity_events
  INSERT INTO activity_events (
    actor_id, category, action_code, action_label,
    entity_type, entity_id, metadata
  ) VALUES (
    auth.uid(), 'admin', 'user_blocked', 'User blocked by admin',
    'profile', target_user_id, result
  );

  RETURN result;
END;
$$;

ALTER FUNCTION public.admin_block_user(uuid, text) OWNER TO "postgres";
