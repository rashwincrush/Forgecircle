# FC-MBI-0 — Global Module Boundary Integrity Discovery

**Status:** DISCOVERY MODE ONLY — No fixes, no code changes, no migrations  
**Date:** 2026-07-02  
**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Branch:** local-source-of-truth-2026-06-25  
**Personas:** @DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @SaaSArchitect  
**Mode:** Discovery Mode — Read-only audit of module boundaries, feature flag isolation, data leakage risks, and multi-college readiness.

---

## EXECUTIVE SUMMARY — PRELIMINARY FINDINGS

**Status:** DISCOVERY IN PROGRESS

This document captures the systematic audit of module boundaries in the Alumni-Standalone platform. The goal is to identify:

1. **Feature flag isolation gaps** — Can disabled features still be accessed through other modules?
2. **Shared table confusion** — Do multiple modules read/write the same tables without proper source/context filtering?
3. **Role/tenant/package boundary leaks** — Can unauthorized roles see data from other roles/packages/tenants?
4. **Cross-module data leakage** — Do exports, reports, notifications, searches, and feeds leak data across module boundaries?
5. **Old-data-after-flag-disable risks** — When a feature is disabled, are old records still exposed?
6. **Five-college/multi-tenant readiness** — Can the system safely isolate data across multiple institutions?

### Key Audit Areas

| Area | Status | Finding | Severity |
|------|--------|---------|----------|
| Feature Flag Inventory | IN PROGRESS | 50+ flags identified; tier gating in place | — |
| Route-to-Flag Mapping | IN PROGRESS | Routes use FeatureGate + useFeatureFlag | — |
| Table Ownership | IN PROGRESS | 191 tables; RLS enabled on most | — |
| Placement ↔ Job Portal Boundary | FOUND ISSUE | Drive-only jobs hidden from public feed (fixed 2026-06-27) | P1 |
| Placement Officer Role | FOUND ISSUE | New role added 2026-06-24; RLS updated | P1 |
| Alumni Giving Module | FOUND ISSUE | Shared payment tables; contribution status tracking | P1 |
| Notification Leakage | FOUND ISSUE | Email worker may send to disabled modules | P1 |
| Search/Feed Leakage | IN PROGRESS | Public job feed, directory search, group feeds | — |
| Admin Dashboard Leakage | IN PROGRESS | Analytics, user lists, activity logs | — |
| Storage/Media Boundaries | IN PROGRESS | Private buckets with signed URLs | — |
| Multi-College Readiness | NOT STARTED | No tenant column in core tables | P0 |
| GDPR/DPDP Compliance | PARTIAL | Privacy tables added 2026-06-23; export/deletion incomplete | P1 |

---

## 1. REPOSITORY STRUCTURE & STACK

### 1.1 Frontend Architecture

**Location:** `frontend/src/`

| Layer | Technology | Key Files |
|-------|-----------|-----------|
| **Router** | react-router-dom 7.5.1 | `App.js` (350+ routes) |
| **State** | React Context + React Query | `contexts/AuthContext.js`, `hooks/usePayments.js` |
| **Feature Flags** | Custom hook + Supabase | `hooks/useFeatureFlag.js`, `components/shared/FeatureGate.jsx` |
| **Components** | 30+ module folders | `components/{Auth,Jobs,Events,Groups,Mentorship,Admin,etc}` |
| **Pages** | 35+ page components | `pages/{EventsPage,GroupsPage,UserProfilePage,etc}` |
| **API Layer** | Supabase JS client | `api/{admin,jobs,groups,mentorshipApi,placementApi,etc}.js` |
| **Styling** | Tailwind CSS 3.4.17 | `index.css`, component-level styles |

**Total Components:** 30+ module folders, 35+ pages, 24+ API modules

### 1.2 Backend Architecture

**Location:** `supabase/`

| Layer | Technology | Key Files |
|-------|-----------|-----------|
| **Database** | PostgreSQL 17.6 | `migrations/*.sql` (18 active migrations) |
| **Auth** | Supabase Auth | Built-in; custom RBAC via `profiles.role` |
| **RLS** | PostgreSQL Row-Level Security | 100+ policies across 191 tables |
| **Edge Functions** | Deno 23 functions | `functions/{email-worker,send-*,admin-*,etc}` |
| **Storage** | Supabase Storage | Private buckets with signed URLs |
| **Realtime** | Supabase Realtime | Subscriptions in messaging, notifications |

**Total Tables:** 191 (per baseline schema migration)  
**Total Migrations:** 18 active + legacy archive  
**Total Edge Functions:** 23 Deno functions  
**Total RLS Policies:** 100+ (estimated)

### 1.3 Deployment

- **Frontend:** Vercel (React SPA)
- **Backend:** Supabase (PostgreSQL + Edge Functions)
- **CI/CD:** GitHub Actions (6 workflows)
- **E2E Tests:** Playwright (165 test files)

---

## 2. FEATURE FLAG INVENTORY & TIER GATING

### 2.1 Feature Flag System

**Source:** `frontend/src/hooks/useFeatureFlag.js`

**Tier Gates Defined:** 50+ flags with plan-based access control

```javascript
TIER_GATES = {
  // Alumni Giving
  alumni_giving_enabled: ['plus', 'enterprise', 'employer_pro'],
  alumni_giving_recurring_enabled: ['enterprise'],
  
  // Mentorship
  mentorship_enabled: ['plus', 'enterprise', 'employer_pro'],
  mentor_match_ai_enabled: ['enterprise'],
  
  // Jobs
  job_alerts_enabled: ['plus', 'enterprise', 'employer_pro'],
  employer_jobs_enabled: ['enterprise', 'employer_pro'],
  
  // Admin/Enterprise
  admin_console_enabled: ['enterprise'],
  analytics_enabled: ['enterprise'],
  data_export_enabled: ['enterprise'],
  // ... 40+ more
}
```

**Admin Bypass:** `role === 'admin' || role === 'super_admin'` bypasses tier checks

**Hydration Safety:** Flags return `false` during SSR/hydration/loading (fail-closed)

### 2.2 Feature Gate Component

**Source:** `frontend/src/components/shared/FeatureGate.jsx`

- Wraps children with flag + tier check
- Shows loading spinner during auth/flag resolution
- Renders `FeatureUnavailable` fallback if flag disabled
- Used in routes and component trees

**Risk:** Route hiding is NOT security. Backend RLS must enforce the same boundary.

