-- Migration: drop_recreate_profiles_returning_functions
-- Date: 2026-07-27
-- Purpose: Drop and recreate forgecircle_ssot functions that return the
--   profiles rowtype and still reference public.profiles. After recreation
--   they return the target forgecircle_ssot.profiles rowtype and reference
--   target tables/functions unqualified.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_restore_user(uuid, text);

CREATE FUNCTION forgecircle_ssot.admin_restore_user(target uuid, p_reason text DEFAULT NULL::text)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
declare
  caller_id uuid := auth.uid();
  caller_is_admin boolean := app_is_admin();
  caller_is_super boolean := is_super_admin();
  v_old profiles;
  v_new profiles;
  v_tenant uuid := current_tenant_id();
begin
  if caller_id is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if not caller_is_admin then
    raise exception 'Only admins can restore users' using errcode = '42501';
  end if;

  perform set_config('row_security', 'off', true);

  select * into v_old
  from profiles
  where id = target
    and (tenant_id = v_tenant or is_platform_admin());

  if not found then
    raise exception 'Profile % not found', target using errcode = 'P0002';
  end if;

  if v_old.role = 'super_admin' and not caller_is_super then
    raise exception 'Only super_admin may restore a super_admin' using errcode = '42501';
  end if;

  if coalesce(v_old.is_deleted, false) = false then
    raise exception 'User is not deleted' using errcode = 'P0001';
  end if;

  update profiles p
  set
    is_deleted = false,
    is_active = true
  where p.id = target
    and (p.tenant_id = v_tenant or is_platform_admin())
  returning * into v_new;

  if v_new.is_active then
    insert into activity_log(
      description, activity_type, user_id, metadata, tenant_id
    ) values (
      'Admin restored user', 'admin_restore_user', caller_id,
      jsonb_build_object('target_user_id', target, 'old_is_deleted', v_old.is_deleted, 'old_is_active', v_old.is_active, 'new_is_deleted', v_new.is_deleted, 'new_is_active', v_new.is_active, 'reason', p_reason),
      v_tenant
    );
  end if;

  insert into admin_actions(
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) values (
    caller_id, 'restore_user', 'profile', target,
    'Admin restored soft-deleted user',
    jsonb_build_object('old', to_jsonb(v_old), 'new', to_jsonb(v_new), 'reason', p_reason),
    v_tenant
  );

  return v_new;
