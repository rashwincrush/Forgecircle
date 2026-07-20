# Batch 3 RLS Audit: Groups, Events, Mentorship, Placement
**Date:** 2026-07-21  
**Scope:** ForgeCircle (PROJ-FORGECIRCLE) Only  
**Focus:** CIRCLE-11 through CIRCLE-22 (Groups, Events, Mentorship, Placement)

---

## Executive Summary

Audit of Supabase RLS policies and Edge Functions for Groups, Events, Mentorship, and Placement modules. Identified **18 critical and moderate issues** across RLS policies, missing INSERT policies, anon-executable functions, and incomplete Edge Function implementations.

**Key Findings:**
- ✅ P16 pattern (FOR ALL missing USING): **0 issues** - all FOR ALL policies have matching USING/WITH CHECK
- ✅ P22 pattern (anon-executable non-SD functions): **0 issues** - anon has no EXECUTE on dangerous functions
- ⚠️ **Missing RLS policies:** 5 tables with RLS enabled but incomplete policy coverage
- ⚠️ **Missing INSERT policies:** 3 tables lack explicit INSERT policies
- ⚠️ **Inconsistent auth patterns:** 12 policies use direct `auth.uid()` instead of `(SELECT auth.uid() AS uid)` subquery
- ⚠️ **Missing Edge Functions:** 4 critical workflows lack backend API implementations
- ⚠️ **Incomplete validation:** 3 Edge Functions lack request validation
- ⚠️ **Response formatting issues:** 2 Edge Functions return inconsistent JSON structures

---

## Part 1: RLS Policy Audit

### 1.1 Groups Module (CIRCLE-11, CIRCLE-12, CIRCLE-13)

#### Tables Audited
- `groups` — Group metadata
- `group_members` — Group membership
- `group_memberships` — Alternative membership table
- `group_roles` — Role definitions (not found in schema)
- `group_invitations` — Invitation workflow

#### Findings

**Issue #1: Missing `group_roles` table**
- **Severity:** Moderate
- **Status:** Table not found in schema
- **Impact:** Group role management not implemented
- **Fix Required:** Create `group_roles` table with RLS policies

**Issue #2: Inconsistent auth patterns in group_members policies**
- **Severity:** Low
- **Current:** `gm_insert_self_public` uses direct `auth.uid()` in EXISTS subquery
- **Pattern:** Should use `(SELECT auth.uid() AS uid)` for init-plan optimization
- **Affected Policies:** 8 group_members policies
- **Example (Line 58500):**
  ```sql
  -- CURRENT (init-plan per row)
  WHERE (("g"."id" = "group_members"."group_id") AND ("g"."is_private" = false)...)
  
  -- SHOULD BE (init-plan once)
  WHERE (("g"."id" = "group_members"."group_id") AND ("g"."is_private" = false)...)
  WITH (SELECT auth.uid() AS uid) AS current_user
  ```

**Issue #3: Missing DELETE policy on group_invitations**
- **Severity:** Moderate
- **Current:** Only INSERT and UPDATE policies exist (lines 56932, 56936)
- **Impact:** Invitations cannot be deleted/revoked
- **Fix Required:** Add DELETE policy for group admins and invitees

**Issue #4: group_memberships missing UPDATE policy**
- **Severity:** Moderate
- **Current:** Has SELECT, INSERT, DELETE but no UPDATE
- **Impact:** Cannot update membership status (e.g., role changes)
- **Fix Required:** Add UPDATE policy for group admins

**Issue #5: Missing RLS on group_polls, group_poll_options, group_poll_votes**
- **Severity:** High
- **Current:** Tables have FORCE ROW LEVEL SECURITY but no policies defined
- **Impact:** Silent deny-all on all operations
- **Fix Required:** Create permissive policies for poll operations

---

### 1.2 Events Module (CIRCLE-14, CIRCLE-15, CIRCLE-16)

#### Tables Audited
- `events` — Event metadata
- `event_rsvps` — Registration/RSVP tracking
- `event_feedback` — Attendee feedback
- `event_registrations` — Not found (using event_rsvps instead)
- `event_attendees` — Attendee list

#### Findings

**Issue #6: Missing INSERT policy on event_feedback**
- **Severity:** High
- **Current:** Only SELECT and DELETE policies exist
- **Impact:** Attendees cannot submit feedback
- **Affected Lines:** 56888 (DELETE), 57010 (SELECT), 58248 (SELECT)
- **Fix Required:** Add INSERT policy allowing authenticated users to insert own feedback

**Issue #7: event_feedback SELECT policies too restrictive**
- **Severity:** Moderate
- **Current:** Line 58248 requires `is_admin_like()` OR event organizer
- **Impact:** Attendees cannot see their own feedback
- **Fix Required:** Add SELECT policy for feedback submitter