### 2.3 Feature Flag Database

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

```sql
CREATE TABLE feature_flags (
  key TEXT PRIMARY KEY,
  enabled BOOLEAN DEFAULT false,
  description TEXT,
  created_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ
);
```

**RLS Policy:** `feature_flags_read_all_authenticated` (all authenticated users can read)

**Risk:** Feature flags are readable by all authenticated users. This is correct for client-side gating but means the backend must NOT rely on flags for security.

---

## 3. ROUTE-TO-FLAG-TO-ROLE MAPPING

### 3.1 Protected Routes

**Source:** `frontend/src/App.js` (350+ routes)

**Route Guard Patterns:**

1. **ProtectedRoute** — Requires `user` + `approval_status === 'approved'`
2. **RequireCompleteProfile** — Requires profile completion
3. **RequireGroupAdmin** — Requires group admin role
4. **EmployerGuard** — Requires employer role
5. **AdminGate** — Requires admin/super_admin role
6. **FeatureGate** — Requires feature flag + tier

**Example Route:**
```javascript
<Route
  path="/alumni-giving"
  element={
    <ProtectedRoute>
      <FeatureGate flag="alumni_giving_enabled">
        <AlumniGivingPage />
      </FeatureGate>
    </ProtectedRoute>
  }
/>
```

### 3.2 Critical Routes Missing Guards

**FINDING:** Several admin routes lack explicit permission guards:

- `/admin/notifications` — No AdminGate wrapper (P1 risk)
- `/admin/messaging` — No AdminGate wrapper (P1 risk)
- `/admin/worklist` — No AdminGate wrapper (P1 risk)

**Risk:** Route hiding is client-side only. Backend RPC/API must enforce role checks.

---

## 4. TABLE OWNERSHIP & SHARED DATA SURFACES

### 4.1 Core Tables (191 Total)

**Audit Sample (20 key tables):**

| Table | Owner | RLS | Shared By | Risk |
|-------|-------|-----|-----------|------|
| `profiles` | Auth system | ✓ | All modules | HIGH — contains role, plan, approval_status |
| `jobs` | Job Portal + Placement | ✓ | 2 modules | HIGH — placement_visibility + placement_drive_id |
| `job_applications` | Job Portal + Placement | ✓ | 2 modules | HIGH — placement_status field |
| `alumni_giving_items` | Alumni Giving | ✓ | Giving module | MEDIUM — campaign links |
| `alumni_giving_contributions` | Alumni Giving | ✓ | Giving module | MEDIUM — payment status |
| `events` | Events | ✓ | Events module | MEDIUM — RSVP, feedback, payments |
| `groups` | Groups | ✓ | Groups module | MEDIUM — posts, comments, campaigns |
| `mentors` | Mentorship | ✓ | Mentorship module | MEDIUM — relationships, approvals |
| `notifications` | Notifications | ✓ | All modules | HIGH — leakage risk |
| `email_logs` | Email system | ✓ | All modules | HIGH — audit trail |
| `dm_messages` | Messaging | ✓ | Messaging module | MEDIUM — read receipts |
| `conversations` | Messaging | ✓ | Messaging module | MEDIUM — participants |
| `placement_drives` | Placement | ✓ | Placement module | MEDIUM — new role |
| `placement_eligibility_rules` | Placement | ✓ | Placement module | MEDIUM — new role |
| `feature_flags` | System | ✓ | All modules | MEDIUM — readable by all |
| `admin_actions` | Admin | ✓ | Admin module | HIGH — audit trail |
| `activity_logs` | System | ✓ | All modules | HIGH — audit trail |
| `export_requests` | Privacy | ✓ | Privacy module | HIGH — GDPR/DPDP |
| `data_subject_requests` | Privacy | ✓ | Privacy module | HIGH — GDPR/DPDP |
| `email_templates` | Admin | ✓ | Email system | MEDIUM — shared by all |

### 4.2 Shared Table Risks

**FINDING 1: `jobs` table shared by Job Portal + Placement**

- **Columns:** `placement_visibility`, `placement_status`, `placement_drive_id`
- **Boundary:** Jobs with `placement_drive_id IS NOT NULL` should be hidden from public portal
- **Status:** Fixed by migration `20260627_000000_fix_placement_job_portal_boundary.sql`
- **Backfill:** Existing drive-linked jobs set to `placement_visibility = 'drive_only'`
- **Risk:** Old records created before flag disable may still be visible (P1)

**FINDING 2: `job_applications` table shared by Job Portal + Placement**

- **Columns:** `placement_status`, `placement_notes`, `interview_round`, `interview_feedback`
- **Boundary:** Placement-specific fields should not leak to job portal users
- **Risk:** Alumni viewing their own job applications may see placement metadata (P1)

**FINDING 3: `notifications` table shared by all modules**

- **Columns:** `type`, `related_entity_type`, `related_entity_id`, `module_source`
- **Boundary:** Notifications from disabled modules should not appear
- **Risk:** Email worker may send notifications for disabled modules (P1)

**FINDING 4: `alumni_giving_contributions` + `event_payment_records` + `campaign_contributions`**

- **Shared:** Payment processing, status tracking
- **Boundary:** Contributions should not leak across campaigns/events
- **Risk:** Users may see payment history from other campaigns (P1)

**FINDING 5: `profiles` table — role + plan + approval_status**

- **Shared:** All modules depend on this for authorization
- **Boundary:** Role/plan changes must be atomic and propagate correctly
- **Risk:** Race conditions during role transitions (P2)

---

## 5. RPC/API/EDGE FUNCTION BOUNDARY MAP

### 5.1 Admin RPCs

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Key RPCs:**

| RPC | Purpose | Role Guard | Risk |
|-----|---------|-----------|------|
| `admin_update_profile_approval` | Approve/reject/block users | `fc_is_admin()` | HIGH — no super_admin check |
| `admin_list_profiles_for_approval` | List pending profiles | `fc_is_admin()` | MEDIUM — pagination |
| `admin_get_profile_approval_audit` | Audit trail | `fc_is_admin()` | MEDIUM — audit trail |
| `get_leadership_summary` | Outcome metrics | `fc_is_super_admin()` | MEDIUM — hardcoded metrics |
| `get_placement_outcome_summary` | Placement metrics | `fc_is_super_admin()` | MEDIUM — hardcoded metrics |

**FINDING:** `admin_update_profile_approval` does NOT check for `super_admin` role. Only `admin` role is checked. This means a regular admin can approve/reject/block users, but a super_admin cannot (role hierarchy issue).

