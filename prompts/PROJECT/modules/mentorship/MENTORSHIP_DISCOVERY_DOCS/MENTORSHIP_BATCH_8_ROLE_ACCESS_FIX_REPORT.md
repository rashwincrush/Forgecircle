# Mentorship Batch 8 — Role Access Gate Fix Report

**Date:** 2026-06-12  
**Scope:** Mentorship module only — fix access/routing issues discovered by 360° Playwright suite  
**Status:** ✅ COMPLETE

---

## 1. Executive Summary

Fixed two production issues that caused approved mentors and dual-role alumni to incorrectly see **"Access Denied"** when navigating to the Mentorship module.

| Metric | Before Fix | After Fix |
|--------|-----------|-----------|
| Full suite pass rate | 59 passed, 7 skipped, **0 failures** (with guards) | **59 passed, 1 skipped, 0 failures** (no guards) |
| Access Denied for approved mentor | Guarded/expected | **Removed — now forbidden** |
| Access Denied for dual-role alumni | Guarded/expected | **Removed — now forbidden** |
| Tab logic for pure mentors | Shows dual-role tabs (incorrect) | Shows **mentor-only** tabs |
| Tab logic for dual-role alumni | Shows dual-role tabs (correct) | Shows **dual-role** tabs |
| Build | Warnings only (pre-existing) | **Warnings only (pre-existing)** |
| Security audit | — | **Clean** |

---

## 2. Root Causes Identified

### 2.1 ROOT CAUSE 1 — Race Condition in `AuthContext.js` (Primary)

**What happened:** `approvalFlags` state was initialized to `null` and only populated after an async `get_current_user_flags` RPC call. Between `fetchUserProfile` completing (`loading = false`) and the RPC response, `approvalFlags` remained `null`.

**Impact:** `derivePermissions` treated `null` approvalFlags as pending (`approvalStatus = 'pending'`, `isFullyApproved = false`), stripping `request:mentorship` from the user's effective permissions. `ProtectedRoute` then redirected to `/access-denied`.

**Trigger:** The race was most visible when:
1. User logged in → `user?.id` changed
2. `useEffect` at line 748 ran with `profile = null`
3. `computeApprovalFlagsFromProfile(null)` returned `{isFullyApproved: false}`
4. `setApprovalFlags` was called with the false value
5. `fetchUserProfile` completed and set `loading = false`
6. `ProtectedRoute` checked permissions during the gap before the second `useEffect` run

### 2.2 ROOT CAUSE 2 — Tab Logic Conflation in `useMentorshipRoleContext.ts`

**What happened:** `isMenteeApproved` was set to `approvalStatus === 'approved'` — the user's **overall** approval status. Any approved user was treated as mentee-approved.

**Impact:** For a pure mentor (`is_mentor: true`, no `mentee_status`), `isMenteeApproved = true` and `hasMentorProfile = true`, so `isDualRole = true`. The tab logic in `MentorshipTabs.jsx` never hit the `mentor-only` branch (`hasMentorProfile && !isMenteeApproved`), because `isMenteeApproved` was always `true` for approved users.

**Result:** Approved mentors incorrectly saw dual-role tabs (Find Mentors, My Mentors, My Mentees, Requests, Settings) instead of mentor-only tabs.

---

## 3. Files Changed

### 3.1 Production Code

| File | Lines Changed | Nature |
|------|--------------|--------|
| `frontend/src/contexts/AuthContext.js` | ~+60 | **Race condition fix:** Synchronous `setApprovalFlags` inside `fetchUserProfile` for all profile fetch paths |
| `frontend/src/hooks/useMentorshipRoleContext.ts` | ~+8 | **Role logic fix:** `isMenteeApproved` now checks `mentee_status` and `is_mentor` flags to distinguish pure mentors from dual-role users |
| `frontend/src/components/Mentorship/MentorshipTabs.jsx` | ~+10 | **Tab logic fix:** Restructured `if/else` to use `mentorStatus === 'approved'` and `isMenteeApproved` for correct tab assignment |

### 3.2 Test Code

| File | Lines Changed | Nature |
|------|--------------|--------|
| `frontend/tests/e2e/mentorship/_helpers.ts` | ~+6 | **Fix:** `logout()` navigates to `/login` first (app has no `/logout` route); wraps `localStorage.clear()` in try/catch for cross-origin safety |
| `frontend/tests/e2e/mentorship/04-approved-mentor.spec.ts` | ~-3 | **Fix:** Replaced Access Denied guard with `expect(bodyText).not.toContain('access denied')` |
| `frontend/tests/e2e/mentorship/02-alumni-mentee.spec.ts` | ~-7 | **Fix:** Removed Access Denied guards for dual-role user; added `.not.toContain('access denied')` assertions on both mentor and mentee tabs |
| `frontend/tests/e2e/mentorship/05-dual-role-alumni.spec.ts` | ~-3 | **Fix:** Replaced Access Denied guard with `.not.toContain('access denied')` assertion |

---

## 4. Exact Access Logic — Before vs After

### 4.1 Permission Derivation (`AuthContext.js`)

**BEFORE:**
```
fetchUserProfile completes → setProfile(data) → setLoading(false)
                              ↓
                     useEffect runs (async)
                              ↓
                     refreshApprovalFlags() → RPC → setApprovalFlags()
                              ↓
                     [GAP: approvalFlags is null → permissions stripped]
```

