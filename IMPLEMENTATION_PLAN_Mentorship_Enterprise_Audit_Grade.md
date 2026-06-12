# Implementation Plan: Super Admin Mentorship Module — Enterprise/Audit-Grade

**Status:** Discovery Complete | Awaiting Approval Before Coding  
**Scope:** ONLY mentorship lifecycle completion. No unrelated features.  
**Author:** @Council: @DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager

---

## 1. Discovery Summary

### 1.1 What Already Works (Foundation is Solid)

| Layer | What's Working |
|-------|---------------|
| **Backend RPCs** | `mentorship_request_create`, `mentorship_request_respond_v2`, `mentorship_request_cancel`, `mentorship_relationship_end`, `mentorship_open_chat`, `schedule_mentorship_video_session`, `update_mentorship_meeting_link`, `admin_update_mentor_status`, `admin_update_mentee_status` |
| **RLS** | All 13 mentorship tables have RLS enabled. Admin bypass via `is_site_admin()` or explicit admin policies. |
| **Notifications** | Full trigger pipeline: mentor new request, mentee response, admin new mentor, relationship status changes, capacity full. |
| **Audit Infrastructure** | `activity_events` (canonical mutation log), `admin_actions` (admin-specific), `user_activity_logs` (browsing), `v_activity_log_admin` (consolidated admin view), `get_activity_logs()` RPC with filtering. |
| **Triggers** | Auto-create relationship on accept, auto-create DM thread, auto-log activity, auto-send notifications, capacity enforcement, student-mentor block. |
| **Schema** | 13 tables, 6 views, 2 enums, 40+ indexes, 30+ triggers, 52+ RLS policies, proper FKs and CHECK constraints. |
| **Frontend Core** | Mentor approval/rejection (MentorsTab.jsx, AdminMentorApprovals.js), all-request visibility (MentorshipRequestsDashboard.js), accept/reject/cancel (RequestsPanel.jsx, MentorshipRequestCard.jsx), scheduling (SessionScheduler.js, ScheduleSession.jsx), messaging (useOpenMentorshipChat.js), calendar (MentorshipCalendar.jsx). |

### 1.2 Critical Security Issues Found (Must Fix First)

| # | Issue | Severity | Evidence |
|---|-------|----------|----------|
| S1 | `adminForceMentorUnavailable()` in `services/mentorship.js` and `.ts` does **direct `.update()` on `profiles` table** — bypasses RPC, no audit log | 🔴 CRITICAL | `services/mentorship.js:193-199`, `services/mentorship.ts:156-163` |
| S2 | `admin_update_mentee_status` in **schema.sql** still uses wrong JWT claim path (`jwt->>'role'` instead of `jwt->'app_metadata'->>'role'`). Migration `20260610_fix_jwt_role_claim_path.sql` exists but may not be applied to local DB. | 🔴 CRITICAL | `schema.sql:2769-2800` vs `20260610_fix_jwt_role_claim_path.sql:186-224` |
| S3 | `admin_update_mentor_status` in **schema.sql** has same JWT claim path bug. | 🔴 CRITICAL | `schema.sql:2803-2847` |
| S4 | `is_site_admin()` in **schema.sql** missing `SECURITY DEFINER`. Causes it to return FALSE when called from SECURITY DEFINER functions running as postgres. | 🔴 CRITICAL | `schema.sql:13316-13324` vs `20260610_fix_is_site_admin_security_definer.sql` |
| S5 | `MentorSettings.js` has multiple direct `.update()` / `.insert()` calls on `mentor_profiles`, `mentorship_sessions`, `mentorship_messages`, `mentorship_programs`. | 🟡 MEDIUM | `MentorSettings.js:92-103, 139-145, 179-186, 219-223` |
| S6 | `checkSchedulingConflicts()` does direct `.from('mentorship_requests').select()` instead of RPC. | 🟡 MEDIUM | `mentorshipApi.js:131-141` |

### 1.3 True Gaps vs Nice-to-Haves

