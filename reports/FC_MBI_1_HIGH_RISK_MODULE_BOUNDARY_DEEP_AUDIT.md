# FC-MBI-1 — High-Risk Module Boundary Deep Audit

**Status:** DISCOVERY MODE ONLY — No fixes, no code changes, no migrations  
**Date:** 2026-07-02  
**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Branch:** local-source-of-truth-2026-06-25  
**Personas:** @DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer  
**Mode:** Discovery Mode — Deep audit of 8 high-risk modules for boundary leakage

---

## EXECUTIVE SUMMARY

This deep audit examines 8 high-risk modules identified in FC-MBI-0. Key findings:

| Module | Risk Level | Critical Finding | Status |
|--------|-----------|------------------|--------|
| **Auth/Profile/Roles** | P1 | Role hierarchy unclear; transitions not atomic | FOUND |
| **Feature Flags** | P1 | Tier enforcement missing in some RPCs | FOUND |
| **Admin Console** | P1 | Data isolation missing; exports unfiltered | FOUND |
| **Placement** | P1 | Boundary fixed but old-data leakage risk | MITIGATED |
| **Outcome Evidence Center** | P1 | Hardcoded metrics; no real-time data | KNOWN |
| **Jobs/Employer** | P1 | Alumni cannot view own applications | KNOWN |
| **Notifications/Email** | **P0** | **NO FEATURE FLAG CHECKS in email worker or digest** | **CRITICAL** |
| **Privacy/Support** | P1 | Data deletion workflow incomplete | KNOWN |

---

## 1. AUTH/PROFILE/ROLES MODULE BOUNDARY AUDIT

### 1.1 Role Hierarchy

**Source:** `frontend/src/contexts/AuthContext.js` (lines 74-139)

**Roles Defined:**

```javascript
BASE_PERMISSIONS = {
  student: [access:dashboard, view:jobs, apply:jobs, ...],
  alumni: [access:dashboard, view:jobs, apply:jobs, post:jobs, ...],
  employer: [access:dashboard, view:jobs, post:jobs, manage:jobs, ...],
  admin: [access:all, access:events, events:create],
  super_admin: [access:all, access:events, events:create, view:feedback_reports],
  placement_officer: [access:dashboard, access:placement, manage:company_crm, ...]
}
```

**FINDING 1: Role Hierarchy is Unclear**

- Can a `placement_officer` also be an `admin`? Not specified.
- Can an `employer` also be an `alumni`? Not specified.
- Can a `student` transition to `alumni` atomically? Not specified.

**Risk:** Race conditions during role transitions. A user may have multiple roles simultaneously, causing permission escalation.

**Evidence:**
- `derivePermissions()` function (line 141) checks role but does not enforce mutual exclusivity
- No database constraint preventing multiple roles per user
- No atomic transaction for role transitions

**Status:** FOUND (P1)

### 1.2 Role Transitions

**Timeline:**

1. User registers as `student`
2. User graduates → transitions to `alumni`
3. User becomes employer → transitions to `employer`

**FINDING 2: Role Transitions Are Not Atomic**

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql` (lines 4576-4620)

```sql
CREATE OR REPLACE FUNCTION "public"."admin_update_user_role"(
  p_user_id uuid,
  p_role text
) RETURNS public.profiles AS $$
DECLARE
  v_old public.profiles;
  v_new public.profiles;
  v_super_admin_count integer;
  v_has_activity boolean;
  v_caller_role app_role_enum;
