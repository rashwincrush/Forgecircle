-- ============================================================================
-- FC-FIX-1: Auth/Profile Role Escalation Lockdown
-- Description: Database-level guard that prevents non-admin users from
--              updating privileged profiles columns (role, plan, approval_status,
--              is_admin, is_approved, is_active, is_deleted, etc.) even if they
--              bypass frontend filtering.
-- Risk: P0 - Privilege escalation
-- Date: 2026-07-02
-- ============================================================================

BEGIN;

-- List of columns that only admins/super_admins may mutate on profiles.
CREATE OR REPLACE FUNCTION public.enforce_profile_privilege_guard()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_privileged_cols text[] := ARRAY[
    'role', 'is_admin', 'approval_status', 'is_approved', 'is_deleted',
    'is_hidden', 'is_active', 'plan', 'verified', 'is_mentor', 'is_employer',
    'is_data_purged', 'account_type', 'admin_notes', 'blocked_at',
    'blocked_reason', 'version', 'e2e_run_id', 'verification_reviewed_by',
    'verification_reviewed_at', 'verified_by', 'verified_at', 'approved_at',
    'approval_reason', 'rejected_by', 'rejection_date', 'rejection_comment',
    'rejection_reason', 'deleted_by', 'deleted_at', 'approval_reviewed_by',
    'approval_reviewed_at', 'telegram_chat_id', 'telegram_connected_at',
    'placement_profile_complete', 'calendar_sync_enabled',
    'calendar_sync_provider', 'calendar_sync_consent',
    'calendar_sync_consent_at', 'calendar_sync_consent_ip',
    'calendar_sync_consent_user_agent', 'calendar_sync_revoked_at',
    'calendar_sync_revocation_reason'
  ];
  v_col text;
  v_is_admin boolean;
  v_old_json jsonb;
  v_new_json jsonb;
BEGIN
  -- Admins and super_admins are allowed to update privileged columns.
  v_is_admin := public.app_is_admin();
  IF v_is_admin THEN
    RETURN NEW;
  END IF;

  -- Non-admin users: reject any change to a privileged column.
  v_old_json := to_jsonb(OLD);
  v_new_json := to_jsonb(NEW);
  FOREACH v_col IN ARRAY v_privileged_cols
  LOOP
    IF v_old_json ? v_col AND v_new_json ? v_col THEN
      IF v_old_json->v_col IS DISTINCT FROM v_new_json->v_col THEN
        RAISE EXCEPTION 'not_authorized: users cannot modify %', v_col
          USING ERRCODE = '42501';
      END IF;
    END IF;
  END LOOP;

  RETURN NEW;
END;
$function$;

-- Drop existing trigger if present and recreate to ensure latest version.
DROP TRIGGER IF EXISTS profiles_privilege_guard_trigger ON public.profiles;

CREATE TRIGGER profiles_privilege_guard_trigger
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_profile_privilege_guard();

COMMIT;
