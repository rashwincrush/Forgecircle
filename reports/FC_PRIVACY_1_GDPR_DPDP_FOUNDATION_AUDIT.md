# FC-PRIVACY-1 — GDPR/DPDP Privacy Foundation Audit

**Status:** DISCOVERY MODE ONLY — No legal claims, no compliance guarantees  
**Date:** 2026-07-02  
**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Branch:** local-source-of-truth-2026-06-25  
**Personas:** @SecurityAudit + @DatabaseRLS + @QAEngineer + @DocumentationOS  
**Mode:** Discovery Mode — Audit privacy infrastructure against GDPR/DPDP-inspired requirements

---

## EXECUTIVE SUMMARY

This discovery audit examines the privacy infrastructure of the Alumni-Standalone platform against GDPR/DPDP-inspired requirements. Key findings:

| Area | Status | Finding | Severity |
|------|--------|---------|----------|
| **Consent Management** | ✓ PARTIAL | Tables created; UI not fully implemented | P1 |
| **Privacy Notices** | ⚠️ DRAFT | Privacy policy is draft placeholder; not legal | P0 |
| **Data Export** | ✓ PARTIAL | Export RPC exists; no actual data export | P1 |
| **Data Deletion** | ⚠️ PARTIAL | Deletion workflow incomplete | P1 |
| **Data Retention** | ✓ PARTIAL | Retention policies table created; not enforced | P1 |
| **Audit Logs** | ✓ GOOD | Export audit logs immutable; comprehensive | GOOD |
| **Child/Student Data** | ❌ NOT READY | No age verification; no parental consent | P0 |
| **Sub-Processors** | ✓ PARTIAL | Registry table created; not populated | P1 |
| **Cookie Consent** | ✓ PARTIAL | Banner exists; stored in localStorage only | P1 |
| **Support Tickets** | ⚠️ AT RISK | May contain PII; no automatic redaction | P1 |
| **Media Storage** | ⚠️ AT RISK | No automatic deletion on user removal | P1 |
| **Admin Exports** | ⚠️ AT RISK | No tenant isolation; exports unfiltered | P0 |

---

## 1. CONSENT MANAGEMENT & PRIVACY NOTICES

### 1.1 Privacy Consent Tables

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`

**Tables Created:**

1. **`privacy_consents`** — Granular per-user consents
   - `user_id` — User who gave consent
   - `consent_type` — Type of consent (terms, privacy_policy, cookies, analytics, marketing, third_party_integrations, directory_visibility, communications)
   - `granted` — Boolean consent status
   - `consent_version` — Version of policy
   - `source` — Where consent was given
   - `created_at`, `updated_at` — Timestamps

2. **`consent_versions`** — Published versions of policies
   - `policy_type` — Type (privacy, terms, cookies, dpa, retention)
   - `version` — Version number
   - `published_at` — When published
   - `is_active` — Active flag
   - `summary` — Policy summary

3. **`cookie_consent_logs`** — Cookie consent choices
   - `user_id` — User (nullable for anonymous)
   - `anonymous_session_id` — Session ID for anonymous users
   - `consent_version` — Consent version
   - `categories_accepted` — Array of accepted categories
   - `categories_rejected` — Array of rejected categories
   - `ip_address_hash` — Hashed IP (not raw)
   - `user_agent_hash` — Hashed user agent (not raw)

**Status:** GOOD (Tables exist with proper design)

### 1.2 Privacy Policy

**Source:** `frontend/src/pages/PrivacyPolicy.js`

**Current Status:** DRAFT PLACEHOLDER

**Key Finding 1: Privacy Policy Is Not Legal**

**Evidence:**

```javascript
const sections = [
  {
    title: '1. Introduction',
    content: 'This Privacy Policy describes how the alumni platform collects, uses, stores, and protects your personal information. This policy is currently under review by the compliance/legal team and has not been finalized. The platform is not yet GDPR or DPDP compliant and should not be used for regulated personal data until legal approval is complete.',
  },
  // ... more sections ...
];
```

**Status:** FOUND (P0 — Not legal; not compliant)

### 1.3 Cookie Consent Banner

**Source:** `frontend/src/components/Privacy/CookieConsentBanner.jsx`

**Current Implementation:**

```javascript
const CookieConsentBanner = () => {
  const cookieConsentEnabled = useFeatureFlag('cookie_consent_enabled');
  const [dismissed, setDismissed] = useState(
    () => localStorage.getItem(STORAGE_KEY) !== null
  );

  const handleAccept = () => {
    localStorage.setItem(STORAGE_KEY, 'accepted');
    setDismissed(true);
  };

  const handleDecline = () => {
    localStorage.setItem(STORAGE_KEY, 'declined');
    setDismissed(true);
  };
  // ...
};
```

**FINDING 2: Cookie Consent Stored in localStorage Only**

**Risk:** Consent choices are stored in browser localStorage, not in database. If user clears cache, consent is lost.

**Status:** FOUND (P1)

### 1.4 Consent RLS Policies

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` (lines 356-373)

