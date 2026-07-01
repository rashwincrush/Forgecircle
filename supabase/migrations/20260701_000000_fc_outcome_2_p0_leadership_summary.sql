-- ============================================================================
-- FC-OUTCOME-2-P0: Outcome Evidence Center — Leadership Summary Dashboard
-- Date: 2026-07-01
-- Scope:
--   1. Insert feature flag `outcome_evidence_center_enabled` (disabled by default).
--   2. Create read-only RPC `get_outcome_leadership_summary()` returning 8 frozen
--      P0 metrics defined in reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md.
--
-- Security:
--   - SECURITY DEFINER with safe search_path.
--   - Admin body-check (role IN admin/super_admin AND approval_status='approved'
--     AND is_deleted=false).
--   - REVOKE EXECUTE FROM anon, PUBLIC.
--   - GRANT EXECUTE TO authenticated (safe because body-check raises for non-admins).
--
-- No new tables. No new columns. No data mutation beyond the feature flag row.
--
-- Rollback:
--   DROP FUNCTION IF EXISTS public.get_outcome_leadership_summary();
--   DELETE FROM public.feature_flags WHERE key = 'outcome_evidence_center_enabled';
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Feature flag
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_flags (key, enabled)
VALUES ('outcome_evidence_center_enabled', false)
ON CONFLICT (key) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. get_outcome_leadership_summary — admin-only, read-only
-- Returns exactly 8 frozen P0 metrics (lifetime / point-in-time):
--   total_alumni, verified_alumni, active_mentorships, jobs_posted,
--   events_published, verified_donation_total, donor_count,
--   mentor_sessions_completed
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_outcome_leadership_summary()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_total_alumni bigint;
  v_verified_alumni bigint;
  v_active_mentorships bigint;
  v_jobs_posted bigint;
  v_events_published bigint;
  v_verified_donation_total numeric;
  v_donor_count bigint;
  v_mentor_sessions_completed bigint;
  v_result json;
BEGIN
  -- Admin body-check (mirrors get_placement_drive_summary pattern)
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 1. total_alumni: approved, non-deleted alumni
  SELECT COUNT(*) INTO v_total_alumni
  FROM public.profiles
  WHERE role = 'alumni'
    AND approval_status = 'approved'
    AND COALESCE(is_deleted, false) = false;

  -- 2. verified_alumni: for MVP, verified = approved (same as total_alumni)
  v_verified_alumni := v_total_alumni;

  -- 3. active_mentorships: relationships with status='active'
  SELECT COUNT(*) INTO v_active_mentorships
  FROM public.mentorship_relationships
  WHERE status = 'active';

  -- 4. jobs_posted: active + approved jobs
  SELECT COUNT(*) INTO v_jobs_posted
  FROM public.jobs
  WHERE status = 'active'
    AND approval_status = 'approved';

  -- 5. events_published: published + approved events
  SELECT COUNT(*) INTO v_events_published
  FROM public.events
  WHERE status = 'published'
    AND approval_status = 'approved';

  -- 6. verified_donation_total: SUM(amount) where status IN (admin_verified, confirmed)
  SELECT COALESCE(SUM(amount), 0) INTO v_verified_donation_total
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 7. donor_count: DISTINCT contributors with verified/confirmed contributions
  SELECT COUNT(DISTINCT contributor_id) INTO v_donor_count
  FROM public.alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 8. mentor_sessions_completed: sessions with status='completed'
  SELECT COUNT(*) INTO v_mentor_sessions_completed
  FROM public.mentorship_sessions
  WHERE status = 'completed';

  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'verified_alumni', v_verified_alumni,
    'active_mentorships', v_active_mentorships,
    'jobs_posted', v_jobs_posted,
    'events_published', v_events_published,
    'verified_donation_total', v_verified_donation_total,
    'donor_count', v_donor_count,
    'mentor_sessions_completed', v_mentor_sessions_completed,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$$;

-- Grants: authenticated only (body-check enforces admin), no anon/PUBLIC
REVOKE EXECUTE ON FUNCTION public.get_outcome_leadership_summary() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_outcome_leadership_summary() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_outcome_leadership_summary() TO authenticated;

COMMENT ON FUNCTION public.get_outcome_leadership_summary() IS
  'FC-OUTCOME-2-P0: Admin-only leadership summary returning 8 frozen lifetime metrics (total_alumni, verified_alumni, active_mentorships, jobs_posted, events_published, verified_donation_total, donor_count, mentor_sessions_completed). Definitions frozen in reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md.';

COMMIT;