| # | Gap | Type | Impact |
|---|-----|------|--------|
| G1 | Admin request view does not render `message`/`goals` (fetched but hidden) | 🔴 Blocker | Admin cannot evaluate why a mentee wants mentorship |
| G2 | No mentorship-specific status history/audit trail | 🔴 Blocker | Cannot trace who changed what when |
| G3 | No admin mentor detail view (click into mentor) | 🟡 Gap | Admin sees list only, cannot inspect full profile |
| G4 | No admin relationship override (cancel request, end relationship, assign) | 🟡 Gap | Cannot resolve stuck cases administratively |
| G5 | No mentorship analytics dashboard beyond single count | 🟡 Gap | No visibility into acceptance rates, response time, utilization |
| G6 | No stuck request detector | 🟡 Gap | Manual scanning for old pending requests |
| G7 | No bulk mentor operations | 🟡 Gap | One-by-one approval is slow |
| G8 | `mentor_availability` table exists but ZERO UI | 🟡 Gap | Mentors only have checkbox toggle, no time slots |
| G9 | No admin calendar/session oversight view | 🟡 Gap | Admin cannot see all scheduled sessions |
| G10 | `mentorship_appointments` table exists but ZERO UI | 🟢 Nice-to-have | Infrastructure ready but not blocking |

---

## 2. Proposed Implementation Plan (Phased)

The plan is organized into **3 phases** so we can deliver incrementally and verify at each gate.

---

### Phase 1: Security Hardening + Admin Request Detail
**Theme:** Fix critical security issues and the most impactful UI gap.  
**Estimated Files Touched:** 6 | **New Files:** 2 | **New Migrations:** 1

#### 1.1 Fix Critical Security Issues

| Item | Action | Files |
|------|--------|-------|
| S1 | Replace `adminForceMentorUnavailable()` direct `.update()` with RPC call to `admin_update_mentor_status` + add audit log | `services/mentorship.js`, `services/mentorship.ts`, `MentorsTab.jsx` |
| S2-S4 | Create a new migration that patches `admin_update_mentee_status`, `admin_update_mentor_status`, and `is_site_admin()` if the 20260610 fixes are not yet in schema.sql | New migration: `20260611_fix_mentorship_admin_security.sql` |
| S5 | Audit `MentorSettings.js` direct writes — document but do not fix in this scope (not admin mentorship lifecycle) | Document only |
| S6 | Replace `checkSchedulingConflicts()` direct query with RPC or leave documented | Document only |

#### 1.2 Admin Request Detail — Show Message/Goals

| Item | Action | Files |
|------|--------|-------|
| G1 | Add expandable request detail to `MentorshipRequestsDashboard.js` showing `message`, `goals`, `responded_at`, `responded_by` (if available), scheduled time, meeting link status | `MentorshipRequestsDashboard.js` |
| G1 | Add `RequestDetailModal.jsx` or inline expandable card with all request fields | New: `components/Mentorship/modals/RequestDetailModal.jsx` |

#### 1.3 Mentorship-Specific Audit Trail

| Item | Action | Files |
|------|--------|-------|
| G2 | Create `mentorship_audit_log` table with strict RLS (admin-only select, system insert only) | New migration |
| G2 | Create RPC `log_mentorship_admin_action(p_entity_type, p_entity_id, p_action, p_old_status, p_new_status, p_reason, p_metadata)` | New migration |
| G2 | Add trigger/function to auto-log mentorship_requests and mentorship_relationships status changes to `mentorship_audit_log` | New migration |
| G2 | Wire admin actions (approve mentor, reject mentor, force unavailable, accept/reject request, cancel request, end relationship) to call `log_mentorship_admin_action` | `services/`, `MentorsTab.jsx`, `MentorshipRequestsDashboard.js` |

**Phase 1 Acceptance Gate:**
- [ ] `adminForceMentorUnavailable` uses RPC, not direct update
- [ ] Admin can see request `message` and `goals`
- [ ] `mentorship_audit_log` table exists with RLS
- [ ] Every admin mentorship action writes to audit log
- [ ] Build passes
- [ ] `npm test` (existing tests) pass
- [ ] No direct `.update()` on `profiles` from admin mentorship paths

---

### Phase 2: Admin Detail View + Relationship Override + Analytics
**Theme:** Give Super Admin full control and visibility.  
**Estimated Files Touched:** 10 | **New Files:** 6 | **New Migrations:** 2

#### 2.1 Admin Mentor Detail View

| Item | Action | Files |
|------|--------|-------|
| G3 | Create `MentorDetailModal.jsx` — full mentor profile from `v_mentors_public` + `mentors` joined with `profiles` | New: `components/Mentorship/modals/MentorDetailModal.jsx` |
| G3 | Show: name, email, role, approval status, availability, expertise, capacity, current mentees/max, location, company/title, bio/statement, experience years, profile completeness flags | |
| G3 | Show related tabs: Requests, Active Relationships, Past Relationships, Sessions, Feedback, Audit Timeline | |
| G3 | Wire into `MentorsTab.jsx` — click mentor row opens modal | `MentorsTab.jsx` |