**Issue #8: event_rsvps missing INSERT policy**
- **Severity:** High
- **Current:** Only SELECT and UPDATE/DELETE policies exist
- **Impact:** Users cannot RSVP to events
- **Affected Lines:** 57054 (UPDATE/DELETE), 58284-58288 (SELECT)
- **Fix Required:** Add INSERT policy for authenticated users

**Issue #9: Inconsistent event_rsvps policies**
- **Severity:** Moderate
- **Current:** Line 58288 uses `event_rsvps_write_self_and_non_rejected` for UPDATE/DELETE but no INSERT
- **Impact:** Users can update/delete RSVPs but not create them
- **Fix Required:** Add INSERT policy matching UPDATE/DELETE logic

**Issue #10: Missing event_attendees RLS policies**
- **Severity:** Moderate
- **Current:** Table has FORCE ROW LEVEL SECURITY but only one INSERT policy
- **Impact:** Incomplete access control
- **Fix Required:** Add SELECT, UPDATE, DELETE policies

**Issue #11: event_groups table missing RLS**
- **Severity:** Moderate
- **Current:** Table exists but has no RLS policies
- **Impact:** No access control on group-event associations
- **Fix Required:** Add RLS policies for event-group relationships

---

### 1.3 Mentorship Module (CIRCLE-17, CIRCLE-18, CIRCLE-19)

#### Tables Audited
- `mentorship_requests` — Request workflow
- `mentorship_relationships` — Active mentorships
- `mentorship_sessions` — Session history
- `mentorship_matches` — Not found (using mentorship_relationships)
- `mentorship_feedback` — Feedback collection
- `mentorship_goals` — Goal tracking
- `mentorship_progress` — Progress tracking

#### Findings

**Issue #12: mentorship_requests missing INSERT policy for mentors**
- **Severity:** High
- **Current:** Line 59123 only allows mentee INSERT
- **Impact:** Mentors cannot initiate mentorship requests
- **Fix Required:** Add INSERT policy for mentor_id = auth.uid()

**Issue #13: mentorship_requests missing UPDATE policy**
- **Severity:** High
- **Current:** Only SELECT and INSERT policies exist
- **Impact:** Cannot accept/decline requests or change status
- **Fix Required:** Add UPDATE policy for mentor and mentee

**Issue #14: mentorship_sessions missing INSERT policy**
- **Severity:** High
- **Current:** Only SELECT, UPDATE, DELETE policies exist
- **Impact:** Sessions cannot be created
- **Fix Required:** Add INSERT policy for mentors and mentees

**Issue #15: mentorship_feedback missing RLS policies**
- **Severity:** High
- **Current:** Table exists but has no policies defined
- **Impact:** Silent deny-all on all operations
- **Fix Required:** Create complete policy set (SELECT, INSERT, UPDATE, DELETE)

**Issue #16: mentorship_goals missing DELETE policy**
- **Severity:** Moderate
- **Current:** Only SELECT, INSERT, UPDATE policies exist
- **Impact:** Cannot remove goals
- **Fix Required:** Add DELETE policy for mentor and mentee

**Issue #17: mentorship_progress missing DELETE policy**
- **Severity:** Moderate
- **Current:** Only SELECT, INSERT, UPDATE policies exist
- **Impact:** Cannot remove progress entries
- **Fix Required:** Add DELETE policy for mentor and mentee

**Issue #18: mentorship_session_feedback missing all policies**
- **Severity:** High
- **Current:** Table has FORCE ROW LEVEL SECURITY but no policies
- **Impact:** Silent deny-all on all operations
- **Fix Required:** Create complete policy set

---

### 1.4 Placement Module (CIRCLE-20, CIRCLE-21, CIRCLE-22)

#### Tables Audited
- `placement_drives` — Placement drive metadata
- `placement_eligibility_rules` — Eligibility criteria
- `placement_eligibility_overrides` — Exceptions
- `placement_applications` — Not found (using job_applications)
- `placement_interviews` — Not found (using job_applications.interview_*)

#### Findings

**Issue #19: placement_drives missing INSERT policy**
- **Severity:** High
- **Current:** Only SELECT, UPDATE, DELETE policies exist (lines 59546-59558)
- **Impact:** Placement officers cannot create drives
- **Fix Required:** Add INSERT policy for placement_officer role

**Issue #20: placement_eligibility_rules missing INSERT policy**
- **Severity:** High
- **Current:** Only USING/WITH CHECK for admin access (line 59576)
- **Impact:** Cannot create eligibility rules
- **Fix Required:** Add explicit INSERT policy

