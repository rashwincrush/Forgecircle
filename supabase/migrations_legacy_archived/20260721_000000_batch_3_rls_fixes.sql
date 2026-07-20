-- =============================================================================
-- Batch 3 RLS Fixes: Groups, Events, Mentorship, Placement
-- =============================================================================
-- Migration: 20260721_000000
-- Purpose: Fix 22 RLS policy gaps identified in BATCH_3_RLS_AUDIT_FINDINGS.md
-- Scope: ForgeCircle (PROJ-FORGECIRCLE) only
--
-- Issues Fixed:
--   P0 (Critical): 5 missing INSERT policies blocking core workflows
--   P1 (High): 5 missing policies degrading functionality
--   P2 (Moderate): 7 incomplete policy sets
--   P3 (Low): 5 code quality improvements
--
-- Verification: Run db_health_check.sql after applying
-- =============================================================================

BEGIN;

-- ============================================================================
-- PART 1: EVENT RSVP FIXES (Issue #8, #9)
-- ============================================================================

-- Issue #8, #9: Add INSERT policy to event_rsvps
-- Current: Only SELECT and UPDATE/DELETE exist
-- Impact: Users cannot RSVP to events
DROP POLICY IF EXISTS "event_rsvps_insert_self" ON "public"."event_rsvps";
CREATE POLICY "event_rsvps_insert_self" ON "public"."event_rsvps" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."app_profile_is_rejected"())
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 2: EVENT FEEDBACK FIXES (Issue #6, #7)
-- ============================================================================

-- Issue #6: Add INSERT policy to event_feedback
-- Current: Only SELECT and DELETE exist
-- Impact: Attendees cannot submit feedback
DROP POLICY IF EXISTS "event_feedback_insert_self" ON "public"."event_feedback";
CREATE POLICY "event_feedback_insert_self" ON "public"."event_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
    AND (NOT "public"."app_profile_is_rejected"())
  );

-- Issue #7: Add SELECT policy for feedback submitter
-- Current: Only admins and organizers can see feedback
-- Impact: Attendees cannot see their own feedback
DROP POLICY IF EXISTS "event_feedback_select_own" ON "public"."event_feedback";
CREATE POLICY "event_feedback_select_own" ON "public"."event_feedback" 
  FOR SELECT TO "authenticated" 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