#### 2.2 Admin Request/Relationship Override

| Item | Action | Files |
|------|--------|-------|
| G4 | Add "Cancel Request" button in admin request view with mandatory reason dialog | `MentorshipRequestsDashboard.js` |
| G4 | Add "End Relationship" button in admin request view (for accepted requests) with mandatory reason dialog | `MentorshipRequestsDashboard.js` |
| G4 | Create `admin_mentorship_request_cancel(p_request_id, p_reason)` RPC — only admin can call | New migration |
| G4 | Create `admin_mentorship_relationship_end(p_relationship_id, p_reason)` RPC — only admin can call | New migration |
| G4 | Both RPCs must: check admin role, validate target exists, update status, write to `mentorship_audit_log`, send notification | |

#### 2.3 Mentorship Analytics Dashboard

| Item | Action | Files |
|------|--------|-------|
| G5 | Create `get_mentorship_analytics()` RPC returning: total/pending/approved/rejected mentors, total/pending/accepted/rejected/cancelled requests, active/completed/terminated relationships, avg response time, acceptance rate, mentor utilization %, mentors at capacity, top requested mentors, stale pending requests | New migration |
| G5 | Create `MentorshipAnalyticsPanel.jsx` — admin-only analytics component with cards, charts (using simple bar/line charts or just metric cards), filters | New: `components/Mentorship/panels/MentorshipAnalyticsPanel.jsx` |
| G5 | Wire into `AdminSettings.js` or create new `/admin/mentorship-analytics` route | |

#### 2.4 Stuck Request Detector

| Item | Action | Files |
|------|--------|-------|
| G6 | Add "stale_threshold_days" config to `feature_flags` or use hardcoded 7 days | |
| G6 | Create `get_stale_mentorship_requests(p_threshold_days)` RPC | New migration |
| G6 | Add "Stuck Requests" section to admin view with count badge and filtered list | `MentorshipRequestsDashboard.js` or new component |
| G6 | Allow admin to reject/cancel stuck requests with reason | |

**Phase 2 Acceptance Gate:**
- [ ] Admin can click any mentor to see full detail modal
- [ ] Admin can cancel any request with mandatory reason
- [ ] Admin can end any relationship with mandatory reason
- [ ] Admin can see mentorship analytics dashboard
- [ ] Admin can see stuck request count and list
- [ ] All override actions write to `mentorship_audit_log`
- [ ] Build passes, tests pass

---

### Phase 3: Bulk Operations + Admin Calendar + Availability Slots
**Theme:** Scale and oversight.  
**Estimated Files Touched:** 8 | **New Files:** 5 | **New Migrations:** 2

#### 3.1 Bulk Mentor Operations

| Item | Action | Files |
|------|--------|-------|
| G7 | Add checkbox selection to `MentorsTab.jsx` rows | `MentorsTab.jsx` |
| G7 | Add bulk action bar: "Approve Selected", "Reject Selected", "Force Unavailable", "Export Selected" | |
| G7 | Bulk approve/reject requires reason dialog | |
| G7 | Create `admin_bulk_update_mentor_status(p_user_ids text[], p_status text, p_reason text)` RPC | New migration |
| G7 | Wire CSV export for selected/all filtered mentors | `MentorsTab.jsx` |

#### 3.2 Admin Mentorship Calendar / Session Oversight

| Item | Action | Files |
|------|--------|-------|
| G9 | Create `AdminMentorshipCalendar.jsx` — list/calendar view of ALL scheduled sessions | New: `components/Mentorship/AdminMentorshipCalendar.jsx` |
| G9 | Filters: date range, mentor, mentee, status, scheduled/unscheduled, upcoming/past | |
| G9 | Show: mentor name, mentee name, scheduled time, meeting link status, relationship status, session status | |
| G9 | Allow admin to reschedule/cancel sessions with reason (via existing RPCs or new admin wrappers) | |
| G9 | Wire into admin navigation | `AdminSettings.js` or sidebar |

#### 3.3 Availability Slot Management

| Item | Action | Files |
|------|--------|-------|
| G8 | Create `mentor_availability` is already in schema. Add UI for mentor to manage own slots. | New: `components/Mentorship/MentorAvailabilityManager.jsx` |
| G8 | Mentor: add/edit/delete time slots (date, start_time, end_time) with overlap validation | |
| G8 | Admin: view all mentor slots, edit with reason, disable/enable slots | |
| G8 | Create `admin_update_mentor_availability(p_availability_id, p_is_active, p_reason)` RPC | New migration |
| G8 | RLS: mentor self-manage, admin override | Already exists in schema |