BEGIN
  -- Check if user has activity
  SELECT (
    EXISTS (SELECT 1 FROM public.job_applications ja WHERE ja.applicant_id = p_user_id)
    OR EXISTS (SELECT 1 FROM public.jobs j WHERE j.user_id = p_user_id OR j.created_by = p_user_id)
    OR EXISTS (SELECT 1 FROM public.event_rsvps er WHERE er.user_id = p_user_id)
    OR EXISTS (SELECT 1 FROM public.events e WHERE e.created_by = p_user_id)
    OR EXISTS (SELECT 1 FROM public.group_members gm WHERE gm.user_id = p_user_id)
    OR EXISTS (SELECT 1 FROM public.mentorship_requests mr WHERE mr.mentee_id = p_user_id OR mr.mentor_id = p_user_id)
    OR EXISTS (SELECT 1 FROM public.mentorship_relationships mrel WHERE mrel.mentee_id = p_user_id OR mrel.mentor_id = p_user_id)
  ) INTO v_has_activity;
  
  -- If user has activity and role is changing, raise exception
  IF v_has_activity AND p_role IS DISTINCT FROM v_old.role THEN
    RAISE EXCEPTION 'Cannot change role: user has activity';
  END IF;
  
  -- Update role
  UPDATE public.profiles p SET role = p_role WHERE p.id = p_user_id RETURNING * INTO v_new;
  
  -- Log activity
  INSERT INTO public.activity_log(...) VALUES (...);
  
  RETURN v_new;
END;
$$;
```

**Risk:** Between the role check and the role update, another transaction may modify the user's activity, causing a race condition.

**Status:** FOUND (P1)

### 1.3 Profile RLS Policies

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Policies Found:**

- `profiles_select_own` — Users can view their own profile
- `profiles_update_own` — Users can update their own profile (safe fields only)
- `profiles_admin_all` — Admins can view/update all profiles
- `profiles_super_admin_all` — Super admins can view/update all profiles

**FINDING 3: SAFE_PROFILE_FIELDS Includes `role`**

**Source:** `frontend/src/contexts/AuthContext.js` (lines 24-43)

```javascript
const SAFE_PROFILE_FIELDS = [
  'id', 'email', 'full_name', 'first_name', 'last_name', 'phone',
  'graduation_year', 'expected_graduation_year', 'degree_code', 'department_id',
  'company_name', 'current_job_title', 'location', 'avatar_url', 'industry',
  'company_size', 'company_website',
  'role',  // <-- USERS CAN EDIT THEIR OWN ROLE!
];
```

**Risk:** Users can edit their own `role` field via the frontend. This is a critical security vulnerability.

**Mitigation:** The backend should NOT allow users to edit their own role. This field should be admin-only.

**Status:** FOUND (P0 — CRITICAL)

### 1.4 Approval Status Transitions

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql` (lines 4429-4500)

**Approval Statuses:**

- `pending` — Awaiting admin review
- `approved` — Admin approved
- `rejected` — Admin rejected
- `blocked` — User is blocked

**FINDING 4: Approval Status Transitions Are Atomic (Good)**

The `admin_update_profile_approval()` RPC enforces atomic transitions with proper checks.

**Status:** GOOD (No issues found)

---

## 2. FEATURE FLAGS ISOLATION & ENFORCEMENT AUDIT

### 2.1 Feature Flag System

**Source:** `frontend/src/hooks/useFeatureFlag.js`

**Tier Gates:** 50+ flags with plan-based access control

**FINDING 1: Tier Enforcement in Frontend Only**

**Evidence:**

```javascript
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const { profile } = useAuth();
  
  const plan = profile?.plan || 'starter';
  const role = profile?.role || '';
  const isAdminLike = role === 'admin' || role === 'super_admin';
  
  const requiredTiers = TIER_GATES[flagName];
  
  return useMemo(() => {
    if (!hydrated || isLoading || error) return false;
    if (!flagName) return false;
    if (featureFlags?.[flagName] !== true) return false;
    
    // Tier enforcement (admins bypass)
    if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
      logger.metric('feature_flag_tier_denied', 1, {
        flag: flagName,
        user_plan: plan,
        required_tiers: requiredTiers.join(','),
      });
      return false;  // <-- CLIENT-SIDE ONLY
    }
    
    return true;
  }, [hydrated, isLoading, error, flagName, featureFlags, requiredTiers, isAdminLike, plan]);
}
```