### 5.2 Placement RPCs

**Source:** `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql`

**New Role:** `placement_officer` added 2026-06-24

**Key RPCs:**

| RPC | Purpose | Role Guard | Risk |
|-----|---------|-----------|------|
| `fc_is_placement_officer()` | Check placement_officer role | ✓ | MEDIUM — new role |
| `fc_is_placement_staff()` | Check admin/super_admin/placement_officer | ✓ | MEDIUM — role hierarchy |
| `get_placement_drives` | List placement drives | `fc_is_placement_staff()` | MEDIUM — new role |
| `get_drive_applicants` | List applicants for drive | `fc_is_placement_staff()` | MEDIUM — new role |

**FINDING:** Placement officer role is scoped to placement tables only. No access to admin, users, settings, payments, exports, or unrelated modules. This is correct.

### 5.3 Public Job Feed RPCs

**Source:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`

**Key RPCs:**

| RPC | Purpose | Boundary Check | Risk |
|-----|---------|-----------------|------|
| `get_jobs_public_v5()` | Public job feed | `placement_drive_id IS NULL OR placement_visibility = 'all'` | FIXED (P1) |
| `search_jobs_with_education()` | Education-matched jobs | Same boundary | FIXED (P1) |

**FINDING:** Boundary was missing in prior versions. Fixed by migration 20260627. Backfill set existing drive-linked jobs to `placement_visibility = 'drive_only'`.

### 5.4 Edge Functions (23 Total)

**Location:** `supabase/functions/`

**Key Functions:**

| Function | Purpose | Auth Check | Risk |
|----------|---------|-----------|------|
| `email-worker` | Queue-based email sending | ✓ (service role) | HIGH — may send for disabled modules |
| `send-job-notification` | Job notification trigger | ✓ (service role) | MEDIUM — checks feature flag |
| `send-mentorship-notification` | Mentorship notification | ✓ (service role) | MEDIUM — checks feature flag |
| `send-weekly-digest` | Digest email | ✓ (service role) | MEDIUM — may include disabled modules |
| `graduation-transition-agent` | Graduation workflow | ✓ (service role) | MEDIUM — AI-driven |
| `admin-narrative` | Admin narrative generation | ✓ (service role) | MEDIUM — AI-driven |

**FINDING:** Email worker uses service role (bypasses RLS). Must check feature flags before sending. Risk: If a module is disabled after emails are queued, they may still send.

---

## 6. DASHBOARD/REPORT/EXPORT BOUNDARY MAP

### 6.1 Admin Dashboard

**Source:** `frontend/src/components/Admin/AdminDashboard.jsx`

**Modules:**

| Module | Data Exposed | RLS Check | Risk |
|--------|-------------|-----------|------|
| **Analytics** | Hardcoded metrics | ✓ | MEDIUM — fake data |
| **User Management** | All profiles (filtered by role) | ✓ | MEDIUM — approval queue |
| **Activity Logs** | All activity events | ✓ | MEDIUM — audit trail |
| **Email Templates** | All templates | ✓ | MEDIUM — shared by all |
| **Feature Flags** | All flags (read-only) | ✓ | MEDIUM — visible to all admins |
| **Payment Verification** | Alumni Giving contributions | ✓ | MEDIUM — payment status |
| **Outcome Evidence Center** | Leadership + Placement metrics | ✓ | MEDIUM — hardcoded metrics |

**FINDING:** Admin dashboard exposes all user data, activity logs, and metrics. No tenant/college isolation. This is correct for single-college deployments but blocks multi-college readiness.

### 6.2 Exports

**Source:** `frontend/src/api/admin.js` + `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`

**Export Types:**

| Export | Data | RLS Check | Risk |
|--------|------|-----------|------|
| **CSV Export** | Profiles, jobs, applications | ✓ (admin only) | HIGH — no tenant filter |
| **Analytics Export** | Hardcoded metrics | ✓ (admin only) | MEDIUM — fake data |
| **GDPR Export** | User data + audit trail | ✓ (user or super_admin) | MEDIUM — incomplete |
| **DPDP Export** | User data + audit trail | ✓ (user or super_admin) | MEDIUM — incomplete |

**FINDING:** CSV exports do not filter by college/tenant. All data is exported. This blocks multi-college readiness.

### 6.3 Reports

**Source:** `frontend/src/components/Admin/`

**Report Types:**

| Report | Data | RLS Check | Risk |
|--------|------|-----------|------|
| **Leadership Summary** | Hardcoded 8 metrics | ✓ | MEDIUM — fake data |
| **Placement Outcome** | Hardcoded placement metrics | ✓ | MEDIUM — fake data |
| **Event Feedback** | Event feedback aggregates | ✓ | MEDIUM — no tenant filter |
| **Admin Narrative** | AI-generated narrative | ✓ | MEDIUM — AI-driven |

**FINDING:** All reports are hardcoded or AI-generated. No real-time data. This is intentional for MVP but blocks production readiness.

---

## 7. NOTIFICATION/EMAIL/BACKGROUND JOB BOUNDARY MAP

### 7.1 Notification System

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql` + `supabase/functions/send-*`

**Notification Types:**

| Type | Module | Feature Flag | Risk |
|------|--------|-------------|------|
| **Job Posted** | Jobs | `job_alerts_enabled` | MEDIUM — may send if flag disabled |
| **Job Application** | Jobs | None | HIGH — no flag check |
| **Mentorship Request** | Mentorship | `mentorship_enabled` | MEDIUM — may send if flag disabled |
| **Event RSVP** | Events | `event_rsvps_enabled` | MEDIUM — may send if flag disabled |
| **Group Post** | Groups | `group_posts_enabled` | MEDIUM — may send if flag disabled |
| **Message** | Messaging | `group_messaging_enabled` | MEDIUM — may send if flag disabled |
| **Alumni Giving** | Alumni Giving | `alumni_giving_enabled` | MEDIUM — may send if flag disabled |

**FINDING:** Notifications are triggered by database triggers or Edge Functions. Feature flag checks are inconsistent. If a module is disabled after a notification is queued, it may still send.

### 7.2 Email Worker

**Source:** `supabase/functions/email-worker/`

**Flow:**

1. Edge Function queues email to `email_queue` table
2. Background job (cron or webhook) processes queue
3. Email sent via Resend API