end;
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.admin_restore_user(uuid, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.admin_restore_user(uuid, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_update_profile_approval(uuid, text, text);

CREATE FUNCTION forgecircle_ssot.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old profiles;
  v_new profiles;
  v_new_approval_status profile_approval_status;
  v_new_alumni_status text;
BEGIN
  IF NOT app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can update profile approval status' USING errcode = '42501';
  END IF;

  SELECT * INTO v_old FROM profiles WHERE id = p_profile_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002';
  END IF;

  IF p_decision = 'approve' THEN
    v_new_approval_status := 'approved';
    v_new_alumni_status := 'approved';
  ELSIF p_decision = 'reject' THEN
    v_new_approval_status := 'rejected';
    v_new_alumni_status := 'rejected';
  ELSIF p_decision IN ('block','deactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSIF p_decision IN ('unblock','reactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSE
    RAISE EXCEPTION 'Invalid decision: %, expected approve/reject/block/unblock/reactivate', p_decision USING errcode = '22023';
  END IF;

  UPDATE profiles p SET
    approval_status = v_new_approval_status,
    is_approved = (v_new_approval_status = 'approved'),
    alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
    is_active = CASE
      WHEN p_decision IN ('block','deactivate') THEN false
      WHEN p_decision IN ('unblock','reactivate') THEN true
      ELSE p.is_active
    END,
    approval_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.approval_reason END,
    rejection_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.rejection_reason END,
    rejected_by = CASE WHEN p_decision = 'reject' THEN v_admin_id ELSE p.rejected_by END,
    rejection_date = CASE WHEN p_decision = 'reject' THEN now() ELSE p.rejection_date END,
    verification_notes = COALESCE(p_notes, p.verification_notes),
    verification_reviewed_by = v_admin_id,
    verification_reviewed_at = now()
  WHERE p.id = p_profile_id
  RETURNING * INTO v_new;

  INSERT INTO profile_approval_audit (
    profile_id, admin_id,
    old_approval_status, new_approval_status,
    old_is_approved, new_is_approved,
    old_alumni_verification_status, new_alumni_verification_status,
    decision, notes
  )
  VALUES (
    p_profile_id, v_admin_id,
    v_old.approval_status, v_new.approval_status,
    v_old.is_approved, v_new.is_approved,
    v_old.alumni_verification_status, v_new.alumni_verification_status,
    p_decision, p_notes
  );

  INSERT INTO activity_log (description, activity_type, user_id, metadata)
  VALUES (
    'Admin updated profile approval',
    'admin_update_profile_approval',
    v_admin_id,
    jsonb_build_object(
      'target_user_id', p_profile_id,
      'decision', p_decision,
      'old_approval_status', v_old.approval_status::text,
      'new_approval_status', v_new.approval_status::text,
      'notes', p_notes
    )
  );

  RETURN v_new;
END;
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.admin_update_profile_approval(uuid, text, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.admin_update_profile_approval(uuid, text, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.admin_update_profile_approval_temp(uuid, text, text);

CREATE FUNCTION forgecircle_ssot.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old profiles; v_new profiles;
  v_new_approval_status profile_approval_status;
  v_new_alumni_status text;
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'not_authenticated' USING errcode = '28000'; END IF;
  IF NOT app_is_admin() THEN RAISE EXCEPTION 'admin_access_required' USING errcode = '42501'; END IF;
  SELECT * INTO v_old FROM profiles WHERE id = p_profile_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002'; END IF;
  IF p_decision = 'approve' THEN v_new_approval_status := 'approved'; v_new_alumni_status := 'approved';
  ELSIF p_decision = 'reject' THEN v_new_approval_status := 'rejected'; v_new_alumni_status := 'rejected';
  ELSE RAISE EXCEPTION 'Invalid decision: %', p_decision USING errcode = '22023'; END IF;
  UPDATE profiles p SET
    approval_status = v_new_approval_status,
    is_approved = (v_new_approval_status = 'approved'),
    alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
    verification_notes = COALESCE(p_notes, p.verification_notes),
    verification_reviewed_by = v_admin_id,
    verification_reviewed_at = now()
  WHERE p.id = p_profile_id RETURNING * INTO v_new;
  RETURN v_new;
END;
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.admin_update_profile_approval_temp(uuid, text, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.admin_update_profile_approval_temp(uuid, text, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.get_my_profile_full();

CREATE FUNCTION forgecircle_ssot.get_my_profile_full()
RETURNS SETOF profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
  SELECT * FROM profiles WHERE id = auth.uid();
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.get_my_profile_full() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.get_my_profile_full() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.get_profile_by_id_admin(uuid);

CREATE FUNCTION forgecircle_ssot.get_profile_by_id_admin(p_user_id uuid)
RETURNS SETOF profiles
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
  SELECT p.* FROM profiles p
  WHERE p.id = p_user_id
    AND EXISTS (
      SELECT 1 FROM profiles admin_p
      WHERE admin_p.id = auth.uid()
        AND admin_p.role IN ('admin', 'super_admin')
    );
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.get_profile_by_id_admin(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.get_profile_by_id_admin(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.list_admin_and_po_profiles();

CREATE FUNCTION forgecircle_ssot.list_admin_and_po_profiles()
RETURNS SETOF profiles
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
  SELECT p.* FROM profiles p
  WHERE p.role IN ('admin', 'super_admin', 'placement_officer')
    AND p.is_deleted = false
    AND EXISTS (
      SELECT 1 FROM profiles caller
      WHERE caller.id = auth.uid()
        AND caller.role IN ('admin', 'super_admin')
    )
  ORDER BY p.full_name;
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.list_admin_and_po_profiles() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.list_admin_and_po_profiles() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS forgecircle_ssot.mentorship_toggle_availability(boolean);

CREATE FUNCTION forgecircle_ssot.mentorship_toggle_availability(p_next boolean)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_prof profiles;
  v_old_val boolean;
BEGIN
  IF v_user IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_prof
  FROM profiles
  WHERE id = v_user
    AND mentor_status = 'approved'
    AND is_approved = true;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'not_approved_mentor'
      USING ERRCODE = '42501',
            MESSAGE = 'Only approved mentors can toggle availability.';
  END IF;

  v_old_val := v_prof.is_available_for_mentorship;

  UPDATE profiles
  SET is_available_for_mentorship = p_next
  WHERE id = v_user
  RETURNING * INTO v_prof;

  PERFORM log_mentorship_audit(
    v_user,
    'mentor',
    'mentor_availability',
    v_user,
    'availability_changed',
    v_old_val::text,
    p_next::text,
    NULL,
    jsonb_build_object('old', v_old_val, 'new', p_next)
  );

  RETURN v_prof;
END;
$function$;

REVOKE EXECUTE ON FUNCTION forgecircle_ssot.mentorship_toggle_availability(boolean) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forgecircle_ssot.mentorship_toggle_availability(boolean) TO authenticated, service_role;