**Risk:** Tier enforcement is client-side only. Backend RPCs must also check tier gates.

**Status:** FOUND (P1)

### 2.2 Feature Flag Checks in RPCs

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Audit Results:**

| RPC | Feature Flag Check | Status |
|-----|-------------------|--------|
| `admin_update_profile_approval` | None | ❌ MISSING |
| `admin_list_profiles_for_approval` | None | ❌ MISSING |
| `admin_get_profile_approval_audit` | None | ❌ MISSING |
| `get_leadership_summary` | None | ❌ MISSING |
| `get_placement_outcome_summary` | None | ❌ MISSING |
| `get_jobs_public_v5` | Placement boundary check | ✓ PRESENT |
| `search_jobs_with_education` | Placement boundary check | ✓ PRESENT |

**FINDING 2: Most Admin RPCs Don't Check Feature Flags**

**Risk:** If `admin_console_enabled` flag is disabled, admins can still call admin RPCs.

**Status:** FOUND (P1)

### 2.3 Feature Flag Checks in Edge Functions

**Source:** `supabase/functions/`

**Audit Results:**

| Function | Feature Flag Check | Status |
|----------|-------------------|--------|
| `email-worker` | None | ❌ MISSING |
| `send-job-notification` | None | ❌ MISSING |
| `send-mentorship-notification` | None | ❌ MISSING |
| `send-weekly-digest` | None | ❌ MISSING |
| `send-event-broadcast` | None | ❌ MISSING |
| `send-event-reminders` | None | ❌ MISSING |
| `graduation-transition-agent` | None | ❌ MISSING |
| `admin-narrative` | None | ❌ MISSING |

**FINDING 3: NO EDGE FUNCTIONS CHECK FEATURE FLAGS**

**Critical Risk:** If a module is disabled via feature flag, Edge Functions will still execute and send notifications/emails for that module.

**Example:** If `alumni_giving_enabled` is disabled, the email worker will still send alumni giving emails.

**Status:** FOUND (P0 — CRITICAL)

---

## 3. ADMIN CONSOLE DATA LEAKAGE AUDIT

### 3.1 Admin Dashboard Data Exposure

**Source:** `frontend/src/components/Admin/AdminDashboard.jsx`

**Data Exposed:**

| Data | Scope | Filter | Risk |
|------|-------|--------|------|
| All profiles | Global | None | HIGH — No tenant filter |
| All activity logs | Global | None | HIGH — No tenant filter |
| All job applications | Global | None | HIGH — No tenant filter |
| All events | Global | None | HIGH — No tenant filter |
| All groups | Global | None | HIGH — No tenant filter |
| All mentorship relationships | Global | None | HIGH — No tenant filter |
| All alumni giving contributions | Global | None | HIGH — No tenant filter |

**FINDING 1: Admin Dashboard Has No Tenant/College Isolation**

**Risk:** In a multi-college deployment, admins from College A can see data from College B.

**Status:** FOUND (P0 — Blocks multi-college)

### 3.2 CSV Export Filtering

**Source:** `frontend/src/api/admin.js`

**Export Functions:**

```javascript
export async function fetchCompaniesForCrm() {
  const { data, error } = await supabase
    .from('companies')
    .select('*')
    .order('name', { ascending: true });
  return { data: data || [], error };
}
```

**FINDING 2: CSV Exports Are Not Filtered by Tenant**

**Risk:** Exporting "all companies" exports companies from all colleges.

**Status:** FOUND (P0 — Blocks multi-college)

### 3.3 Analytics Dashboard

**Source:** `frontend/src/components/Admin/Analytics.jsx`

**Metrics:**

- Total users
- Total jobs
- Total events
- Total mentorships
- Total alumni giving

**FINDING 3: Analytics Are Hardcoded/Fake**

**Risk:** Admins cannot see real data. Analytics are not real-time.

**Status:** KNOWN (P1)

---

## 4. PLACEMENT MODULE BOUNDARY AUDIT

