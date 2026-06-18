# P1_ADMIN_ANALYTICS_INTEGRITY_REPORT.md

**Generated:** 2026-06-17
**Branch:** `fados-role-workflow-closure-2026-06-17`
**Scope:** P1-B — Admin Analytics Integrity
**Status:** VERIFIED — Admin analytics use real data, previous finding corrected

---

## 1. Discovery

### 1.1 Components Inspected

| Component | Data Source | Classification |
|-----------|-------------|----------------|
| `AdminDashboard.js` | `get_admin_dashboard_metrics` RPC + direct DB queries | REAL_QUERY |
| `AdminNarrativeCard.jsx` | Direct DB count queries + optional AI narrative edge function | REAL_QUERY |
| `HealthDashboard.jsx` | `useHealthCheck` hook (DB ping) | REAL_QUERY |
| `DataVerificationDashboard.jsx` | Direct DB queries | REAL_QUERY |

### 1.2 AdminDashboard.js Metrics Breakdown

| Metric | Source | Real? |
|--------|--------|-------|
| Total Alumni | `get_admin_dashboard_metrics` → `total_alumni` | YES |
| Pending Users | `get_admin_dashboard_metrics` → `pending_user_approvals` | YES |
| Active Mentorships | `get_admin_dashboard_metrics` → `active_mentorships` | YES |
| Jobs This Month | `get_admin_dashboard_metrics` → `jobs_posted_this_month` | YES |
| Pending Job Approvals | `get_admin_dashboard_metrics` → `pending_job_approvals` | YES |
| New Alumni This Week | `get_admin_dashboard_metrics` → `new_alumni_this_week` | YES |
| Role Counts | `useRoleCounts` hook → `get_role_counts_for_user` RPC | YES |
| Pending Users List | Direct `profiles` table query | YES |
| Pending Jobs List | Direct `jobs` table query | YES |
| Pending Events List | Direct `events` table query | YES |
| Recent Activity | Direct `admin_actions` table query | YES |
| Registration Chart | `get_admin_registration_chart` RPC | YES |

### 1.3 AdminNarrativeCard.jsx Metrics Breakdown

| Metric | Source | Real? |
|--------|--------|-------|
| Alumni Count | `profiles` count query | YES |
| Student Count | `profiles` count query | YES |
| Pending Users | `profiles` count query | YES |
| Pending Jobs | `jobs` count query | YES |
| Events This Month | `events` count query | YES |
| New This Week | `profiles` count query | YES |
| AI Narrative | `admin-narrative` edge function (optional) | REAL (AI-generated from real stats) |

### 1.4 HealthDashboard.jsx

| Metric | Source | Real? |
|--------|--------|-------|
| DB Status | `supabase.from('profiles').select('id').limit(1)` | YES |
| DB Latency | Measured round-trip time | YES |
| Last Checked | `new Date().toISOString()` | YES |

---

## 2. Previous Finding Corrected

The `ROLE_AWARE_UI_UX_AUDIT.md` (Discovery Phase 4) stated:

> `AdminDashboard.js` | Analytics cards with real metrics | Mock data / hardcoded "—" | MEDIUM

**This finding was incorrect.** The current code shows:
- `metricsLoading ? '…'` — ellipsis during loading (correct UX)
- Once loaded, all metrics come from real DB queries or RPCs
- The `get_admin_dashboard_metrics` RPC was updated on 2026-06-15 to return keys matching frontend expectations (`total_alumni`, `pending_user_approvals`, etc.)
- No hardcoded "—" values exist in the current codebase

---

## 3. Edge Cases Verified

| Scenario | Behavior | Status |
|----------|----------|--------|
| DB empty / no data | Shows `0` or "No pending jobs" | CORRECT |
| RPC fails | Falls back to `useRoleCounts` for alumni count; shows `0` for others | CORRECT |
| Unauthorized access | RPC returns 42501 permission denied | CORRECT |
| Loading state | Shows `…` (ellipsis) | CORRECT |
| AI narrative fails | Falls back to static greeting | CORRECT |

---

## 4. No Code Changes Required

The admin analytics components already use real data sources. No fix was needed.

---

## 5. ClaimSafety Verdict

| Claim | Before | After |
|-------|--------|-------|
| "Admin analytics show mock data" | CONTRADICTED (incorrect finding) | CORRECTED — all metrics are real |
| "Admin dashboard uses real DB data" | NOT CLAIMED | SUSTAINED |

**Verdict:** Admin analytics integrity verified. All metrics query real database tables via RPCs and direct queries. Loading states are correct UX. No deceptive data.
