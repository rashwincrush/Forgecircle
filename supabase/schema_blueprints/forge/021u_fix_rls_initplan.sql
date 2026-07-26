-- 021u_fix_rls_initplan.sql
-- Fix RLS policies added in 021k/021s to avoid direct auth.uid() init plans.
-- Pattern: (SELECT auth.uid() AS uid) instead of auth.uid()

SET search_path = forge, public;

-- group_rate_limits
DROP POLICY IF EXISTS group_rate_limits_authenticated_insert ON forge.group_rate_limits;
CREATE POLICY group_rate_limits_authenticated_insert
  ON forge.group_rate_limits
  FOR INSERT
  TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

DROP POLICY IF EXISTS group_rate_limits_authenticated_update ON forge.group_rate_limits;
CREATE POLICY group_rate_limits_authenticated_update
  ON forge.group_rate_limits
  FOR UPDATE
  TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid))
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

-- alumni_referrals
DROP POLICY IF EXISTS alumni_referrals_select_own ON forge.alumni_referrals;
CREATE POLICY alumni_referrals_select_own
  ON forge.alumni_referrals
  FOR SELECT
  TO authenticated
  USING (
    shared_by_profile_id = (SELECT auth.uid() AS uid)
    OR applicant_id = (SELECT auth.uid() AS uid)
  );

DROP POLICY IF EXISTS alumni_referrals_insert_own ON forge.alumni_referrals;
CREATE POLICY alumni_referrals_insert_own
  ON forge.alumni_referrals
  FOR INSERT
  TO authenticated
  WITH CHECK (shared_by_profile_id = (SELECT auth.uid() AS uid));

DROP POLICY IF EXISTS alumni_referrals_update_own ON forge.alumni_referrals;
CREATE POLICY alumni_referrals_update_own
  ON forge.alumni_referrals
  FOR UPDATE
  TO authenticated
  USING (
    shared_by_profile_id = (SELECT auth.uid() AS uid)
    OR applicant_id = (SELECT auth.uid() AS uid)
  )
  WITH CHECK (
    shared_by_profile_id = (SELECT auth.uid() AS uid)
    OR applicant_id = (SELECT auth.uid() AS uid)
  );