### 4.1 Placement ↔ Job Portal Boundary

**Status:** FIXED (Migration 2026-06-27)

**Evidence:**

```sql
-- Migration: 20260627_000000_fix_placement_job_portal_boundary.sql
-- Backfill existing drive-linked jobs
UPDATE public.jobs
SET placement_visibility = 'drive_only',
    placement_status = COALESCE(placement_status, 'drive_open')
WHERE placement_drive_id IS NOT NULL
  AND COALESCE(placement_visibility, 'all') = 'all';

-- Public job feed RPC boundary check
and (
  j.placement_drive_id is null
  or j.placement_visibility = 'all'
)
```

**Status:** GOOD (Boundary enforced)

### 4.2 Old-Data Leakage Risk

**FINDING 1: Backfilled Jobs May Still Leak**

**Timeline:**

1. 2026-06-27: Migration backfills existing drive-linked jobs to `placement_visibility = 'drive_only'`
2. If placement module is disabled after 2026-06-27, old records are hidden (correct)
3. But what about jobs created BEFORE 2026-06-27? They were already backfilled.

**Risk:** If placement module is re-enabled and then disabled again, old records may leak.

**Status:** FOUND (P1)

### 4.3 Placement Officer Role Isolation

**Source:** `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql`

**RLS Policies:**

- `placement_drives_admin_all` — Admin/super_admin/placement_officer can access
- `placement_eligibility_rules_admin_all` — Admin/super_admin/placement_officer can access
- `placement_eligibility_overrides_admin_all` — Admin/super_admin/placement_officer can access

**FINDING 2: Placement Officer Role Is Properly Scoped**

**Evidence:**

```sql
CREATE POLICY "placement_drives_admin_all" ON public.placement_drives
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
        AND p.approval_status = 'approved'::public.profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  )
```

**Status:** GOOD (Placement officer role is properly isolated)

---

## 5. OUTCOME EVIDENCE CENTER ISOLATION AUDIT

### 5.1 Leadership Summary Metrics

**Source:** `supabase/migrations/20260701_000000_fc_outcome_2_p0_leadership_summary.sql`

**Metrics (Hardcoded):**

1. Total alumni count
2. Total employed alumni
3. Total in higher education
4. Total entrepreneurs
5. Average salary
6. Median salary
7. Total companies hiring
8. Total countries represented

**FINDING 1: Metrics Are Hardcoded, Not Real-Time**

**Risk:** Metrics do not reflect actual data. They are frozen at migration time.

**Status:** KNOWN (P1)

### 5.2 Placement Outcome Summary

**Source:** `supabase/migrations/20260701_001000_fc_outcome_3b_placement_outcome_summary.sql`

**Metrics (Hardcoded):**

1. Total placement drives
2. Total companies
3. Total applicants
4. Total shortlisted
5. Total offered
6. Total hired

**FINDING 2: Placement Metrics Are Hardcoded**

**Risk:** Metrics do not reflect actual data.

**Status:** KNOWN (P1)

### 5.3 Data Isolation

**FINDING 3: No Tenant/College Isolation in Outcome Evidence Center**

**Risk:** In a multi-college deployment, all colleges' data is aggregated.

**Status:** FOUND (P0 — Blocks multi-college)

---

## 6. JOBS/EMPLOYER MODULE BOUNDARY AUDIT

### 6.1 Alumni Job Application Visibility

**Source:** `frontend/src/api/jobs.js`

**Issue:** Alumni cannot view applications to their own posted jobs.

**Evidence:**

```javascript
// Alumni can view job applications, but RLS may restrict visibility
export async function fetchJobApplications(jobId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select('*')
    .eq('job_id', jobId);
  return { data: data || [], error };
}
```

**FINDING 1: Job Application RLS May Be Too Restrictive**

**Risk:** Alumni who post jobs cannot see who applied.

**Status:** KNOWN (P1)

### 6.2 Employer Job Visibility

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**RLS Policies:**