**Policies:**

- `privacy_consents_select_own_or_super_admin` — Users can view own consents
- `privacy_consents_insert_own` — Users can create own consents
- `privacy_consents_update_own` — Users can update own consents

**Status:** GOOD (RLS properly enforced)

---

## 2. DATA EXPORT & DELETION WORKFLOWS

### 2.1 Data Export Request System

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`

**Tables:**

1. **`export_requests`** — Admin/PO export requests
   - `requester_id` — Who requested
   - `module` — Which module (jobs, events, etc.)
   - `scope` — Scope of export (all, filtered, etc.)
   - `reason` — Why exporting
   - `filters` — JSONB filters
   - `status` — pending/approved/rejected/executed/expired
   - `approved_by` — Super admin who approved
   - `file_path` — Where file is stored
   - `expires_at` — When export expires

2. **`export_audit_logs`** — Immutable audit trail
   - `actor_id` — Who performed action
   - `action` — requested/approved/rejected/executed/downloaded/expired/denied
   - `module` — Which module
   - `export_scope` — Scope of export
   - `approval_status` — Approval status
   - `metadata` — JSONB metadata

**Status:** GOOD (Export infrastructure exists)

### 2.2 Export RPC Functions

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` (lines 487-550)

**Functions:**

1. **`request_module_export()`** — Admin/PO requests export
   - Checks role (admin/super_admin/placement_officer only)
   - Prevents full contact database export
   - Creates export_requests record
   - Logs to export_audit_logs

2. **`execute_approved_export()`** — Super admin executes export
   - Checks super_admin role only
   - Enforces rate limiting (10 exports per 24 hours)
   - Logs denial attempts
   - Returns deferred status (no actual data)

**FINDING 1: Export Functions Don't Return Actual Data**

**Evidence:**

```sql
RETURN jsonb_build_object(
  'success', true,
  'status', 'EXPORT_EXECUTION_DEFERRED',
  'message', 'Export execution is deferred to a later phase. No raw data was returned.',
  'request_id', p_request_id
);
```

**Risk:** Export system is a placeholder. Actual data export is not implemented.

**Status:** FOUND (P1)

### 2.3 Data Deletion Workflow

**Status:** ❌ NOT FULLY IMPLEMENTED

**Missing Capability:** No automatic deletion of user data when user requests deletion.

**Current State:**

- `data_subject_requests` table exists
- Users can request deletion
- No automated deletion workflow

**FINDING 2: Deletion Workflow Incomplete**

**Risk:** Users can request deletion, but system doesn't automatically delete their data.

**Status:** FOUND (P1)

### 2.4 Data Subject Rights

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` (lines 116-128)

**Supported Request Types:**

- `access` — Right to access data
- `correction` — Right to correct data
- `deletion` — Right to be forgotten
- `portability` — Right to data portability
- `restriction` — Right to restrict processing
- `objection` — Right to object
- `withdraw_consent` — Right to withdraw consent

**Status:** GOOD (Request types defined)

---

## 3. DATA RETENTION & PURGE POLICIES

### 3.1 Retention Policies Table

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` (lines 188-202)

**Schema:**

```sql
CREATE TABLE IF NOT EXISTS public.retention_policies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  module TEXT NOT NULL UNIQUE,
  retention_period TEXT NOT NULL,
  deletion_action TEXT NOT NULL,
  legal_basis TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**FINDING 1: Retention Policies Not Enforced**

**Risk:** Policies table exists but no cron job or trigger to automatically delete old data.

**Status:** FOUND (P1)

### 3.2 Retention Policy Examples

**Missing Data:**

- No retention policies have been created
- No deletion schedules defined
- No automated purge jobs

**Status:** FOUND (P1)

---

## 4. PRIVACY AUDIT LOGS & TRACKING

### 4.1 Export Audit Logs

**Status:** ✓ GOOD

**Features:**

- Immutable (cannot be updated or deleted by non-super-admin)
- Comprehensive tracking of all export actions
- Includes denial attempts
- Rate limiting enforced

**Trigger Protection:**

```sql
CREATE OR REPLACE FUNCTION public.prevent_export_audit_log_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  IF NOT public.is_super_admin(auth.uid()) THEN
    RAISE EXCEPTION 'export_audit_logs is immutable for non-super-admin users';
  END IF;
  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;