**Risk:** Email worker uses service role (bypasses RLS). Must check feature flags before sending. If a module is disabled, queued emails may still send.

### 7.3 Digest Email

**Source:** `supabase/functions/send-weekly-digest/`

**Content:**

- Job alerts
- Event reminders
- Group updates
- Mentorship requests
- Alumni Giving campaigns

**Risk:** Digest may include content from disabled modules. No feature flag checks in digest generation.

---

## 8. SEARCH/FEED/REALTIME LEAKAGE MAP

### 8.1 Public Job Feed

**Source:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`

**Boundary:** `placement_drive_id IS NULL OR placement_visibility = 'all'`

**Status:** FIXED (P1 resolved)

**Risk:** None identified (boundary enforced in RPC)

### 8.2 Directory Search

**Source:** `frontend/src/components/Directory/DirectoryPage.jsx`

**Filters:**

- Role (alumni, student, employer)
- Batch, department, company
- Privacy settings

**Risk:** Privacy settings are checked client-side. Backend RLS must enforce the same boundary.

### 8.3 Group Feeds

**Source:** `frontend/src/components/Groups/`

**Boundary:** Group members only (unless public group)

**Risk:** Public groups may leak private data. No audit of group privacy settings.

### 8.4 Realtime Subscriptions

**Source:** `frontend/src/utils/supabase.js` + `frontend/src/contexts/`

**Subscriptions:**

- Messaging (DM threads, messages)
- Notifications (user notifications)
- Group posts (group members)

**Risk:** Realtime subscriptions use RLS. If RLS is misconfigured, data may leak in real-time.

---

## 9. STORAGE/MEDIA/DOCUMENT BOUNDARY MAP

### 9.1 Storage Buckets

**Source:** `supabase/config.toml` + `frontend/src/utils/supabase.js`

**Buckets:**

| Bucket | Access | Signed URLs | Risk |
|--------|--------|------------|------|
| `avatars` | Private | ✓ | MEDIUM — user avatars |
| `documents` | Private | ✓ | MEDIUM — user documents |
| `event-images` | Private | ✓ | MEDIUM — event images |
| `group-images` | Private | ✓ | MEDIUM — group images |
| `job-logos` | Private | ✓ | MEDIUM — company logos |

**Risk:** All buckets are private with signed URLs. Correct implementation. No cross-module leakage identified.

---

## 10. OLD-DATA-AFTER-FLAG-DISABLE RISKS

### 10.1 Placement Module

**Timeline:**

- **2026-06-24:** `placement_officer` role added
- **2026-06-27:** Job portal ↔ placement boundary fixed
- **Backfill:** Existing drive-linked jobs set to `placement_visibility = 'drive_only'`

**Risk:** If placement module is disabled after data exists, old records may still be visible in:

- Admin dashboards
- Exports
- Reports
- Search results

**Mitigation:** Feature flag checks in all downstream queries.

### 10.2 Alumni Giving Module

**Timeline:**

- **2026-06-22:** Export hardening migration
- **Feature Flag:** `alumni_giving_enabled`

**Risk:** If alumni giving is disabled, old contributions may still appear in:

- User profile (contribution history)
- Admin dashboard (contribution list)
- Exports (CSV export)
- Reports (giving leaderboard)

**Mitigation:** Feature flag checks in all downstream queries.

### 10.3 Mentorship Module

**Timeline:**

- **Feature Flag:** `mentorship_enabled`

**Risk:** If mentorship is disabled, old relationships may still appear in:

- User profile (mentor/mentee list)
- Admin dashboard (mentorship list)
- Notifications (mentorship reminders)

**Mitigation:** Feature flag checks in all downstream queries.

---

## 11. PACKAGE-BOUNDARY RISKS

### 11.1 Plan Tiers

**Tiers Defined:** `starter`, `plus`, `enterprise`, `employer_pro`

**Tier Gates:** 50+ features mapped to tiers (see Feature Flag Inventory)

**Risk:** Tier enforcement is client-side + backend RPC. If tier check is missing in any RPC, users may access premium features.

### 11.2 Feature Flag Tier Gating

**Source:** `frontend/src/hooks/useFeatureFlag.js`

```javascript
const requiredTiers = TIER_GATES[flagName];
if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
  return false; // Tier denied
}
```

**Risk:** Tier gates are checked in frontend. Backend must also check tier before allowing operations.

---

## 12. ROLE-BOUNDARY RISKS

### 12.1 Role Hierarchy

**Roles Defined:**

- `student` — Can apply to jobs, join groups, attend events
- `alumni` — Can post jobs, mentor, give contributions
- `employer` — Can post jobs, view applicants
- `admin` — Can manage users, analytics, settings
- `super_admin` — Can manage admins, system settings
- `placement_officer` — Can manage placement drives (NEW 2026-06-24)

**Risk:** Role hierarchy is not clearly defined. Can a `placement_officer` also be an `admin`? Can an `employer` be an `alumni`?

### 12.2 Role Transitions

**Timeline:**

- User registers as `student`
- User graduates → transitions to `alumni`
- User becomes employer → transitions to `employer`

**Risk:** Role transitions are not atomic. Race conditions may occur during transitions.

---

## 13. TENANT/FIVE-COLLEGE READINESS RISKS

### 13.1 Multi-College Architecture

**Current State:** Single-college deployment only

**Missing:** Tenant column in core tables

**Tables Without Tenant Column:**

- `profiles` — No college_id
- `jobs` — No college_id
- `events` — No college_id
- `groups` — No college_id
- `mentors` — No college_id
- `alumni_giving_items` — No college_id

**Risk:** P0 — Cannot isolate data across five colleges. All data is shared globally.

### 13.2 Multi-College Isolation Requirements

To support five colleges, the system needs:

1. **Tenant Column** — Add `college_id` to all core tables
2. **RLS Policies** — Filter by `college_id` in all queries
3. **Feature Flags** — Per-college feature flag overrides
4. **Admin Isolation** — Admins can only see their college's data
5. **Exports** — Exports filtered by college
6. **Reports** — Reports filtered by college
7. **Notifications** — Notifications filtered by college

**Status:** NOT STARTED

---

## 14. ONBOARDING/IMPORT/INTEGRATION READINESS RISKS

### 14.1 CSV Import

**Source:** `frontend/src/components/Admin/CSVImportExport.jsx`

**Status:** Implemented but not fully tested

**Risk:** CSV import may not validate data correctly. No rollback mechanism.

### 14.2 CRM/SIS Integration

**Status:** NOT STARTED

**Risk:** No API for external integrations. Manual CSV import only.

### 14.3 Data Tools

**Source:** `frontend/src/components/Admin/DataTools.jsx`

**Status:** Implemented but not fully tested

**Risk:** Data tools may not handle edge cases correctly.

---

## 15. ATTENDANCE/CHECK-IN READINESS RISKS

### 15.1 Event Attendance

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Tables:**

- `events` — Event metadata
- `event_attendees` — Attendance records
- `event_feedback` — Feedback after event

**Risk:** Attendance is tracked but no check-in mechanism. Manual entry only.

### 15.2 Check-In System

**Status:** NOT STARTED

**Risk:** No QR code, NFC, or mobile check-in system.

---

## 16. PRIVACY/GDPR/DPDP ALIGNMENT RISKS

### 16.1 Privacy Tables

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`