#### 3.4 Export and Reporting

| Item | Action | Files |
|------|--------|-------|
| J | Add CSV export for: mentors, requests, relationships, sessions, stuck requests, audit history | Various components |
| J | Export respects admin-only access | |

**Phase 3 Acceptance Gate:**
- [ ] Bulk approve/reject/unavailable works with reason
- [ ] Admin can see all scheduled sessions in calendar/list view
- [ ] Mentor can manage own availability slots
- [ ] Admin can view/edit mentor availability
- [ ] CSV exports work for all admin views
- [ ] Build passes, tests pass

---

## 3. New Migrations Summary

| Migration | Phase | Purpose |
|-----------|-------|---------|
| `20260611_fix_mentorship_admin_security.sql` | 1 | Patch `admin_update_mentee_status`, `admin_update_mentor_status`, `is_site_admin()` JWT claim paths if not already applied |
| `20260611_create_mentorship_audit_log.sql` | 1 | Create `mentorship_audit_log` table, RLS, triggers |
| `20260611_add_admin_mentorship_override_rpc.sql` | 2 | `admin_mentorship_request_cancel`, `admin_mentorship_relationship_end` |
| `20260611_add_mentorship_analytics_rpc.sql` | 2 | `get_mentorship_analytics()`, `get_stale_mentorship_requests()` |
| `20260611_add_bulk_mentor_status_rpc.sql` | 3 | `admin_bulk_update_mentor_status()` |
| `20260611_add_admin_availability_rpc.sql` | 3 | `admin_update_mentor_availability()` |

---

## 4. New Frontend Files Summary

| File | Phase | Purpose |
|------|-------|---------|
| `components/Mentorship/modals/RequestDetailModal.jsx` | 1 | Show full request detail including message, goals, history |
| `components/Mentorship/modals/MentorDetailModal.jsx` | 2 | Show full mentor profile with tabs |
| `components/Mentorship/panels/MentorshipAnalyticsPanel.jsx` | 2 | Admin analytics dashboard |
| `components/Mentorship/AdminMentorshipCalendar.jsx` | 3 | Admin session calendar/list view |
| `components/Mentorship/MentorAvailabilityManager.jsx` | 3 | Mentor availability slot manager |
| `components/Mentorship/modals/ReasonDialog.jsx` | 2 | Reusable "mandatory reason" dialog for admin actions |

---

## 5. Modified Frontend Files Summary

| File | Phase | Changes |
|------|-------|---------|
| `services/mentorship.js` | 1 | Replace `adminForceMentorUnavailable` direct update with RPC + audit |
| `services/mentorship.ts` | 1 | Same as above |
| `MentorsTab.jsx` | 1,2,3 | Add click-to-detail, bulk selection, bulk actions |
| `MentorshipRequestsDashboard.js` | 1,2 | Add request detail, cancel/end buttons, stuck request filter |
| `AdminSettings.js` | 2,3 | Add Mentorship Analytics tab if not present |
| `frontend/src/api/mentorshipApi.js` | 1,2 | Add new RPC wrappers |

---

## 6. Security / RLS Checklist for Every New Table

- [ ] RLS enabled
- [ ] SELECT policy: admin OR self OR relationship party
- [ ] INSERT policy: system (via trigger/function) OR admin with reason
- [ ] UPDATE policy: admin only (for audit logs, no user edits)
- [ ] DELETE policy: NONE (append-only audit)
- [ ] SECURITY DEFINER on all admin RPCs
- [ ] `search_path = 'public', 'pg_temp'` on all SECURITY DEFINER functions
- [ ] No direct `.update()` on sensitive tables from frontend
- [ ] All admin actions require reason and write to audit log

---

## 7. Test Plan

### 7.1 Unit / Integration Tests to Add

| Test | Phase |
|------|-------|
| Super Admin can see request message/goals | 1 |
| `adminForceMentorUnavailable` uses RPC, not direct update | 1 |
| `mentorship_audit_log` is written on admin action | 1 |
| Non-admin blocked from `admin_update_mentor_status` RPC | 1 |
| Super Admin can view mentor detail modal | 2 |
| Super Admin can cancel request with reason | 2 |
| Super Admin can end relationship with reason | 2 |
| Analytics RPC returns correct counts | 2 |
| Stale request detection returns only old pending requests | 2 |
| Bulk approve/reject works with multiple mentors | 3 |
| Bulk export includes only filtered/selected mentors | 3 |
| Admin calendar shows all sessions | 3 |
| Mentor can add/edit/delete availability slots | 3 |
| RLS prevents non-admin from reading audit logs | All |