```

**Status:** GOOD (Immutable audit logs)

### 4.2 Activity Logging

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Table:** `activity_log`

**Tracked Events:**

- User login/logout
- Profile updates
- Job applications
- Event RSVPs
- Group memberships
- Mentorship requests
- Admin actions

**Status:** GOOD (Activity logging exists)

---

## 5. CHILD/STUDENT DATA HANDLING

### 5.1 Age Verification

**Status:** ❌ NOT IMPLEMENTED

**Missing:**

- No age field in profiles table
- No age verification during registration
- No parental consent workflow
- No special handling for minors

**FINDING 1: No Age Verification**

**Risk:** Platform may be collecting data from minors without parental consent.

**Status:** FOUND (P0)

### 5.2 Student Role

**Current State:**

- `student` role exists
- No distinction between adult students and minors
- No parental consent required

**FINDING 2: Student Data Not Protected**

**Risk:** Students (who may be minors) are treated same as adults.

**Status:** FOUND (P0)

### 5.3 Parental Consent

**Status:** ❌ NOT IMPLEMENTED

**Missing:**

- No parental consent table
- No guardian contact information
- No parental approval workflow
- No special data restrictions for minors

**Status:** FOUND (P0)

---

## 6. SUB-PROCESSORS & THIRD-PARTY INTEGRATIONS

### 6.1 Sub-Processor Registry

**Source:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` (lines 169-182)

**Schema:**