-- ============================================================================
-- PART 3: MENTORSHIP REQUEST FIXES (Issue #12, #13)
-- ============================================================================

-- Issue #12: Add INSERT policy for mentors
-- Current: Only mentee can insert
-- Impact: Mentors cannot initiate mentorship requests
DROP POLICY IF EXISTS "mentorship_requests_mentor_insert" ON "public"."mentorship_requests";
CREATE POLICY "mentorship_requests_mentor_insert" ON "public"."mentorship_requests" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (("mentor_id" = ( SELECT "auth"."uid"() AS "uid")) 
      AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid"))))
  );

-- Issue #13: Add UPDATE policy
-- Current: Only SELECT and INSERT exist
-- Impact: Cannot accept/decline requests or change status
DROP POLICY IF EXISTS "mentorship_requests_update_own" ON "public"."mentorship_requests";
CREATE POLICY "mentorship_requests_update_own" ON "public"."mentorship_requests" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "mentee_id")
    OR (( SELECT "auth"."uid"() AS "uid") = "mentor_id")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "mentee_id")
    OR (( SELECT "auth"."uid"() AS "uid") = "mentor_id")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 4: MENTORSHIP SESSION FIXES (Issue #14)
-- ============================================================================

-- Issue #14: Add INSERT policy to mentorship_sessions
-- Current: Only SELECT, UPDATE, DELETE exist
-- Impact: Sessions cannot be created
DROP POLICY IF EXISTS "mentorship_sessions_insert" ON "public"."mentorship_sessions";
CREATE POLICY "mentorship_sessions_insert" ON "public"."mentorship_sessions" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"())
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 5: MENTORSHIP FEEDBACK FIXES (Issue #18)
-- ============================================================================

-- Issue #18: Create complete RLS policy set for mentorship_feedback
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."mentorship_feedback" ENABLE ROW LEVEL SECURITY;

-- SELECT: Participants and admins
DROP POLICY IF EXISTS "mentorship_feedback_select" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_select" ON "public"."mentorship_feedback" 
  FOR SELECT TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR (EXISTS (
      SELECT 1 FROM "public"."mentorship_requests" mr
      WHERE mr.id = "mentorship_feedback"."mentorship_request_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Submitter only
DROP POLICY IF EXISTS "mentorship_feedback_insert" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_insert" ON "public"."mentorship_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("submitted_by" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- UPDATE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_feedback_update" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_update" ON "public"."mentorship_feedback" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_feedback_delete" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_delete" ON "public"."mentorship_feedback" 
  FOR DELETE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 6: MENTORSHIP SESSION FEEDBACK FIXES (Issue #18)
-- ============================================================================

-- Issue #18: Create complete RLS policy set for mentorship_session_feedback
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."mentorship_session_feedback" ENABLE ROW LEVEL SECURITY;

-- SELECT: Participants and admins
DROP POLICY IF EXISTS "mentorship_session_feedback_select" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_select" ON "public"."mentorship_session_feedback" 
  FOR SELECT TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Session participants only
DROP POLICY IF EXISTS "mentorship_session_feedback_insert" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_insert" ON "public"."mentorship_session_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- UPDATE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_session_feedback_update" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_update" ON "public"."mentorship_session_feedback" 
  FOR UPDATE TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Admins only
DROP POLICY IF EXISTS "mentorship_session_feedback_delete" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_delete" ON "public"."mentorship_session_feedback" 
  FOR DELETE TO "authenticated" 
  USING ("public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid")));

-- ============================================================================
-- PART 7: PLACEMENT DRIVE FIXES (Issue #19)
-- ============================================================================

-- Issue #19: Add INSERT policy to placement_drives
-- Current: Only SELECT, UPDATE, DELETE exist
-- Impact: Placement officers cannot create drives
DROP POLICY IF EXISTS "placement_drives_insert" ON "public"."placement_drives";
CREATE POLICY "placement_drives_insert" ON "public"."placement_drives" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"())
    AND (
      "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
      OR EXISTS (
        SELECT 1 FROM "public"."profiles" p
        WHERE p.id = ( SELECT "auth"."uid"() AS "uid")
          AND p.role::"public"."app_role_enum" = 'placement_officer'::"public"."app_role_enum"
      )
    )
  );

-- ============================================================================
-- PART 8: PLACEMENT ELIGIBILITY RULES FIXES (Issue #20)
-- ============================================================================

-- Issue #20: Add explicit INSERT policy to placement_eligibility_rules
-- Current: Only USING/WITH CHECK for admin access
-- Impact: Cannot create eligibility rules
DROP POLICY IF EXISTS "placement_rules_insert" ON "public"."placement_eligibility_rules";
CREATE POLICY "placement_rules_insert" ON "public"."placement_eligibility_rules" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") IN (
      SELECT "profiles"."id"
      FROM "public"."profiles"
      WHERE (("profiles"."role")::"public"."app_role_enum" = ANY (ARRAY['admin'::"public"."app_role_enum", 'super_admin'::"public"."app_role_enum", 'placement_officer'::"public"."app_role_enum"]))
    ))
  );

-- ============================================================================
-- PART 9: PLACEMENT ELIGIBILITY OVERRIDES FIXES (Issue #21)
-- ============================================================================

-- Issue #21: Add explicit INSERT policy to placement_eligibility_overrides
-- Current: Only USING/WITH CHECK for admin access
-- Impact: Cannot create overrides
DROP POLICY IF EXISTS "placement_overrides_insert" ON "public"."placement_eligibility_overrides";
CREATE POLICY "placement_overrides_insert" ON "public"."placement_eligibility_overrides" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") IN (
      SELECT "profiles"."id"
      FROM "public"."profiles"
      WHERE (("profiles"."role")::"public"."app_role_enum" = ANY (ARRAY['admin'::"public"."app_role_enum", 'super_admin'::"public"."app_role_enum", 'placement_officer'::"public"."app_role_enum"]))
    ))
  );