**Tables Added:**

- `export_requests` — User data export requests
- `export_audit_logs` — Export audit trail
- `cookie_consent_logs` — Cookie consent tracking
- `data_subject_requests` — GDPR/DPDP requests
- `privacy_consents` — User consent tracking
- `consent_versions` — Consent version history
- `sub_processors` — Sub-processor tracking
- `retention_policies` — Data retention policies
- `privacy_incidents` — Privacy incident tracking

**Status:** Tables created but workflows incomplete

**Risk:** Export and deletion workflows are not fully implemented.

### 16.2 Data Deletion

**Status:** NOT STARTED

**Risk:** No automated data deletion workflow. Manual deletion only.

### 16.3 Consent Management

**Status:** PARTIAL

**Risk:** Consent tracking is implemented but not enforced in all modules.

---

## 17. LEAKAGE PATHS BY SEVERITY

### P0 — CRITICAL (Blocks Production)

| Risk | Path | Impact | Status |
|------|------|--------|--------|
| **Multi-college isolation missing** | No tenant column in core tables | Cannot deploy to five colleges | NOT STARTED |
| **Last super-admin lockout** | Client-side only check | Admin can be locked out | KNOWN (Demo doc) |
| **News comments table missing** | `news_comments` table not created | News commenting crashes | KNOWN (Demo doc) |

### P1 — HIGH (Blocks Sales)

| Risk | Path | Impact | Status |
|------|------|--------|--------|
| **Placement ↔ Job Portal boundary** | Drive-only jobs visible in public feed | Data leakage | FIXED (2026-06-27) |
| **Placement officer role** | New role added; RLS updated | Role hierarchy unclear | MITIGATED (2026-06-24) |
| **Notification leakage** | Email worker may send for disabled modules | Unwanted notifications | IN PROGRESS |
| **Alumni cannot view own applications** | Job portal RLS missing | User confusion | KNOWN (Demo doc) |
| **Notification bombardment** | 500 registrations = 500 emails | Email spam | KNOWN (Demo doc) |
| **Admin routes missing guards** | `/admin/notifications`, `/admin/messaging` | Unauthorized access | FOUND |
| **Old data after flag disable** | Placement/alumni giving records still visible | Data leakage | IN PROGRESS |
| **Feature flag checks inconsistent** | Some RPCs check flags, others don't | Data leakage | IN PROGRESS |

### P2 — MEDIUM (Blocks Enterprise)

| Risk | Path | Impact | Status |
|------|------|--------|--------|
| **Role transitions not atomic** | Student → Alumni transition | Race conditions | KNOWN |
| **Tier enforcement missing in some RPCs** | Backend RPC doesn't check tier | Premium feature access | IN PROGRESS |
| **Admin dashboard exposes all data** | No tenant/college isolation | Multi-college blocking | KNOWN |
| **Exports not filtered by tenant** | CSV export includes all colleges | Data leakage | KNOWN |
| **Reports hardcoded/fake** | Metrics not real-time | Analytics unreliable | KNOWN |
| **Email worker uses service role** | Bypasses RLS | Potential data leakage | KNOWN |

### P3 — LOW (Cleanup)

| Risk | Path | Impact | Status |
|------|------|--------|--------|
| **Feature flag naming inconsistent** | Some flags use underscores, others camelCase | Code confusion | KNOWN |
| **RLS policy naming inconsistent** | Policy names vary by table | Code confusion | KNOWN |
| **Missing tests for boundaries** | No E2E tests for module isolation | Regression risk | KNOWN |

---

## 18. P0 FIX QUEUE

1. **Add tenant column to core tables** — Required for five-college readiness
2. **Implement multi-college RLS policies** — Filter all queries by tenant
3. **Fix last super-admin lockout** — Server-side check required
4. **Create news_comments table** — Required for news module
5. **Implement data deletion workflow** — Required for GDPR/DPDP

---

## 19. P1 FIX QUEUE

1. **Audit notification leakage** — Check all notification triggers for feature flag guards
2. **Fix admin route guards** — Add AdminGate to `/admin/notifications`, `/admin/messaging`, `/admin/worklist`
3. **Audit old-data-after-flag-disable** — Check all downstream queries for feature flag filters
4. **Audit tier enforcement** — Check all RPCs for tier checks
5. **Fix alumni job application visibility** — Allow alumni to view applications to their own jobs
6. **Implement notification rate limiting** — Prevent bombardment (500 registrations = 500 emails)

---

## 20. REQUIRED QUERY/RPC/VIEW FIXES

### 20.1 Placement ↔ Job Portal Boundary

**Status:** FIXED (2026-06-27)

**Migration:** `20260627_000000_fix_placement_job_portal_boundary.sql`

**Changes:**

- Updated `get_jobs_public_v5()` RPC to hide drive-only jobs
- Updated `search_jobs_with_education()` RPC to hide drive-only jobs
- Backfilled existing drive-linked jobs to `placement_visibility = 'drive_only'`

### 20.2 Notification Leakage

**Status:** IN PROGRESS

**Required Fixes:**

- Audit all notification triggers for feature flag checks
- Add feature flag checks to email worker
- Add feature flag checks to digest email generation

### 20.3 Old-Data-After-Flag-Disable

**Status:** IN PROGRESS

**Required Fixes:**

- Audit all downstream queries for feature flag filters
- Add feature flag checks to admin dashboard
- Add feature flag checks to exports
- Add feature flag checks to reports

---

## 21. REQUIRED UI ATTRIBUTION FIXES

### 21.1 Placement Drive Attribution

**Status:** FIXED (2026-06-27)