```sql
CREATE TABLE IF NOT EXISTS public.sub_processors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT,
  location TEXT,
  dpa_url TEXT,
  dpa_signed BOOLEAN NOT NULL DEFAULT false,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**FINDING 1: Sub-Processor Registry Empty**

**Risk:** No sub-processors have been registered. Cannot audit third-party data processing.

**Status:** FOUND (P1)

### 6.2 Third-Party Integrations

**Identified Integrations:**

1. **Supabase** — Database and auth
2. **Resend** — Email service
3. **Groq** — AI service (for profile genie)
4. **Sentry** — Error tracking
5. **Google Analytics** — Analytics (if enabled)
6. **Stripe** — Payments (if enabled)

**FINDING 2: No DPA Documentation**

**Risk:** No Data Processing Agreements with third parties.

**Status:** FOUND (P0)

---

## 7. COOKIE CONSENT & TRACKING

### 7.1 Cookie Consent Banner

**Status:** ✓ PARTIAL

**Features:**

- Feature flag controlled (`cookie_consent_enabled`)
- Accept/Decline buttons
- Link to privacy policy
- Dismissible

**Limitations:**

- Consent stored in localStorage only
- Not persisted to database
- No granular cookie categories
- No cookie preference management

**Status:** FOUND (P1)

### 7.2 Tracking Technologies

**Identified:**

- Google Analytics (if enabled)
- Sentry error tracking
- Session cookies (Supabase)
- localStorage (for preferences)

**FINDING 1: No Tracking Consent Verification**

**Risk:** Tracking may occur before user consents.

**Status:** FOUND (P1)

---

## 8. SUPPORT TICKETS & PII HANDLING

### 8.1 Support Ticket System

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Tables:**

1. **`support_tickets`** — Support tickets
   - `user_id` — User who created ticket
   - `subject` — Ticket subject
   - `description` — Ticket description
   - `status` — Status (open, in_progress, resolved, closed)
   - `severity` — Severity (low, medium, high, critical)
   - `assigned_to` — Admin assigned to ticket

2. **`support_ticket_messages`** — Messages in tickets
   - `ticket_id` — Parent ticket
   - `sender_id` — Who sent message
   - `sender_role` — Role of sender (user, admin, system)
   - `body` — Message body
   - `is_internal` — Internal note flag
   - `attachment_paths` — Attached files

**FINDING 1: Support Tickets May Contain PII**

**Risk:** Users may include passwords, payment info, or other sensitive data in support tickets.

**Status:** FOUND (P1)

### 8.2 Support Ticket RLS

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Policies:**

- Users can view own tickets
- Admins can view all tickets
- Users can only add non-internal messages to own tickets
- Admins can add internal or public messages

**FINDING 2: No Automatic PII Redaction**

**Risk:** Sensitive data in tickets is not automatically redacted.

**Status:** FOUND (P1)

### 8.3 Support Ticket Retention

**Status:** ❌ NOT IMPLEMENTED

**Missing:**

- No automatic deletion of old tickets
- No PII purge policy
- No ticket archival

**Status:** FOUND (P1)

---

## 9. MEDIA STORAGE & DELETION

### 9.1 Media Storage

**Identified Storage Buckets:**

1. **`avatars`** — User profile pictures
2. **`resumes`** — Resume files
3. **`event_images`** — Event photos
4. **`group_images`** — Group photos
5. **`company_logos`** — Company logos

**FINDING 1: No Automatic Deletion on User Removal**

**Risk:** When user is deleted, their media files remain in storage.

**Status:** FOUND (P1)

### 9.2 Media Cleanup

**Status:** ❌ NOT IMPLEMENTED

**Missing:**

- No trigger to delete media when user is deleted
- No orphaned file cleanup job
- No storage quota enforcement

**Status:** FOUND (P1)

---

## 10. ADMIN EXPORTS & DATA ACCESS

### 10.1 Admin Export Capabilities

**Current State:**

- Admins can request exports
- Super admins can approve/execute exports
- Exports are logged

**FINDING 1: No Tenant Isolation in Exports**

**Risk:** Admins can export all data globally. In multi-college deployment, College A admin can export College B data.

**Status:** FOUND (P0)

### 10.2 Export Filtering

**Current State:**

- Exports can include filters (JSONB)
- No validation of filters
- No automatic tenant filtering

**FINDING 2: Export Filters Not Validated**

**Risk:** Admins could craft filters to bypass intended restrictions.

**Status:** FOUND (P1)

---

## 11. CRITICAL GAPS SUMMARY

### P0 — BLOCKS COMPLIANCE

| Gap | Impact | Status |
|-----|--------|--------|
| **Privacy policy not legal** | Cannot claim GDPR/DPDP compliance | FOUND |
| **No age verification** | May collect minor data without consent | FOUND |
| **No parental consent** | Non-compliant with child data protection | FOUND |
| **No DPA with sub-processors** | GDPR/DPDP violation | FOUND |
| **No tenant isolation in exports** | Multi-college data leakage | FOUND |
| **Actual data export not implemented** | Cannot fulfill data portability rights | FOUND |

### P1 — BLOCKS ENTERPRISE

| Gap | Impact | Status |
|-----|--------|--------|
| **Deletion workflow incomplete** | Cannot fulfill right to be forgotten | FOUND |
| **Retention policies not enforced** | Cannot comply with retention requirements | FOUND |
| **Cookie consent in localStorage only** | Consent not persisted | FOUND |
| **Support tickets may contain PII** | PII exposure risk | FOUND |
| **No automatic media deletion** | Orphaned files remain | FOUND |
| **Sub-processor registry empty** | Cannot audit third-party processing | FOUND |
| **No tracking consent verification** | May violate cookie laws | FOUND |
| **Export filters not validated** | Admins could bypass restrictions | FOUND |

---

## 12. FEATURE FLAGS

**Privacy-Related Feature Flags:**

```sql
INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('privacy_center_enabled', false),
  ('export_control_enabled', false),
  ('breach_workflow_enabled', false),
  ('daily_security_health_report_enabled', false),
  ('cookie_consent_enabled', false),
  ('gdpr_rights_enabled', false),
  ('consent_management_enabled', false),
  ('subprocessor_registry_enabled', false),
  ('retention_policy_enabled', false),
  ('export_rate_limit_enabled', false),
  ('export_daily_limit_super_admin', false);