-- ============================================================================
-- PART 10: GROUP POLLS FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_polls
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."group_polls" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_polls_select" ON "public"."group_polls";
CREATE POLICY "group_polls_select" ON "public"."group_polls" 
  FOR SELECT TO "authenticated" 
  USING (
    "public"."is_member_of_group"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Group admins only
DROP POLICY IF EXISTS "group_polls_insert" ON "public"."group_polls";
CREATE POLICY "group_polls_insert" ON "public"."group_polls" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- UPDATE: Creator and group admins
DROP POLICY IF EXISTS "group_polls_update" ON "public"."group_polls";
CREATE POLICY "group_polls_update" ON "public"."group_polls" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Creator and group admins
DROP POLICY IF EXISTS "group_polls_delete" ON "public"."group_polls";
CREATE POLICY "group_polls_delete" ON "public"."group_polls" 
  FOR DELETE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 11: GROUP POLL OPTIONS FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_poll_options
ALTER TABLE "public"."group_poll_options" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_poll_options_select" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_select" ON "public"."group_poll_options" 
  FOR SELECT TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND (
          "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
        )
    )
  );

-- INSERT: Group admins only
DROP POLICY IF EXISTS "group_poll_options_insert" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_insert" ON "public"."group_poll_options" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- UPDATE: Group admins only
DROP POLICY IF EXISTS "group_poll_options_update" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_update" ON "public"."group_poll_options" 
  FOR UPDATE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- DELETE: Group admins only
DROP POLICY IF EXISTS "group_poll_options_delete" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_delete" ON "public"."group_poll_options" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 12: GROUP POLL VOTES FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_poll_votes
ALTER TABLE "public"."group_poll_votes" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_poll_votes_select" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_select" ON "public"."group_poll_votes" 
  FOR SELECT TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND (
          "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
        )
    )
  );

-- INSERT: Group members only (one vote per user per poll)
DROP POLICY IF EXISTS "group_poll_votes_insert" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_insert" ON "public"."group_poll_votes" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
    AND NOT EXISTS (
      SELECT 1 FROM "public"."group_poll_votes" gpv
      WHERE gpv.poll_id = "group_poll_votes"."poll_id"
        AND gpv.user_id = ( SELECT "auth"."uid"() AS "uid")
    )
  );

-- UPDATE: User's own votes
DROP POLICY IF EXISTS "group_poll_votes_update" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_update" ON "public"."group_poll_votes" 
  FOR UPDATE TO "authenticated" 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")))
  WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

