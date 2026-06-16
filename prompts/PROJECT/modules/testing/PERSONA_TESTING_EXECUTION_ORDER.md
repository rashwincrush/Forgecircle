# Persona Testing Execution Order

**Generated:** 2026-06-09  
**Branch:** `test/aggressive-persona-page-audit-20260609`  
**Mode:** Discovery / Planning — no code changes.

---

## Canonical Order

| Step | Persona | Purpose |
|------|---------|---------|
| 0 | **Safety / Test-Bed Preflight** | Confirm repo, branch, env safety, route map, and blocker inventory. |
| 1 | **Super Admin / Admin Setup-Control Pass** | Document admin routes, user approval requirements, and mock-data needs. Do NOT perform final Admin UAT yet. |
| 2 | **Unauthenticated Visitor** | Test public routes, landing pages, login/register flows, and unauthorized access attempts. |
| 3 | **Pending User** | Test what a newly registered, not-yet-approved user can see and do (read-only gating). |
| 4 | **Rejected User** | Test rejection banner, route lockdown, and whether rejected users can access any protected surfaces. |
| 5 | **Student** | Test approved student experience: dashboard, directory (view-only), jobs (apply), events, groups, mentorship request. |
| 6 | **Alumni** | Test approved alumni experience: full student capabilities + mentorship (become mentor), job posting (if allowed), directory visibility. |
| 7 | **Employer** | Test approved employer experience: dashboard, job posting, application management, company profile, messaging. Verify employer is blocked from `/directory`, `/groups`, `/mentorship`. |
| 8 | **Mentor** | Test approved mentor experience: mentor profile, availability, mentee requests, chat. Mentor is typically an approved alumni with mentor flag. |
| 9 | **Admin Final UAT** | Test full admin console after user-generated data exists. Verify admin can view, moderate, and manage content created by prior personas. |
| 10 | **Super Admin Final UAT** | Test super-admin-exclusive routes (`/admin/feedback`) and advanced controls. Verify no privilege escalation from Admin. |
| 11 | **Cross-Role RLS / Security Regression** | Attempt boundary violations: rejected user accessing jobs, pending user posting jobs, employer accessing mentorship, non-admin accessing admin routes, etc. |

---

## Why This Order?

### 1. Super Admin should NOT be tested first as final UAT

Testing Super Admin first hides permission issues because Super Admin has `access:all` and bypasses most gating. If the lowest-permission personas fail, testing Super Admin first would give a false sense of security. Super Admin final UAT belongs near the end when the platform is already known to work for normal users.

### 2. Lowest-permission states must be tested before approved users

- **Unauthenticated Visitor** establishes the baseline: what is public vs. what requires auth.
- **Pending User** tests the approval gate: can they see too much? Can they perform mutations?
- **Rejected User** tests the lockdown: are all routes properly revoked?

If these three fail, approved-user personas will have contaminated assumptions.

### 3. Admin final UAT should happen after user-generated data exists

Admin dashboards (`/admin/users`, `/admin/analytics`, `/admin/verify`, `/admin/mentor-approvals`) are empty or meaningless without prior user activity. Testing Admin after Students, Alumni, Employers, and Mentors ensures there is real data to moderate, approve, and analyze.

### 4. Super Admin final UAT should happen near the end

Super Admin has the broadest surface area. Testing it last ensures:
- All lower-level permissions are already verified.
- There is data to view in feedback reports, activity logs, and analytics.
- Any privilege-escalation bugs found in step 11 can be re-tested under Super Admin to confirm expected behavior.

### 5. Cross-role regression is the final gate

Step 11 intentionally attempts forbidden actions across boundaries. It should only run after all legitimate personas have been validated, so the tester knows exactly what "correct" behavior looks like before probing edge cases.

---

## Persona-to-Role Mapping

| Persona | Expected `profile.role` | Expected `approval_status` | Special Flags |
|---------|--------------------------|----------------------------|---------------|
| Unauthenticated Visitor | — | — | No session |
| Pending User | any (`student`, `alumni`, `employer`) | `pending` | Session exists |
| Rejected User | any (`student`, `alumni`, `employer`) | `rejected` | Session exists; auto-redirect to `/rejection` |
| Student | `student` | `approved` | — |
| Alumni | `alumni` | `approved` | — |
| Employer | `employer` | `approved` | — |
| Mentor | `alumni` | `approved` | Mentor profile approved / `is_mentor` |
| Admin | `admin` | `approved` | `isAdminLike = true` |
| Super Admin | `super_admin` | `approved` | `isAdminLike = true` |

---

## Expected Route Visibility Matrix (High Level)

| Route Area | Unauth | Pending | Rejected | Student | Alumni | Employer | Mentor | Admin | Super Admin |
|------------|--------|---------|----------|---------|--------|----------|--------|-------|-------------|
| `/`, `/home`, `/login`, `/register`, `/pricing` | ✅ | ✅ | ✅* | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/dashboard` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/directory` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| `/events` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/jobs` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/jobs/post` | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/mentorship` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ (redirect) | ✅ | ✅ | ✅ |
| `/groups` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ (redirect) | ✅ | ✅ | ✅ |
| `/messages` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/news` | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/profile` | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/admin/*` | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| `/admin/feedback` | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |

\* Rejected users can access `/rejection` and public pages, but all protected routes redirect to `/rejection` or `/login`.  
(ro) = read-only / restricted permissions per `derivePermissions`.

---

## Step 0 & 1 Completion Criteria

Before advancing to Step 2 (Unauthenticated Visitor), the following must be true:

- [x] Repo path confirmed
- [x] Branch `test/aggressive-persona-page-audit-20260609` created and active
- [x] Git status clean
- [x] No `.env` secrets tracked
- [x] `docs/testing/personas/00_TEST_BED_PREFLIGHT.md` created
- [x] `docs/testing/personas/01_ADMIN_SETUP_CONTROL.md` created
- [x] `docs/testing/PERSONA_TESTING_EXECUTION_ORDER.md` created
- [ ] Static checks run (if available and non-destructive)
- [ ] Markdown files committed to branch

---

## Sign-Off

**Execution Order Status:** `Documented`  
**Ready for Prompt 1 (Unauthenticated Visitor UAT):** `YES — after commit`

---

*Persona 1 Prompt: @DebugDeep + @QAEngineer — Execute Unauthenticated Visitor UAT. Test all public routes, register flow surfaces, and unauthorized redirects. Do not create accounts yet unless required for the test.*
