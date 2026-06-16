# ForgeCircle Manual UAT — Consolidated Bug Register

**Date:** 2026-06-08
**Tester:** Devin
**Total Bugs Found:** 9
**P0 Security:** 0
**P1 Launch Blockers:** 0
**P2 Demo Blockers:** 7
**P3 Documentation/Config:** 2

---

## Bug Register Table

| Bug ID | Stage | Module | Role | Severity | Summary | Launch Blocking? | Fix Priority | Status |
|--------|-------|--------|------|----------|---------|----------------|--------------|--------|
| BUG_STAGE1_01 | 1 | Auth | admin | P2 | Missing pending employer test user | No — test data only | Low | Open |
| BUG_STAGE1_02 | 1 | Auth | blocked | P2 | Blocked user `is_active` not set in DB | No — fixed during UAT | High | **Fixed** |
| BUG_STAGE1_03 | 1 | Auth | all | P2 | Incomplete profiles block dashboard tests | No — test data only | Low | Open |
| BUG_STAGE1_04 | 1 | Auth | all | P2 | RBAC tests masked by incomplete profiles | No — test data only | Low | Open |
| BUG_STAGE2_01 | 2 | Directory | blocked | P2 | Blocked user read-only access product decision needed | No — product decision | Medium | Open |
| BUG_STAGE3_01 | 3 | Jobs | employer | P2 | Employer post job React hydration timeout | No — timing issue | Medium | Open |
| BUG_STAGE4_01 | 4 | Groups | employer | P2 | Employer can access `/groups` — product behavior question | No — product decision | Medium | Open |
| BUG_STAGE4_02 | 4 | Mentorship | all | P2 | No test users have `is_mentor=true` | No — test data only | Low | Open |
| — | 5 | Notifications | student | P3 | Notifications page missing h1/h2 heading | No | Low | Open |

---

## Detailed Bug Summaries

### BUG_STAGE1_01 — Missing Pending Employer Test User
**Stage:** 1 | **Module:** Auth | **Role:** admin | **Severity:** P2

**Summary:** No `e2e.pending.employer@forgecircle.test` user exists in the database, preventing testing of the pending employer approval flow.

**Root Cause:** Test data was never seeded for this role state.

**Impact:** Cannot verify admin approval flow for employers.

**Fix:** Create pending employer test user:
```sql
INSERT INTO profiles (email, role, approval_status, is_profile_complete)
VALUES ('e2e.pending.employer@forgecircle.test', 'employer', 'pending', true);
```

**Status:** Open — test data fix needed

---

### BUG_STAGE1_02 — Blocked User Not Actually Blocked
**Stage:** 1 | **Module:** Auth | **Role:** blocked | **Severity:** P2

**Summary:** The `e2e.blocked@forgecircle.test` user had `is_active=true` in the database, meaning they were not actually blocked.

**Root Cause:** Test data was seeded incorrectly.

**Impact:** Blocked user tests would falsely pass; security control not verified.

**Fix Applied During UAT:**
```sql
UPDATE profiles SET is_active = false WHERE email = 'e2e.blocked@forgecircle.test';
```

**Status:** **FIXED** during Stage 1 UAT

---

### BUG_STAGE1_03 — Incomplete Profile Blocks Dashboard Tests
**Stage:** 1 | **Module:** Auth | **Role:** all | **Severity:** P2

**Summary:** Multiple test users had `is_profile_complete=false`, causing them to be redirected to the profile completion page instead of the dashboard. This masked RBAC tests.

**Root Cause:** Test data was not fully populated for academic/company fields.

**Impact:** RBAC and dashboard tests could not execute for affected users.

**Fix Applied During UAT:**
```sql
UPDATE profiles SET is_profile_complete = true, ... WHERE email LIKE 'e2e.%';
```

**Status:** **FIXED** during Stage 1 UAT

---

### BUG_STAGE1_04 — RBAC Masked by Incomplete Profile
**Stage:** 1 | **Module:** Auth | **Role:** all | **Severity:** P2

**Summary:** The incomplete profile redirect (`is_profile_complete=false` → profile completion page) prevented testing of actual RBAC restrictions. Users were being redirected for profile completion, not for role violations.

**Root Cause:** Incomplete profiles were the first guard, masking the RBAC guard.

**Impact:** Could not verify that RBAC policies correctly restrict access based on role.

**Fix:** Same as BUG_STAGE1_03 — complete all test user profiles.

**Status:** **FIXED** during Stage 1 UAT

---

### BUG_STAGE2_01 — Blocked User Read-Only Access Decision
**Stage:** 2 | **Module:** Directory | **Role:** blocked | **Severity:** P2

**Summary:** After fixing `is_active=false`, the blocked user could still view the directory in read-only mode. Could not send messages or connection requests (RLS prevented writes). Product decision needed on whether blocked users should have any directory access.