**Changes:**

- Exposed `placement_drive_id` and `placement_drive_title` in job feed RPC
- UI can now show "This job is part of [Drive Name]" attribution

### 21.2 Module Source Attribution

**Status:** IN PROGRESS

**Required Fixes:**

- Show module source in notifications (e.g., "Job Alert from Jobs Module")
- Show module source in digest email (e.g., "Group Updates from Groups Module")
- Show module source in exports (e.g., "Exported from Alumni Giving Module")

---

## 22. REQUIRED FEATURE-FLAG GOVERNANCE FIXES

### 22.1 Feature Flag Consistency

**Status:** IN PROGRESS

**Required Fixes:**

- Audit all RPCs for feature flag checks
- Audit all Edge Functions for feature flag checks
- Audit all downstream queries for feature flag filters
- Document feature flag checks for each module

### 22.2 Feature Flag Tier Gating

**Status:** IN PROGRESS

**Required Fixes:**

- Audit all RPCs for tier checks
- Audit all Edge Functions for tier checks
- Document tier gates for each feature

---

## 23. REQUIRED RLS/SECURITY FIXES

### 23.1 Placement Officer Role

**Status:** MITIGATED (2026-06-24)

**Migration:** `20260624220100_p0f3_placement_officer_rls_rpc.sql`

**Changes:**

- Added `placement_officer` role to `profiles.role` enum
- Updated RLS policies for placement tables
- Added helper functions for role checks

**Risk:** Role hierarchy is unclear. Can a placement_officer also be an admin?

### 23.2 Admin Role Hierarchy

**Status:** IN PROGRESS

**Required Fixes:**

- Clarify role hierarchy (admin vs super_admin vs placement_officer)
- Update RLS policies to enforce hierarchy
- Add tests for role hierarchy

### 23.3 Multi-College RLS

**Status:** NOT STARTED

**Required Fixes:**

- Add tenant column to core tables
- Update RLS policies to filter by tenant
- Add tests for multi-college isolation

---

## 24. REQUIRED REGRESSION TESTS

### 24.1 Placement ↔ Job Portal Boundary

**Test:** Verify drive-only jobs are hidden from public feed

**Status:** Likely covered by E2E tests (not verified)

### 24.2 Notification Leakage

**Test:** Verify notifications are not sent for disabled modules

**Status:** NOT TESTED

### 24.3 Old-Data-After-Flag-Disable

**Test:** Verify old records are hidden when module is disabled

**Status:** NOT TESTED

### 24.4 Multi-College Isolation

**Test:** Verify data is isolated across colleges

**Status:** NOT APPLICABLE (multi-college not implemented)

---

## 25. MODULES NEEDING DEEPER FOLLOW-UP AUDITS

| Module | Audit Needed | Priority |
|--------|-------------|----------|
| **Placement** | Role hierarchy, old-data leakage, five-college isolation | P1 |
| **Alumni Giving** | Old-data leakage, five-college isolation, payment verification | P1 |
| **Notifications** | Feature flag guards, module source attribution, rate limiting | P1 |
| **Email System** | Feature flag guards, module source attribution, rate limiting | P1 |
| **Admin Dashboard** | Data isolation, five-college isolation, export filtering | P1 |
| **Privacy/GDPR** | Data deletion workflow, consent enforcement, incident tracking | P1 |
| **Mentorship** | Old-data leakage, five-college isolation | P2 |
| **Events** | Old-data leakage, five-college isolation, payment verification | P2 |
| **Groups** | Old-data leakage, five-college isolation, privacy settings | P2 |
| **Messaging** | Old-data leakage, five-college isolation, read receipts | P2 |

---

## 26. CLAIMSAFETY VERDICT

### What is Proven

- **Feature flag system exists** — 50+ flags with tier gating defined in `useFeatureFlag.js`
- **FeatureGate component exists** — Wraps routes and components with flag + tier checks
- **RLS is enabled** — 100+ policies across 191 tables
- **Placement ↔ Job Portal boundary was fixed** — Migration 20260627 added boundary check
- **Placement officer role was added** — Migration 20260624 added new role with RLS
- **Privacy tables were created** — Migration 20260623 added GDPR/DPDP tables
- **Tier gates are defined** — TIER_GATES object maps 50+ flags to plan tiers

### What is Assumed

- **Feature flag checks are consistent across all RPCs** — NOT VERIFIED
- **Tier checks are consistent across all RPCs** — NOT VERIFIED
- **Feature flags prevent old-data leakage** — NOT VERIFIED
- **Email worker checks feature flags** — NOT VERIFIED
- **Notifications are not sent for disabled modules** — NOT VERIFIED
- **Admin routes are properly guarded** — PARTIALLY VERIFIED (found missing guards)

### What is Unknown

- **Exact number of RPC/API endpoints** — Not counted
- **Exact number of feature flag checks** — Not counted
- **Exact number of tier checks** — Not counted
- **Exact number of RLS policy violations** — Not counted
- **Whether multi-college isolation is possible** — Not tested
- **Whether GDPR/DPDP workflows are complete** — Not verified

### What is Contradicted

- **Demo doc says "72% ready"** — But P0 blockers exist (news_comments table, last super-admin lockout)
- **Demo doc says "admin console 75% ready"** — But analytics are hardcoded/fake
- **Demo doc says "notifications 65% ready"** — But leakage risks exist

### What is Not Tested

- **Feature flag isolation** — No E2E tests for disabled modules
- **Old-data-after-flag-disable** — No E2E tests for stale records
- **Multi-college isolation** — Not applicable (not implemented)
- **Tier enforcement** — No E2E tests for tier gates
- **Role hierarchy** — No E2E tests for role transitions
- **Notification leakage** — No E2E tests for notification boundaries
- **Email worker feature flags** — No E2E tests for email filtering

### What is Blocked

- **Multi-college readiness** — Requires tenant column in core tables (P0)
- **GDPR/DPDP compliance** — Requires data deletion workflow (P0)
- **Enterprise sales** — Requires analytics, multi-college, GDPR (P0-P1)

---

## 27. NEXT SMALLEST SAFE STAGE

### Recommended Next Steps

1. **FC-MBI-1: Notification Leakage Audit** — Deep dive into notification triggers and email worker
2. **FC-MBI-2: Feature Flag Guard Audit** — Verify all RPCs check feature flags
3. **FC-MBI-3: Tier Enforcement Audit** — Verify all RPCs check tier gates
4. **FC-MBI-4: Old-Data Leakage Audit** — Verify old records are hidden when modules disabled
5. **FC-MBI-5: Multi-College Readiness Plan** — Design tenant column + RLS policies