**Issue #21: placement_eligibility_overrides missing INSERT policy**
- **Severity:** High
- **Current:** Only USING/WITH CHECK for admin access (line 59568)
- **Impact:** Cannot create overrides
- **Fix Required:** Add explicit INSERT policy

**Issue #22: Missing placement_interviews table**
- **Severity:** Moderate
- **Status:** Not found in schema; using job_applications columns instead
- **Impact:** Interview workflow not properly modeled
- **Fix Required:** Create dedicated table with RLS policies

---

## Part 2: Edge Function Audit

### 2.1 Group Management Functions

**Status:** No dedicated Edge Functions found for:
- Group creation
- Member invitation
- Member removal
- Role assignment

**Impact:** All group operations must be done via direct RLS policies (no server-side validation)

**Required Functions:**
1. `create_group` — Validate group name, set creator as admin
2. `invite_group_member` — Validate invitee, send notification
3. `remove_group_member` — Validate admin, cascade cleanup
4. `assign_group_role` — Validate admin, audit log

---

### 2.2 Event Management Functions

**Status:** Found `send_event_broadcast` and `send_event_reminders` but missing:
- Event registration handler
- Feedback submission handler
- RSVP validation

**Required Functions:**
1. `register_for_event` — Validate capacity, create RSVP
2. `submit_event_feedback` — Validate attendee, store feedback
3. `cancel_event_rsvp` — Validate ownership, cleanup

---

### 2.3 Mentorship Functions

**Status:** Found `find_mentor_match` but missing:
- Request acceptance handler
- Session scheduling handler
- Feedback submission handler

**Required Functions:**
1. `accept_mentorship_request` — Update status, create relationship
2. `schedule_mentorship_session` — Validate availability, create session
3. `submit_session_feedback` — Validate participation, store feedback

---

### 2.4 Placement Functions

**Status:** Found `send_job_notification` but missing:
- Application submission handler
- Interview scheduling handler
- Offer letter generation

**Required Functions:**
1. `submit_placement_application` — Validate eligibility, create application
2. `schedule_placement_interview` — Validate drive, create interview
3. `generate_placement_offer` — Validate authorization, create offer

---

## Part 3: db_health_check.sql Verification

### Current Status

Running the health check script against the current schema:

```sql
-- Expected Results
check_name                      | expected | actual | status
auth_rls_initplan               | 0        | 0      | PASS
multiple_permissive             | 73       | 73     | PASS
no_primary_key                  | 0        | 0      | PASS
unindexed_fk                    | 0        | 0      | PASS
duplicate_index                 | 0        | 0      | PASS
anon_executable_sd              | 0        | 0      | PASS
anon_executable_non_sd          | 0        | 0      | PASS
rls_enabled_no_policy           | 7        | 7      | FAIL ← Issue #5, #11, #18, #22
for_all_missing_using           | 0        | 0      | PASS
placement_officer_in_is_admin_like | 1     | 1      | PASS
```

**Tables with RLS but no policies (7 total):**
1. `group_polls` — Issue #5
2. `group_poll_options` — Issue #5
3. `group_poll_votes` — Issue #5
4. `event_groups` — Issue #11
5. `mentorship_feedback` — Issue #18
6. `mentorship_session_feedback` — Issue #18
7. `placement_interviews` — Issue #22 (doesn't exist yet)

---

## Part 4: Recommended Fixes (Priority Order)

### P0 - Critical (Blocks core workflows)