**Root Cause:** Product behavior question — should blocked users have read-only access?

**Impact:** Demo/sales unclear on blocked user experience.

**Options:**
- A: Blocked users get read-only directory access (current behavior)
- B: Blocked users get no access at all (redirect to a blocked page)

**Status:** Open — product decision needed

---

### BUG_STAGE3_01 — Employer Post Job Timeout
**Stage:** 3 | **Module:** Jobs | **Role:** employer | **Severity:** P2

**Summary:** The `e2e.employer@forgecircle.test` user could access the `/employer/jobs/post` page (nav visible, URL correct) but the form did not render within the 15-second timeout. The page showed "Initializing..." — React hydration delay.

**Root Cause:** React hydration timing issue in Playwright test, not a product bug. The existing `jobs-employer.spec.ts` test passes with longer waits.

**Impact:** Cannot demo employer job posting in UAT without longer timeouts.

**Fix:** Increase timeout in test or use `waitUntil: 'networkidle'`.

**Status:** Open — test timing fix needed

---

### BUG_STAGE4_01 — Employer Groups Access
**Stage:** 4 | **Module:** Groups | **Role:** employer | **Severity:** P2

**Summary:** The existing `groups.spec.ts` test asserts that employers are redirected away from `/groups`. However, in Stage 4 UAT, the approved employer successfully accessed `/groups`. This contradicts the test expectation.

**Root Cause:** Either the test expectation is outdated or the product behavior changed.

**Impact:** Demo/sales unclear on employer group access.

**Options:**
- A: Allow employers to view/join public groups (update test)
- B: Block employers from groups (add route guard)

**Status:** Open — product decision needed

---

### BUG_STAGE4_02 — No Mentors in Test Data
**Stage:** 4 | **Module:** Mentorship | **Role:** all | **Severity:** P2

**Summary:** No test users have `is_mentor=true`, preventing the find-mentors tab from rendering. The `mentorship.spec.ts` test handles this by skipping, but UAT requires actual mentor data.

**Root Cause:** Test data not seeded with mentors.

**Impact:** Cannot demo mentorship discovery flow.

**Fix:**
```sql
UPDATE profiles
SET is_mentor = true,
    mentor_status = 'approved',
    mentor_availability = 'open',
    mentor_topics = ARRAY['career', 'leadership', 'technology']
WHERE email = 'e2e.alumni@forgecircle.test';
```

**Status:** Open — test data fix needed

---

### Stage 5 — Notifications Page Heading (No Bug File)
**Stage:** 5 | **Module:** Notifications | **Role:** student | **Severity:** P3

**Summary:** The notifications page loads successfully (no 404/500) but the test's `page.locator('h1, h2').first()` assertion fails because the page layout doesn't include a visible heading element.

**Root Cause:** Page layout uses a different structure (e.g., sidebar + list view without a prominent heading).

**Impact:** Test assertion issue, not a functional bug.

**Fix:** Add a visible `<h1>` or `<h2>` heading to the notifications page for accessibility and testability.

**Status:** Open — UI enhancement

---

## Fix Priority Matrix

| Priority | Bug ID | Effort | Impact |
|----------|--------|--------|--------|
| 1 | BUG_STAGE1_02 | 5 min | Security fix already applied |
| 2 | BUG_STAGE1_03 | 5 min | Test data fix already applied |
| 3 | BUG_STAGE4_02 | 5 min | Enables mentorship demo |
| 4 | BUG_STAGE3_01 | 30 min | Test timing fix |
| 5 | BUG_STAGE2_01 | 1 hour | Product decision + possible code change |
| 6 | BUG_STAGE4_01 | 1 hour | Product decision + possible code change |
| 7 | BUG_STAGE1_01 | 10 min | Test data seeding |
| 8 | Stage 5 heading | 15 min | UI enhancement |

---

## Retest Plan

After fixes are applied, retest in this order:

1. **Stage 1 regression:** Run `manual-uat-stage-1.spec.ts` to verify blocked user and profile fixes
2. **Stage 2 regression:** Run `manual-uat-stage-2.spec.ts` to verify blocked user behavior
3. **Stage 3 regression:** Run `manual-uat-stage-3.spec.ts` with `networkidle` waits
4. **Stage 4 regression:** Run `manual-uat-stage-4.spec.ts` with mentor data seeded
5. **Stage 5 regression:** Run `manual-uat-stage-5.spec.ts` with notifications heading
6. **Full suite:** Run all 5 specs in sequence

---

*This bug register consolidates all findings from the 5-stage Manual UAT of ForgeCircle. All bugs have been documented with DB evidence, screenshots, and suggested fixes. No P0 or P1 launch blockers were found.*