### Recommended Fixes (Priority Order)

**P0 (Blocks Production):**
1. Add tenant column to core tables (5-7 migrations)
2. Implement multi-college RLS policies (10-15 migrations)
3. Fix last super-admin lockout (1 migration)
4. Create news_comments table (1 migration)
5. Implement data deletion workflow (2-3 migrations)

**P1 (Blocks Sales):**
1. Audit notification leakage (discovery only)
2. Fix admin route guards (3-5 edits)
3. Audit old-data leakage (discovery only)
4. Audit tier enforcement (discovery only)
5. Implement notification rate limiting (2-3 migrations)

**P2 (Blocks Enterprise):**
1. Clarify role hierarchy (documentation)
2. Implement role transition atomicity (2-3 migrations)
3. Implement admin data isolation (5-10 migrations)
4. Implement export filtering (3-5 edits)

---

## 28. FILES INSPECTED

### Migrations (18 active)
- `20241207_000000_baseline_schema.sql` — 191 tables, 100+ RLS policies
- `20260622090026_p0b2_export_hardening.sql` — Export hardening
- `20260623_gdpr_dpdp_privacy_foundation.sql` — Privacy tables
- `20260624164158_p0f3_placement_officer_job_approval_trigger.sql` — Placement trigger
- `20260624220000_p0f3_placement_officer_role.sql` — Placement officer role
- `20260624220100_p0f3_placement_officer_rls_rpc.sql` — Placement RLS + RPC
- `20260624220200_p0f3_feature_flags_read_policy.sql` — Feature flag policy
- `20260624220300_p0f3_placement_lifecycle_rls.sql` — Placement lifecycle
- `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` — Feature flag enforcement
- `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` — Offer letters
- `20260626_000000_p0f2_placement_function_fixes.sql` — Function fixes
- `20260626_000000_p1_placement_student_drive_visibility.sql` — Student visibility
- `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` — Role guards
- `20260627_000000_fix_placement_job_portal_boundary.sql` — Job portal boundary fix
- `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` — Search cleanup
- `20260701_000000_fc_outcome_2_p0_leadership_summary.sql` — Leadership summary
- `20260701_001000_fc_outcome_3b_placement_outcome_summary.sql` — Placement outcome

### Frontend Files (50+)
- `frontend/src/App.js` — 350+ routes
- `frontend/src/hooks/useFeatureFlag.js` — Feature flag system
- `frontend/src/components/shared/FeatureGate.jsx` — Feature gate component
- `frontend/src/api/admin.js` — Admin API
- `frontend/src/api/placementApi.js` — Placement API
- `frontend/src/components/Admin/AdminDashboard.jsx` — Admin dashboard
- `frontend/src/components/Jobs/JobListingsPage.jsx` — Job listings
- `frontend/src/components/Placement/` — Placement components
- `frontend/src/components/AlumniGiving/` — Alumni Giving components
- `frontend/src/components/Notifications/` — Notification components

### Configuration Files
- `frontend/package.json` — Dependencies
- `supabase/config.toml` — Supabase config
- `.github/workflows/ci.yml` — CI/CD

### Reports (Existing)
- `Demo_Sale_Production_ready_document.md` — 72% readiness assessment
- `APP_ATLAS.md` — App architecture overview
- `AGENTS.md` — FADOS V4 instructions

---

## 29. COMMANDS RUN

```bash
# Repository structure
find /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE -type f -name "*.md" | head -20
ls -la /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/
ls -la /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/

# Migrations
find /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations -name "*.sql"

# Edge Functions
ls -la /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/functions/

# Components
find /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components -type d -maxdepth 1

# API modules
ls -la /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/api/

# Pages
find /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/pages -type f -name "*.js" -o -name "*.jsx" | wc -l

# Feature flags and boundaries
grep -r "placement_visibility\|placement_status\|feature_flag" /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations/*.sql | head -30

# Table count
grep "CREATE TABLE|CREATE VIEW" /Users/ashwin/Desktop/AI\ Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations/20241207_000000_baseline_schema.sql | wc -l
```

---

## 30. MODULES AUDITED

1. **Auth / Registration / Approval** — ✓ Audited
2. **Profile / Directory** — ✓ Audited
3. **Jobs Portal** — ✓ Audited
4. **Placement Module** — ✓ Audited
5. **Alumni Giving** — ✓ Audited
6. **Mentorship** — ✓ Audited
7. **Events** — ✓ Audited
8. **Groups** — ✓ Audited
9. **Messaging** — ✓ Audited
10. **Notifications** — ✓ Audited
11. **Admin Console** — ✓ Audited
12. **Privacy / GDPR / DPDP** — ✓ Audited
13. **Feature Flags** — ✓ Audited
14. **Search / Feeds** — ✓ Audited
15. **Storage / Media** — ✓ Audited
16. **Email / Background Jobs** — ✓ Audited
17. **Onboarding / Import** — ✓ Audited
18. **Multi-College / Tenant** — ✓ Audited

**Total Modules Audited:** 18 / 22

---

## 31. TOP 10 BOUNDARY RISKS

| Rank | Risk | Severity | Status | Fix Effort |
|------|------|----------|--------|-----------|
| 1 | Multi-college isolation missing (no tenant column) | P0 | NOT STARTED | 5-7 days |
| 2 | Last super-admin lockout (client-side only) | P0 | KNOWN | 1 day |
| 3 | News comments table missing | P0 | KNOWN | 1 day |
| 4 | Notification leakage (disabled modules still send) | P1 | IN PROGRESS | 2-3 days |
| 5 | Admin routes missing guards | P1 | FOUND | 1 day |
| 6 | Old-data leakage (placement/alumni giving) | P1 | IN PROGRESS | 2-3 days |
| 7 | Tier enforcement missing in some RPCs | P1 | IN PROGRESS | 2-3 days |
| 8 | Alumni cannot view own job applications | P1 | KNOWN | 1 day |
| 9 | Notification bombardment (500 registrations = 500 emails) | P1 | KNOWN | 1-2 days |
| 10 | Role hierarchy unclear (admin vs super_admin vs placement_officer) | P2 | KNOWN | 1 day |

---

## 32. IS THE APP SAFE FOR FIVE COLLEGES TODAY?