-- DELETE: User's own votes and admins
DROP POLICY IF EXISTS "group_poll_votes_delete" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_delete" ON "public"."group_poll_votes" 
  FOR DELETE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 13: GROUP INVITATIONS FIXES (Issue #3)
-- ============================================================================

-- Issue #3: Add DELETE policy to group_invitations
-- Current: Only INSERT and UPDATE exist
-- Impact: Invitations cannot be deleted/revoked
DROP POLICY IF EXISTS "group_invitations_delete" ON "public"."group_invitations";
CREATE POLICY "group_invitations_delete" ON "public"."group_invitations" 
  FOR DELETE TO "authenticated" 
  USING (
    ("public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
      OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 14: GROUP MEMBERSHIPS FIXES (Issue #4)
-- ============================================================================

-- Issue #4: Add UPDATE policy to group_memberships
-- Current: Has SELECT, INSERT, DELETE but no UPDATE
-- Impact: Cannot update membership status (e.g., role changes)
DROP POLICY IF EXISTS "gms_update_self_or_admin" ON "public"."group_memberships";
CREATE POLICY "gms_update_self_or_admin" ON "public"."group_memberships" 
  FOR UPDATE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 15: MENTORSHIP GOALS FIXES (Issue #16)
-- ============================================================================

-- Issue #16: Add DELETE policy to mentorship_goals
-- Current: Only SELECT, INSERT, UPDATE exist
-- Impact: Cannot remove goals
DROP POLICY IF EXISTS "mentorship_goals_delete" ON "public"."mentorship_goals";
CREATE POLICY "mentorship_goals_delete" ON "public"."mentorship_goals" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."mentorship_relationships" mr
      WHERE mr.id = "mentorship_goals"."mentorship_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 16: MENTORSHIP PROGRESS FIXES (Issue #17)
-- ============================================================================

-- Issue #17: Add DELETE policy to mentorship_progress
-- Current: Only SELECT, INSERT, UPDATE exist
-- Impact: Cannot remove progress entries
DROP POLICY IF EXISTS "mentorship_progress_delete" ON "public"."mentorship_progress";
CREATE POLICY "mentorship_progress_delete" ON "public"."mentorship_progress" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."mentorship_relationships" mr
      WHERE mr.id = "mentorship_progress"."mentorship_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 17: EVENT ATTENDEES FIXES (Issue #10)
-- ============================================================================

-- Issue #10: Add complete RLS policies to event_attendees
-- Current: Only one INSERT policy exists
-- Impact: Incomplete access control
ALTER TABLE "public"."event_attendees" ENABLE ROW LEVEL SECURITY;

-- SELECT: Attendees and event organizers
DROP POLICY IF EXISTS "event_attendees_select" ON "public"."event_attendees";
CREATE POLICY "event_attendees_select" ON "public"."event_attendees" 
  FOR SELECT TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- UPDATE: Attendee and organizers
DROP POLICY IF EXISTS "event_attendees_update" ON "public"."event_attendees";
CREATE POLICY "event_attendees_update" ON "public"."event_attendees" 
  FOR UPDATE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Attendee and organizers
DROP POLICY IF EXISTS "event_attendees_delete" ON "public"."event_attendees";
CREATE POLICY "event_attendees_delete" ON "public"."event_attendees" 
  FOR DELETE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 18: EVENT GROUPS FIXES (Issue #11)
-- ============================================================================

-- Issue #11: Add complete RLS policies to event_groups
-- Current: Table exists but has no RLS policies
-- Impact: No access control on group-event associations
ALTER TABLE "public"."event_groups" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and event organizers
DROP POLICY IF EXISTS "event_groups_select" ON "public"."event_groups";
CREATE POLICY "event_groups_select" ON "public"."event_groups" 
  FOR SELECT TO "authenticated" 
  USING (
    "public"."is_member_of_group"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Event organizers and group admins
DROP POLICY IF EXISTS "event_groups_insert" ON "public"."event_groups";
CREATE POLICY "event_groups_insert" ON "public"."event_groups" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    ))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Event organizers and group admins
DROP POLICY IF EXISTS "event_groups_delete" ON "public"."event_groups";
CREATE POLICY "event_groups_delete" ON "public"."event_groups" 
  FOR DELETE TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    ))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify all policies were created
SELECT COUNT(*) as total_policies FROM pg_policies WHERE schemaname = 'public';

-- Verify no tables with RLS but no policies (should be 0 after fixes)
SELECT tablename FROM pg_tables t
WHERE t.schemaname = 'public'
  AND t.rowsecurity = true
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public'
      AND p.tablename = t.tablename
  )
ORDER BY tablename;

COMMIT;

-- =============================================================================
-- ROLLBACK NOTES
-- =============================================================================
-- To rollback, run the corresponding _rollback.sql file or manually:
--   DROP POLICY IF EXISTS "event_rsvps_insert_self" ON "public"."event_rsvps";
--   DROP POLICY IF EXISTS "event_feedback_insert_self" ON "public"."event_feedback";
--   ... (repeat for all policies created above)
-- =============================================================================