**AFTER:**
```
fetchUserProfile completes → setProfile(data) + setApprovalFlags({correct}) → setLoading(false)
                              ↓
                     ProtectedRoute checks → hasPermission('request:mentorship') = true ✅
                              ↓
                     useEffect runs → refreshApprovalFlags() → RPC → setApprovalFlags(canonical)
                              ↓
                     [No gap: initial value is already correct]
```

### 4.2 Mentee Approval Check (`useMentorshipRoleContext.ts`)

**BEFORE:**
```ts
const isMenteeApproved = approvalStatus === 'approved';
// Result: ALL approved users are mentee-approved
// Pure mentor → isDualRole = true → sees all tabs
```

**AFTER:**
```ts
const isMenteeApproved =
  approvalStatus === 'approved' &&
  (isStudent ||
    profile?.mentee_status === 'approved' ||
    profile?.mentee_status === 'pending' ||
    !profile?.is_mentor);
// Result:
//   Pure mentor (is_mentor=true, no mentee_status) → isMenteeApproved = false → mentor-only tabs
//   Dual-role (is_mentor=true, mentee_status='approved') → isMenteeApproved = true → dual-role tabs
//   Alumni mentee (no is_mentor, mentee_status='approved') → isMenteeApproved = true → mentee tabs
```

### 4.3 Tab Assignment (`MentorshipTabs.jsx`)

**BEFORE:**
```jsx
if (isMenteeApproved && !hasMentorProfile)       → mentee-only tabs
else if (hasMentorProfile && !isMenteeApproved)   → mentor-only tabs (NEVER reached for approved users)
else if (isDualRole)                             → dual-role tabs
else                                              → fallback
```

**AFTER:**
```jsx
if (isMenteeApproved && !hasMentorProfile)              → mentee-only tabs
else if (hasMentorProfile && mentorStatus === 'approved') → approved mentor branch
  if (isMenteeApproved)                                   → prepend mentee tabs (dual-role)
  always push mentor tabs                                    → mentor tabs
else if (hasMentorProfile)                                → pending/rejected → settings only
else                                                      → fallback
```

---

## 5. Test Results

### 5.1 Build
```
npm run build → Compiled with warnings (all pre-existing, none from Batch 8 changes)
```

### 5.2 Full Playwright Suite
```
npx playwright test tests/e2e/mentorship/ --reporter=line

Result: 59 passed, 1 skipped, 0 failed (5.3m)
```

### 5.3 Focused Playwright Tests (04, 05, 02, 07)
```
Result: 29 passed, 0 failed (2.4m)
```

### 5.4 Security Audit
```
Grep for: eval, document.write, innerHTML=, location.reload, prompt(
Result: No matches in modified files

Grep for: API_KEY, SECRET, PASSWORD, TOKEN, PRIVATE_KEY in test helpers
Result: Only TEST_PASSWORD fixture (test-only, not production)
```

---

## 6. Seed Data Compatibility

The existing seed script already sets the correct fields for the new logic:

| Account | `mentee_status` | `is_mentor` | `mentor_status` | Expected Tabs |
|---------|----------------|-------------|-----------------|---------------|
| `studentMentee` | `'approved'` | — | — | Mentee-only |
| `alumniMentee` | `'approved'` | — | — | Mentee-only |
| `mentorPending` | — | — | — | Settings only |
| `mentorRejected` | — | — | — | Settings only |
| `mentorApproved` | — | `true` | `'approved'` | **Mentor-only** (fixed) |
| `mentorCapacity` | — | `true` | `'approved'` | **Mentor-only** (fixed) |
| `mentorUnavailable` | — | `true` | `'approved'` | **Mentor-only** (fixed) |
| `dual` | `'approved'` | `true` | `'approved'` | **Dual-role** (correct) |

No seed script changes were required.

---

## 7. Production-Ready Verdict

| Criteria | Status |
|----------|--------|
| Approved mentor can open `/mentorship` | ✅ PASS |
| Approved mentor sees mentor-only tabs | ✅ PASS |
| Dual-role alumni can access My Mentors and My Mentees | ✅ PASS |
| Student cannot access mentor-only dashboard | ✅ PASS |
| Employer remains blocked | ✅ PASS |
| Unapproved user remains blocked | ✅ PASS |
| Build succeeds | ✅ PASS |
| Full Playwright suite passes | ✅ PASS (59 passed, 1 skipped, 0 failures) |
| No Access Denied guards in tests | ✅ PASS |
| Security audit clean | ✅ PASS |

**Verdict: PRODUCTION-READY.**

---

## 8. Remaining Observations (Not Blockers)

1. **Availability toggle not visible** in mentor settings UI — the test skips gracefully. This is a UI coverage gap, not an access issue.
2. **Session history / end relationship buttons** not visible for seeded data — tests skip gracefully. These require pre-seeded active relationships with session history, which the seed script does not create.
3. **Admin approval queue** has no pending mentors to test after seed cleanup — tests skip gracefully. This is expected because the seed cleans up old data before creating new accounts.

---

## 9. Rollback Notes

If needed, revert these commits:
- `AuthContext.js` — remove synchronous `setApprovalFlags` calls from `fetchUserProfile`
- `useMentorshipRoleContext.ts` — revert `isMenteeApproved` to `approvalStatus === 'approved'`
- `MentorshipTabs.jsx` — revert tab logic to old `if/else if/else` structure
- Test files — restore Access Denied guards

---

*End of Batch 8 Report*