```

**Status:** All disabled by default

---

## 13. CLAIMSAFETY VERDICT

### What is Proven

- **Privacy policy is draft** — Explicitly states "not yet GDPR or DPDP compliant"
- **Consent tables exist** — `privacy_consents`, `consent_versions`, `cookie_consent_logs` created
- **Export audit logs immutable** — Trigger prevents non-super-admin mutations
- **No age verification** — No age field in profiles; no age checks in code
- **No parental consent** — No parental consent table or workflow
- **Cookie consent in localStorage** — Stored in browser, not database
- **Support tickets may contain PII** — No automatic redaction
- **Media not auto-deleted** — No trigger to delete when user removed
- **No DPA documentation** — No sub-processors registered
- **Actual data export not implemented** — RPC returns "EXPORT_EXECUTION_DEFERRED"

### What is Assumed

- **Deletion workflow incomplete** — No automated deletion found; assumed not implemented
- **Retention policies not enforced** — Table exists but no cron job found; assumed not implemented
- **Tracking consent not verified** — No checks found; assumed not implemented
- **Export filters not validated** — No validation logic found; assumed not implemented

### What is Unknown

- **Whether privacy policy will be updated** — Depends on legal team
- **Whether GDPR/DPDP compliance is planned** — Not stated in code
- **Whether actual data export will be implemented** — Marked as "deferred phase"
- **Whether child data protection is planned** — Not mentioned

### What is Contradicted

- None found

### What is Not Tested

- **Privacy policy compliance** — Not tested
- **Consent workflows** — Not tested
- **Data export functionality** — Not tested
- **Data deletion workflows** — Not tested
- **Retention policy enforcement** — Not tested
- **Cookie consent persistence** — Not tested
- **PII redaction in support tickets** — Not tested
- **Media cleanup on user deletion** — Not tested

### What is Blocked

- **GDPR/DPDP compliance** — Blocked by privacy policy, age verification, parental consent, DPA
- **Data portability rights** — Blocked by incomplete data export
- **Right to be forgotten** — Blocked by incomplete deletion workflow
- **Multi-college deployment** — Blocked by no tenant isolation in exports
- **Child data protection** — Blocked by no age verification or parental consent

---

## 14. RECOMMENDED IMMEDIATE ACTIONS

### P0 Fixes (Required Before Any Compliance Claim)

1. **Legal Review of Privacy Policy** (5-10 days)
   - Engage legal/compliance team
   - Draft GDPR/DPDP-compliant policy
   - Publish final version

2. **Age Verification & Parental Consent** (5-7 days)
   - Add age field to profiles
   - Implement age verification during registration
   - Create parental consent workflow
   - Restrict minor data collection

3. **DPA Documentation** (3-5 days)
   - Create DPA with each sub-processor
   - Populate sub_processors registry
   - Document data flows

4. **Tenant Isolation in Exports** (2-3 days)
   - Add college_id filter to export queries
   - Validate export filters
   - Test multi-college isolation

5. **Actual Data Export Implementation** (5-7 days)
   - Implement data export RPC
   - Return actual user data (not deferred)
   - Implement data portability format (JSON/CSV)

### P1 Fixes (Required Before Sales)

1. **Deletion Workflow** (3-5 days)
   - Implement automatic data deletion
   - Delete media files
   - Delete related records
   - Log deletion for audit

2. **Retention Policy Enforcement** (2-3 days)
   - Create cron job to purge old data
   - Implement retention schedule
   - Log purged records

3. **Cookie Consent Persistence** (1-2 days)
   - Store consent in database
   - Sync with cookie_consent_logs
   - Verify consent before tracking

4. **Support Ticket PII Handling** (2-3 days)
   - Implement automatic PII redaction
   - Add PII detection
   - Alert admins of sensitive data

5. **Media Cleanup** (1-2 days)
   - Add trigger to delete media on user removal
   - Implement orphaned file cleanup
   - Test cleanup on user deletion

---

## 15. FILES INSPECTED

### Backend Files
- `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` — Privacy tables, RLS, RPCs
- `supabase/migrations/20260622090026_p0b2_export_hardening.sql` — Export hardening
- `supabase/migrations/20241207_000000_baseline_schema.sql` — Support tickets, activity logs

### Frontend Files
- `frontend/src/components/Privacy/CookieConsentBanner.jsx` — Cookie consent UI
- `frontend/src/pages/PrivacyPolicy.js` — Privacy policy page
- `frontend/src/pages/TermsOfService.js` — Terms of service page

---

## 16. NEXT SMALLEST SAFE STAGE

### Recommended Next Steps

1. **FC-PRIVACY-2: Legal Privacy Policy Review** — Engage legal team for GDPR/DPDP compliance
2. **FC-PRIVACY-3: Age Verification & Parental Consent Design** — Design child data protection
3. **FC-PRIVACY-4: Data Export Implementation** — Implement actual data export functionality
4. **FC-PRIVACY-5: Deletion Workflow Implementation** — Implement right to be forgotten

---

**End of FC-PRIVACY-1 Audit Report**

**Status:** DISCOVERY COMPLETE — Ready for Fix Mode (requires explicit approval)

**Next Action:** Engage legal team for privacy policy review; prioritize P0 fixes before any compliance claims