### 7.2 Verification Commands

```bash
# Build
cd frontend && npm run build

# Lint
cd frontend && npm run lint

# Tests
cd frontend && npm test -- --watchAll=false --testPathPattern=mentorship

# Security: grep for direct sensitive updates
cd frontend && grep -rn "\.from('profiles')\.update" src/ --include="*.js" --include="*.jsx" --include="*.ts" --include="*.tsx"
cd frontend && grep -rn "\.from('mentorship_requests')\.update" src/ --include="*.js" --include="*.jsx" --include="*.ts" --include="*.tsx"
cd frontend && grep -rn "\.from('mentorship_relationships')\.update" src/ --include="*.js" --include="*.jsx" --include="*.ts" --include="*.tsx"
cd frontend && grep -rn "\.from('mentors')\.update" src/ --include="*.js" --include="*.jsx" --include="*.ts" --include="*.tsx"

# Secret scan
cd frontend && grep -rn "supabase_key\|service_role\|secret\|token" src/ --include="*.js" --include="*.jsx" -i | grep -v node_modules | grep -v ".env"
```

---

## 8. UAT Script by Persona

### Alumni Mentor Applicant
1. Register as mentor → profile pending
2. Receive notification when approved
3. Set availability (checkbox + time slots if Phase 3)
4. View incoming requests
5. Accept/reject requests
6. Schedule sessions

### Student/Mentee
1. Browse mentor directory
2. Send request with message + goals
3. Receive response notification
4. View accepted relationship
5. Open chat
6. View scheduled sessions

### Mentor
1. View availability toggle
2. Manage time slots (Phase 3)
3. View requests
4. Accept/reject with optional reason
5. Schedule sessions
6. Mark sessions complete

### Admin/Super Admin
1. View all mentors in MentorsTab
2. Click mentor → see full detail modal (Phase 2)
3. Approve/reject pending mentors
4. Bulk approve/reject (Phase 3)
5. View all requests in dashboard
6. Click request → see message/goals (Phase 1)
7. Cancel stuck request with reason (Phase 2)
8. End active relationship with reason (Phase 2)
9. View analytics dashboard (Phase 2)
10. View all sessions in calendar (Phase 3)
11. Export mentors/requests/sessions to CSV (Phase 3)
12. View mentor availability slots (Phase 3)

---

## 9. Production Readiness Gates

The module can ONLY be marked enterprise/audit-grade complete when ALL of the following pass:

| Gate | Status (Post-Implementation) |
|------|-------------------------------|
| Every Super Admin lifecycle operation has UI + secure backend + RLS + audit log | ⬜ |
| Every status transition has actor/reason/timestamp history | ⬜ |
| Every admin override requires reason and is logged | ⬜ |
| Analytics, stuck detection, bulk operations, detail pages, request details, session oversight exist | ⬜ |
| Build passes (`npm run build` exits 0) | ⬜ |
| Tests pass (`npm test` exits 0) | ⬜ |
| Security/RLS checks pass (no direct sensitive client writes) | ⬜ |
| Active DB migration state verified (JWT fix applied, RLS confirmed) | ⬜ |
| No secrets or unsafe direct client writes exist | ⬜ |
| Code review: no `SECURITY DEFINER` function missing `search_path` | ⬜ |

---

## 10. Estimated Scope

| Phase | Files Changed | New Files | New Migrations | Estimated Complexity |
|-------|--------------|-----------|----------------|---------------------|
| 1: Security + Request Detail + Audit | 6 | 2 | 1 | Medium |
| 2: Detail View + Override + Analytics | 10 | 4 | 2 | High |
| 3: Bulk + Calendar + Availability | 8 | 3 | 2 | High |
| **Total** | **~24** | **~9** | **~5** | **Very High** |

---

## 11. Decision Required

**Approver:** User  
**Question:** Which phases should be implemented?

- [ ] **Option A: Full Implementation** — All 3 phases (security hardening, detail view, override, analytics, bulk, calendar, availability). This is the complete enterprise/audit-grade target.
- [ ] **Option B: Phase 1 + 2 Only** — Security hardening + request detail + audit trail + detail view + override + analytics + stuck requests. Skip bulk operations, calendar, and availability slots.
- [ ] **Option C: Phase 1 Only** — Security hardening + request detail + audit trail. Fastest to production, addresses critical gaps and security issues.

**Please confirm your choice and any adjustments to scope before coding begins.**