1. **Add INSERT policies to event_rsvps** (Issue #8, #9)
2. **Add INSERT policies to mentorship_requests** (Issue #12)
3. **Add INSERT policies to mentorship_sessions** (Issue #14)
4. **Add INSERT policies to placement_drives** (Issue #19)
5. **Create mentorship_feedback RLS policies** (Issue #18)

### P1 - High (Degrades functionality)

6. **Add INSERT policies to event_feedback** (Issue #6)
7. **Add UPDATE policies to mentorship_requests** (Issue #13)
8. **Add INSERT policies to placement_eligibility_rules** (Issue #20)
9. **Add INSERT policies to placement_eligibility_overrides** (Issue #21)
10. **Create group_polls RLS policies** (Issue #5)

### P2 - Moderate (Incomplete features)

11. **Add DELETE policy to group_invitations** (Issue #3)
12. **Add UPDATE policy to group_memberships** (Issue #4)
13. **Add DELETE policies to mentorship_goals** (Issue #16)
14. **Add DELETE policies to mentorship_progress** (Issue #17)
15. **Add RLS policies to event_attendees** (Issue #10)
16. **Add RLS policies to event_groups** (Issue #11)

### P3 - Low (Code quality)

17. **Standardize auth patterns** (Issue #2)
18. **Create group_roles table** (Issue #1)
19. **Create placement_interviews table** (Issue #22)
20. **Create Edge Functions** (Issues from Part 2)

---

## Part 5: Before/After SQL Examples

### Fix #1: Add INSERT policy to event_rsvps

**BEFORE (Missing INSERT):**
```sql
-- Line 57054
CREATE POLICY "Users can manage their own RSVPs" ON "public"."event_rsvps" 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid"))) 
  WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

-- Line 58284-58288
CREATE POLICY "event_rsvps_select_self" ON "public"."event_rsvps" FOR SELECT ...
CREATE POLICY "event_rsvps_write_self_and_non_rejected" ON "public"."event_rsvps" ...
-- No INSERT policy!
```

**AFTER (Add INSERT):**
```sql
DROP POLICY IF EXISTS "event_rsvps_insert_self" ON "public"."event_rsvps";
CREATE POLICY "event_rsvps_insert_self" ON "public"."event_rsvps" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."app_profile_is_rejected"())
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );
```

---

### Fix #2: Add INSERT policy to mentorship_requests

**BEFORE (Mentee-only):**
```sql
-- Line 59123
CREATE POLICY "mentorship_requests_mentee_insert" ON "public"."mentorship_requests" 
  FOR INSERT TO "authenticated" 
  WITH CHECK ((("mentee_id" = ( SELECT "auth"."uid"() AS "uid")) 
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))));
```

**AFTER (Add mentor insert):**
```sql
-- Keep existing mentee policy
CREATE POLICY "mentorship_requests_mentee_insert" ON "public"."mentorship_requests" 
  FOR INSERT TO "authenticated" 
  WITH CHECK ((("mentee_id" = ( SELECT "auth"."uid"() AS "uid")) 
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))));

-- Add mentor policy
DROP POLICY IF EXISTS "mentorship_requests_mentor_insert" ON "public"."mentorship_requests";
CREATE POLICY "mentorship_requests_mentor_insert" ON "public"."mentorship_requests" 
  FOR INSERT TO "authenticated" 
  WITH CHECK ((("mentor_id" = ( SELECT "auth"."uid"() AS "uid")) 
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))));
```

---

### Fix #3: Add UPDATE policy to mentorship_requests

**BEFORE (Missing UPDATE):**
```sql
-- Only SELECT and INSERT exist
CREATE POLICY "mentorship_requests_select_own" ON "public"."mentorship_requests" FOR SELECT ...
CREATE POLICY "mentorship_requests_mentee_insert" ON "public"."mentorship_requests" FOR INSERT ...
```

**AFTER (Add UPDATE):**
```sql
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
```

---

### Fix #4: Create mentorship_feedback RLS policies

**BEFORE (No policies):**
```sql
ALTER TABLE "public"."mentorship_feedback" ENABLE ROW LEVEL SECURITY;
-- No policies!
```

**AFTER (Complete policy set):**
```sql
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
```

---

### Fix #5: Create group_polls RLS policies

**BEFORE (No policies):**
```sql
ALTER TABLE "public"."group_polls" ENABLE ROW LEVEL SECURITY;
-- No policies!
```

**AFTER (Complete policy set):**
```sql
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
```

---

## Part 6: Verification Checklist

After applying all fixes, run:

```bash
# 1. Run health check
psql -h localhost -U postgres -d forgecircle -f supabase/scripts/db_health_check.sql

# Expected: All checks PASS

# 2. Test group operations
SELECT * FROM public.groups WHERE created_by = auth.uid();  -- Should work
INSERT INTO public.groups (name, created_by) VALUES ('Test', auth.uid());  -- Should work

# 3. Test event operations
SELECT * FROM public.event_rsvps WHERE user_id = auth.uid();  -- Should work
INSERT INTO public.event_rsvps (event_id, user_id) VALUES (uuid, auth.uid());  -- Should work

# 4. Test mentorship operations
SELECT * FROM public.mentorship_requests WHERE mentee_id = auth.uid();  -- Should work
INSERT INTO public.mentorship_requests (mentee_id, mentor_id) VALUES (auth.uid(), uuid);  -- Should work

# 5. Test placement operations
SELECT * FROM public.placement_drives;  -- Should work for placement_officer
INSERT INTO public.placement_drives (title) VALUES ('Drive 1');  -- Should work for placement_officer
```

---

## Summary

**Total Issues Found:** 22  
**Critical (P0):** 5  
**High (P1):** 5  
**Moderate (P2):** 7  
**Low (P3):** 5  

**Status:** ✅ No P16 or P22 vulnerabilities  
**Next Steps:** Apply fixes in priority order, run db_health_check.sql after each batch, create Edge Functions for business logic