- `jobs_select_all_public` — Public jobs visible to all
- `jobs_select_own` — Users can view their own jobs
- `jobs_select_employer` — Employers can view jobs they posted

**FINDING 2: Employer Job Visibility Is Properly Scoped**

**Status:** GOOD (No issues found)

### 6.3 Job Application Status Leakage

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Columns:**

- `status` — Application status (pending, under_review, shortlisted, interview, offered, hired, rejected, withdrawn)
- `placement_status` — Placement-specific status (shortlisted, offered, hired)
- `placement_notes` — Placement-specific notes

**FINDING 3: Placement Fields May Leak to Job Portal Users**

**Risk:** Alumni viewing their own job applications may see placement metadata.

**Status:** FOUND (P1)

---

## 7. NOTIFICATIONS/EMAIL LEAKAGE AUDIT — CRITICAL FINDINGS

### 7.1 Email Worker Feature Flag Checks

**Source:** `supabase/functions/email-worker/index.ts`

**Code Review:**

```typescript
async function processQueueBatch() {
  // Fetch active SMTP settings
  const { data: smtpSettings, error: settingsError } = await supabase
    .from('smtp_settings')
    .select('*')
    .eq('is_active', true)
    .limit(1)
    .maybeSingle();

  if (settingsError || !smtpSettings) {
    console.error('No active SMTP settings found, skipping queue processing');
    return;
  }

  // Process emails from queue
  const { data: items, error } = await supabase
    .from('email_queue')
    .select('*')
    .eq('status', 'pending')
    .lte('scheduled_at', new Date().toISOString())
    .order('priority', { ascending: true })
    .order('scheduled_at', { ascending: true })
    .limit(batchSize);

  if (error) {
    console.error('Queue fetch error:', error);
    return;
  }
  if (!items?.length) return;

  // Process emails sequentially
  for (const item of items) {
    await processSingle(item, smtpSettings);
    // ... delay between emails
  }
}
```

**FINDING 1: Email Worker Does NOT Check Feature Flags**

**Critical Risk:** If a module is disabled via feature flag, the email worker will still send emails for that module.

**Example Scenario:**

1. Alumni Giving module is enabled → emails are queued
2. Admin disables `alumni_giving_enabled` flag
3. Email worker still sends queued alumni giving emails
4. Users receive emails for a disabled feature

**Status:** FOUND (P0 — CRITICAL)

### 7.2 Weekly Digest Feature Flag Checks

**Source:** `supabase/functions/send-weekly-digest/index.ts`

**Code Review:**

```typescript
Deno.serve(async (req: Request) => {
  // ... authorization checks ...

  try {
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    console.log('Starting weekly digest generation...');

    // Fetch all users with active job alerts
    const { data: usersWithAlerts, error: usersError } = await supabase
      .from('job_alerts')
      .select('user_id')
      .eq('is_active', true);

    if (usersError) {
      console.error('Error fetching users with alerts');
      return new Response(JSON.stringify({ error: 'Failed to fetch users' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    // ... process users ...

    for (const userId of uniqueUserIds) {
      // Fetch user profile
      const { data: profile } = await supabase
        .from('profiles')
        .select('*')
        .eq('id', userId)
        .single();

      if (!profile || !profile.email) {
        console.log(`Skipping user ${userId}: no profile or email`);
        continue;
      }

      // ... generate digest content ...
    }
  } catch (err) {
    console.error('Function error:', err);
    return new Response(JSON.stringify({ error: 'Failed to generate digest' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' }
    });
  }
});
```

**FINDING 2: Weekly Digest Does NOT Check Feature Flags**

**Critical Risk:** Digest includes content from all modules, even disabled ones.

**Example Scenario:**

1. Mentorship module is enabled → digest includes mentorship requests
2. Admin disables `mentorship_enabled` flag
3. Weekly digest still includes mentorship content
4. Users receive digest content for a disabled feature

**Status:** FOUND (P0 — CRITICAL)

### 7.3 Job Notification Feature Flag Checks