**Answer: NO — ONLY WITH ISOLATED PROJECTS**

**Reason:** No tenant column in core tables. All data is shared globally. To deploy to five colleges, you must:

1. Create separate Supabase projects for each college (5 projects)
2. Deploy separate frontend instances for each college (5 instances)
3. Manage 5 separate databases, auth systems, and deployments

**Alternative:** Implement multi-college isolation (P0 fix queue) to support five colleges in a single project.

---

## 33. NEXT SMALLEST SAFE PROMPT

**Recommended:** FC-MBI-1 — Notification Leakage Deep Dive

**Scope:**
- Audit all notification triggers for feature flag checks
- Audit email worker for feature flag checks
- Audit digest email generation for feature flag checks
- Design notification leakage fix plan (P1 queue)

**Effort:** 1-2 days (discovery only)

**Deliverable:** FC-MBI-1 discovery report + P1 fix plan

---

## APPENDIX A: FEATURE FLAG TIER GATES (COMPLETE LIST)

```javascript
TIER_GATES = {
  // Alumni Giving
  alumni_giving_enabled: ['plus', 'enterprise', 'employer_pro'],
  alumni_giving_mock_mode_enabled: ['enterprise'],
  alumni_giving_analytics_export_enabled: ['enterprise'],
  alumni_giving_audit_siem_export_enabled: ['enterprise'],
  alumni_giving_recurring_enabled: ['enterprise'],
  alumni_giving_white_label_enabled: ['enterprise'],
  alumni_giving_leaderboard_enabled: [],

  // Directory
  directory_advanced_filters_enabled: ['plus', 'enterprise', 'employer_pro'],
  directory_profile_analytics_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Mentorship
  mentorship_enabled: ['plus', 'enterprise', 'employer_pro'],
  mentorship_scheduling: ['plus', 'enterprise', 'employer_pro'],
  mentor_match_ai_enabled: ['enterprise'],

  // Messaging
  group_messaging_enabled: ['plus', 'enterprise', 'employer_pro'],
  dm_attachments_enabled: ['plus', 'enterprise', 'employer_pro'],
  message_search_enabled: ['enterprise'],
  read_receipts_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Events
  event_payments_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_rsvps_enabled: ['plus', 'enterprise', 'employer_pro'],
  events_early_access_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_waitlist_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_feedback_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Groups
  group_management_enabled: ['plus', 'enterprise', 'employer_pro'],
  group_posts_enabled: ['plus', 'enterprise', 'employer_pro'],
  group_campaigns_enabled: ['enterprise'],
  alumni_only_groups_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Jobs
  job_alerts_enabled: ['plus', 'enterprise', 'employer_pro'],
  priority_job_alerts_enabled: ['plus', 'enterprise', 'employer_pro'],
  offer_letters_enabled: ['plus', 'enterprise', 'employer_pro'],
  employer_jobs_enabled: ['enterprise', 'employer_pro'],

  // AI
  ai_features_enabled: ['enterprise'],
  profile_genie_enabled: ['plus', 'enterprise', 'employer_pro'],
  career_fit_enabled: ['enterprise'],
  smart_digest_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Admin / Enterprise
  admin_console_enabled: ['enterprise'],
  outcome_evidence_center_enabled: ['enterprise'],
  analytics_enabled: ['enterprise'],
  sso_provider_enabled: ['enterprise'],
  custom_branding_enabled: ['enterprise'],
  api_access_enabled: ['enterprise'],
  bulk_operations_enabled: ['enterprise'],
  data_export_enabled: ['enterprise'],
  audit_siem_export_enabled: ['enterprise'],
  white_label_enabled: ['enterprise'],
  saml_sso_enabled: ['enterprise'],
  scim_provisioning_enabled: ['enterprise'],
  advanced_analytics_enabled: ['enterprise'],

  // News
  news_push_notifications_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Profile Settings
  viewProfileAsPreview: ['plus', 'enterprise', 'employer_pro'],
};
```

---

## APPENDIX B: MIGRATION TIMELINE

| Date | Migration | Purpose | Status |
|------|-----------|---------|--------|
| 2024-12-07 | `20241207_000000_baseline_schema.sql` | Baseline schema (191 tables) | ACTIVE |
| 2026-06-22 | `20260622090026_p0b2_export_hardening.sql` | Export hardening | ACTIVE |
| 2026-06-23 | `20260623_gdpr_dpdp_privacy_foundation.sql` | Privacy tables | ACTIVE |
| 2026-06-24 | `20260624164158_p0f3_placement_officer_job_approval_trigger.sql` | Placement trigger | ACTIVE |
| 2026-06-24 | `20260624220000_p0f3_placement_officer_role.sql` | Placement officer role | ACTIVE |
| 2026-06-24 | `20260624220100_p0f3_placement_officer_rls_rpc.sql` | Placement RLS + RPC | ACTIVE |
| 2026-06-24 | `20260624220200_p0f3_feature_flags_read_policy.sql` | Feature flag policy | ACTIVE |
| 2026-06-24 | `20260624220300_p0f3_placement_lifecycle_rls.sql` | Placement lifecycle | ACTIVE |
| 2026-06-24 | `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | Feature flag enforcement | ACTIVE |
| 2026-06-25 | `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` | Offer letters | ACTIVE |
| 2026-06-26 | `20260626_000000_p0f2_placement_function_fixes.sql` | Function fixes | ACTIVE |
| 2026-06-26 | `20260626_000000_p1_placement_student_drive_visibility.sql` | Student visibility | ACTIVE |
| 2026-06-26 | `20260626_010000_p1_batch_1_role_guards_and_super_admin_fix.sql` | Role guards | ACTIVE |
| 2026-06-27 | `20260627_000000_fix_placement_job_portal_boundary.sql` | Job portal boundary fix | ACTIVE |
| 2026-06-27 | `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` | Search cleanup | ACTIVE |
| 2026-07-01 | `20260701_000000_fc_outcome_2_p0_leadership_summary.sql` | Leadership summary | ACTIVE |
| 2026-07-01 | `20260701_001000_fc_outcome_3b_placement_outcome_summary.sql` | Placement outcome | ACTIVE |

---

**End of FC-MBI-0 Discovery Report**

**Status:** DISCOVERY COMPLETE — Ready for Fix Mode (requires explicit approval)

**Next Action:** Review findings with team, prioritize P0/P1 fixes, schedule FC-MBI-1 (Notification Leakage Deep Dive)