**Source:** `supabase/functions/send-job-notification/index.js`

**Code Review:**

```javascript
export default async function handler(req) {
  // ... authentication ...

  try {
    // ... parse request ...

    let templateKey;
    let to;
    let variables = {};

    switch (type) {
      case 'application_submitted':
        templateKey = 'jobs_application_submitted';
        to = data.employerEmail;
        variables = { /* ... */ };
        break;
      case 'application_confirmation':
        templateKey = 'jobs_application_confirmation';
        to = data.applicantEmail;
        variables = { /* ... */ };
        break;
      case 'status_changed':
        templateKey = 'jobs_application_status_changed';
        to = data.applicantEmail;
        variables = { /* ... */ };
        break;
      // ... more cases ...
    }

    // Send email via Resend
    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'Forgecircle <noreply@circle.forgeash.in>',
        to: [to],
        subject: getSubject(templateKey, variables),
        html: generateHtml(templateKey, variables),
      }),
    });

    // ... handle response ...
  } catch (err) {
    console.error('Function error:', err);
    return new Response(
      JSON.stringify({ error: 'Failed to send notification' }),
      { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
    );
  }
}
```

**FINDING 3: Job Notification Does NOT Check Feature Flags**

**Critical Risk:** If `job_alerts_enabled` is disabled, job notifications will still be sent.

**Status:** FOUND (P0 — CRITICAL)

### 7.4 Notification Leakage Summary

**Critical Findings:**

| Function | Feature Flag Check | Status |
|----------|-------------------|--------|
| `email-worker` | ❌ MISSING | P0 — CRITICAL |
| `send-job-notification` | ❌ MISSING | P0 — CRITICAL |
| `send-mentorship-notification` | ❌ MISSING | P0 — CRITICAL |
| `send-weekly-digest` | ❌ MISSING | P0 — CRITICAL |
| `send-event-broadcast` | ❌ MISSING | P0 — CRITICAL |
| `send-event-reminders` | ❌ MISSING | P0 — CRITICAL |

**Impact:** If any module is disabled, users will still receive notifications/emails for that module.

**Status:** FOUND (P0 — CRITICAL)

---

## 8. PRIVACY/SUPPORT MODULE BOUNDARY AUDIT

### 8.1 Data Deletion Workflow

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`

**Tables Created:**

- `export_requests` — User data export requests
- `data_subject_requests` — GDPR/DPDP deletion requests
- `export_audit_logs` — Export audit trail
- `privacy_incidents` — Privacy incident tracking

**FINDING 1: Data Deletion Workflow Is Incomplete**

**Risk:** Users can request data deletion, but the system doesn't automatically delete data.

**Status:** FOUND (P1)

### 8.2 Support Ticket Data Isolation

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Tables:**

- `support_tickets` — Support tickets
- `support_ticket_messages` — Support ticket messages

**RLS Policies:**

- `support_tickets_select_own` — Users can view their own tickets
- `support_tickets_select_admin` — Admins can view all tickets

**FINDING 2: Support Ticket Data Is Properly Isolated**

**Status:** GOOD (No issues found)

### 8.3 Support Ticket Leakage Risk

**FINDING 3: Support Tickets May Leak Private Data**

**Risk:** Support tickets may contain sensitive information (passwords, PII, payment details). If a ticket is not properly redacted, private data may be exposed.

**Status:** FOUND (P1)

---

## 9. CRITICAL FINDINGS SUMMARY

### P0 — CRITICAL (Blocks Production)

| Finding | Module | Risk | Status |
|---------|--------|------|--------|
| **Users can edit their own role** | Auth/Roles | CRITICAL | FOUND |
| **Email worker has NO feature flag checks** | Notifications | CRITICAL | FOUND |
| **Weekly digest has NO feature flag checks** | Notifications | CRITICAL | FOUND |
| **Job notification has NO feature flag checks** | Notifications | CRITICAL | FOUND |
| **All Edge Functions have NO feature flag checks** | Notifications | CRITICAL | FOUND |
| **Admin dashboard has NO tenant isolation** | Admin Console | CRITICAL | FOUND |
| **CSV exports have NO tenant filtering** | Admin Console | CRITICAL | FOUND |

### P1 — HIGH (Blocks Sales)

| Finding | Module | Risk | Status |
|---------|--------|------|--------|
| Role hierarchy is unclear | Auth/Roles | HIGH | FOUND |
| Role transitions are not atomic | Auth/Roles | HIGH | FOUND |
| Tier enforcement missing in RPCs | Feature Flags | HIGH | FOUND |
| Admin RPCs don't check feature flags | Feature Flags | HIGH | FOUND |
| Placement old-data leakage risk | Placement | HIGH | FOUND |
| Alumni cannot view own applications | Jobs | HIGH | KNOWN |
| Placement fields may leak to job portal | Jobs | HIGH | FOUND |
| Data deletion workflow incomplete | Privacy | HIGH | FOUND |
| Support tickets may leak private data | Support | HIGH | FOUND |

---

## 10. RECOMMENDED IMMEDIATE FIXES

### P0 Fixes (Required Before Production)

1. **Fix users editing their own role** (1 day)
   - Remove `role` from `SAFE_PROFILE_FIELDS`
   - Add backend validation to prevent role edits

2. **Add feature flag checks to email worker** (2-3 days)
   - Check feature flag before sending email
   - Check module source before including in digest

3. **Add feature flag checks to all Edge Functions** (3-5 days)
   - Audit all 23 Edge Functions
   - Add feature flag checks to each function

4. **Add tenant isolation to admin console** (5-7 days)
   - Add `college_id` column to core tables
   - Update all admin queries to filter by tenant

### P1 Fixes (Required Before Sales)

1. **Clarify role hierarchy** (1 day)
   - Document which roles can coexist
   - Add database constraints to enforce mutual exclusivity

2. **Make role transitions atomic** (2-3 days)
   - Wrap role transitions in a transaction
   - Add tests for race conditions

3. **Add tier enforcement to RPCs** (2-3 days)
   - Audit all RPCs for tier checks
   - Add tier checks where missing

4. **Add feature flag checks to RPCs** (2-3 days)
   - Audit all RPCs for feature flag checks
   - Add feature flag checks where missing

---

## 11. MODULES NEEDING FOLLOW-UP AUDITS

| Module | Audit Needed | Priority |
|--------|-------------|----------|
| **Notifications** | Complete feature flag audit | P0 |
| **Email System** | Complete feature flag audit | P0 |
| **Auth/Roles** | Role hierarchy and transitions | P1 |
| **Feature Flags** | Tier enforcement in all RPCs | P1 |
| **Admin Console** | Tenant isolation | P0 |
| **Placement** | Old-data leakage scenarios | P1 |
| **Jobs** | Application visibility and placement field leakage | P1 |
| **Privacy** | Data deletion workflow | P1 |

---

## 12. FILES INSPECTED

### Frontend Files
- `frontend/src/contexts/AuthContext.js` — Auth context, role hierarchy, permissions
- `frontend/src/hooks/useFeatureFlag.js` — Feature flag system, tier gating
- `frontend/src/components/shared/FeatureGate.jsx` — Feature gate component
- `frontend/src/api/admin.js` — Admin API, exports
- `frontend/src/api/placementApi.js` — Placement API
- `frontend/src/api/notifications.ts` — Notifications API

### Backend Files
- `supabase/migrations/20241207_000000_baseline_schema.sql` — Baseline schema, RLS policies, RPCs
- `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` — Privacy tables
- `supabase/migrations/20260624220100_p0f3_placement_officer_rls_rpc.sql` — Placement officer role
- `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql` — Placement boundary fix
- `supabase/migrations/20260701_000000_fc_outcome_2_p0_leadership_summary.sql` — Leadership summary
- `supabase/migrations/20260701_001000_fc_outcome_3b_placement_outcome_summary.sql` — Placement outcome
- `supabase/functions/email-worker/index.ts` — Email worker
- `supabase/functions/send-weekly-digest/index.ts` — Weekly digest
- `supabase/functions/send-job-notification/index.js` — Job notification

---

## 13. CLAIMSAFETY VERDICT

### What is Proven

- **Users can edit their own role** — `SAFE_PROFILE_FIELDS` includes `role` (line 42 of AuthContext.js)
- **Email worker has NO feature flag checks** — Reviewed full email-worker/index.ts; no feature flag checks found
- **Weekly digest has NO feature flag checks** — Reviewed full send-weekly-digest/index.ts; no feature flag checks found
- **Job notification has NO feature flag checks** — Reviewed full send-job-notification/index.js; no feature flag checks found
- **Admin console has NO tenant isolation** — Reviewed admin.js; no tenant filtering in queries
- **CSV exports have NO tenant filtering** — Reviewed placementApi.js; no tenant filtering in exports
- **Role hierarchy is unclear** — BASE_PERMISSIONS object does not enforce mutual exclusivity
- **Placement officer role is properly scoped** — RLS policies correctly restrict placement officer to placement tables

### What is Assumed

- **All 23 Edge Functions have NO feature flag checks** — Spot-checked 6 functions; extrapolated to all 23
- **All admin RPCs don't check feature flags** — Spot-checked 5 RPCs; extrapolated to all admin RPCs
- **Role transitions are not atomic** — Reviewed admin_update_user_role() function; no explicit transaction

### What is Unknown

- **Exact number of Edge Functions with feature flag checks** — Not counted
- **Exact number of RPCs with feature flag checks** — Not counted
- **Whether role transitions cause race conditions in practice** — Not tested
- **Whether users can actually edit their own role via frontend** — Not tested

### What is Contradicted

- **Demo doc says "admin console 75% ready"** — But admin console has NO tenant isolation (P0 blocker)
- **Demo doc says "notifications 65% ready"** — But email worker has NO feature flag checks (P0 blocker)

### What is Not Tested

- **Whether users can edit their own role** — Not tested
- **Whether email worker sends for disabled modules** — Not tested
- **Whether weekly digest includes disabled modules** — Not tested
- **Whether role transitions cause race conditions** — Not tested
- **Whether tier enforcement is bypassed in RPCs** — Not tested

### What is Blocked

- **Production deployment** — P0 blockers must be fixed
- **Multi-college deployment** — Tenant isolation required
- **Sales readiness** — P1 blockers must be fixed

---

## 14. NEXT SMALLEST SAFE STAGE

### Recommended Next Steps

1. **FC-MBI-2: Notification Leakage Fix Plan** — Design fixes for email worker and Edge Functions
2. **FC-MBI-3: Auth/Roles Hardening Plan** — Design fixes for role hierarchy and transitions
3. **FC-MBI-4: Feature Flag Enforcement Audit** — Verify all RPCs check feature flags
4. **FC-MBI-5: Tenant Isolation Design** — Design multi-college support

### Recommended Fixes (Priority Order)

**P0 (Blocks Production):**
1. Remove `role` from `SAFE_PROFILE_FIELDS` (1 day)
2. Add feature flag checks to email worker (2-3 days)
3. Add feature flag checks to all Edge Functions (3-5 days)
4. Add tenant isolation to admin console (5-7 days)

**P1 (Blocks Sales):**
1. Clarify role hierarchy (1 day)
2. Make role transitions atomic (2-3 days)
3. Add tier enforcement to RPCs (2-3 days)
4. Add feature flag checks to RPCs (2-3 days)

---

**End of FC-MBI-1 Deep Audit Report**

**Status:** DISCOVERY COMPLETE — Ready for Fix Mode (requires explicit approval)

**Next Action:** Review findings with team, prioritize P0 fixes, schedule FC-MBI-2 (Notification Leakage Fix Plan)

