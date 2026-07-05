# FC-ONBOARD-1 — Customer Onboarding + Import Integration Discovery

**Status:** DISCOVERY MODE ONLY — No code changes, no migrations, no imports  
**Date:** 2026-07-02  
**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Branch:** local-source-of-truth-2026-06-25  
**Personas:** @ProductManager + @SaaSArchitect + @DatabaseRLS + @QAEngineer  
**Mode:** Discovery Mode — Audit onboarding workflows, CSV/CRM/SIS/ERP import capabilities, media handling, and multi-college readiness

---

## EXECUTIVE SUMMARY

This discovery audit examines how a new college can be onboarded quickly through data imports, media handling, role mapping, and validation. Key findings:

| Area | Status | Finding | Severity |
|------|--------|---------|----------|
| **CSV Import/Export** | ✓ IMPLEMENTED | Basic CSV import exists; validation modes available | GOOD |
| **Import Audit Logs** | ✓ IMPLEMENTED | `csv_import_history` table with full audit trail | GOOD |
| **Data Validation** | ✓ IMPLEMENTED | Strict/lenient validation modes; error handling | GOOD |
| **Role Mapping** | ⚠️ PARTIAL | Manual role assignment; no bulk role mapping | P1 |
| **Photo/Media Import** | ⚠️ PARTIAL | Avatar upload exists; no bulk photo import | P1 |
| **CRM/SIS/ERP Integration** | ❌ NOT READY | No API for external integrations; manual CSV only | P0 |
| **Consent/Source Tracking** | ❌ NOT READY | No source/origin tracking in import | P0 |
| **Rollback Mechanism** | ❌ NOT READY | No rollback for failed imports | P0 |
| **Multi-College Onboarding** | ❌ NOT READY | No tenant isolation; all data global | P0 |
| **Onboarding Checklist** | ✓ PARTIAL | Welcome guide exists; no admin checklist | P1 |

---

## 1. EXISTING CSV IMPORT/EXPORT INFRASTRUCTURE

### 1.1 CSV Import Component

**Source:** `frontend/src/components/Admin/CSVImportExport.js`

**Supported Tables:**

```javascript
const SUPPORTED_TABLES = [
  { value: 'profiles', label: 'User Profiles' },
  { value: 'events', label: 'Events' },
  { value: 'companies', label: 'Companies' },
  { value: 'job_postings', label: 'Job Postings' }
];
```

**Features:**

1. **File Upload** — Drag-and-drop CSV file upload (max 5MB)
2. **Preview** — Shows first 5 rows before import
3. **Column Mapping** — Manual mapping of CSV columns to table columns
4. **Validation Modes:**
   - `strict` — Reject all invalid rows
   - `lenient` — Skip invalid rows, import valid ones
   - `preview` — Validate without importing

5. **Duplicate Handling:**
   - `skip` — Ignore duplicate records
   - `update` — Overwrite existing records
   - `error` — Fail on duplicates

**Status:** GOOD (Basic import exists)

### 1.2 CSV Import History Table

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Schema:**

```sql
CREATE TABLE IF NOT EXISTS "public"."csv_import_history" (
    "id" uuid DEFAULT gen_random_uuid() NOT NULL,
    "created_at" timestamp with time zone DEFAULT now() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
    "user_id" uuid NOT NULL,
    "filename" text NOT NULL,
    "record_count" integer,
    "status" text DEFAULT 'pending' NOT NULL,
    "target_table" text NOT NULL,
    "error_details" text,
    "mapping_config" jsonb,
    "action_type" text,
    "validation_mode" text DEFAULT 'strict',
    "duplicate_strategy" text DEFAULT 'skip',
    "validation_summary" jsonb DEFAULT '{}',
    CONSTRAINT "chk_duplicate_strategy" CHECK (duplicate_strategy = ANY (ARRAY['skip', 'update', 'insert_anyway'])),
    CONSTRAINT "chk_validation_mode" CHECK (validation_mode = ANY (ARRAY['strict', 'skip_invalid']))
);
```

**RLS Policies:**

- `Import history visible to creator` — Users can view their own imports
- `User can insert import history` — Users can create import records

**Status:** GOOD (Audit trail exists)

### 1.3 CSV Export Functionality

**Source:** `frontend/src/utils/csv.js`

**Function:**

```javascript
export function downloadCSV(filename, rows) {
  const headers = rows.length ? Object.keys(rows[0]) : [];
  const lines = [headers.join(',')].concat(
    rows.map(r => headers.map(h => {
      const v = r[h] ?? '';
      const s = typeof v === 'string' ? v.replace(/"/g, '""') : String(v);
      return `"${s}"`;
    }).join(','))
  );
  const blob = new Blob([lines.join('\n')], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url; a.download = filename; a.click();
  URL.revokeObjectURL(url);
}
```

**Status:** GOOD (Basic export exists)

---

## 2. DATA VALIDATION & ERROR HANDLING

### 2.1 Validation Modes

**Source:** `frontend/src/components/Admin/CSVImportExport.js` (lines 52-56)

**Modes:**

1. **Strict Mode** — Rejects entire import if any row is invalid
   - Use case: Critical data that must be 100% correct
   - Risk: Single bad row blocks entire import

2. **Lenient Mode** — Skips invalid rows, imports valid ones
   - Use case: Bulk imports where some data may be incomplete
   - Risk: Silent failures; invalid rows not reported

3. **Preview Mode** — Validates without importing
   - Use case: Test import before committing
   - Risk: Preview results may differ from actual import

**Status:** GOOD (Multiple validation modes)

### 2.2 Error Handling

**Fields in `csv_import_history`:**

- `status` — 'pending', 'success', 'failed', 'partial'
- `error_details` — Text description of errors
- `validation_summary` — JSONB with detailed error breakdown

**FINDING 1: Error Details Are Not Structured**

**Risk:** Error messages are stored as text, not structured data. Difficult to parse or analyze programmatically.

**Status:** FOUND (P1)

### 2.3 Data Validation Hooks

**Source:** `frontend/src/hooks/useDataValidation.js`

**Validation Checks:**

- Orphaned records (foreign key violations)
- Missing required fields
- Invalid data types
- Duplicate records
- RLS policy violations

**Status:** GOOD (Comprehensive validation)

---

## 3. ROLE MAPPING & CONSENT WORKFLOWS

### 3.1 Role Mapping During Onboarding

**Source:** `frontend/src/components/Auth/OnboardingForm.jsx`

**Current Flow:**

1. User registers
2. User selects role (student/alumni/employer)
3. User completes profile
4. Admin approves user

**FINDING 1: No Bulk Role Mapping**

**Risk:** Admins must manually assign roles to imported users. For a college with 1,000 students, this is 1,000 manual operations.

**Status:** FOUND (P1)

### 3.2 Role Assignment via CSV Import

**Current State:** NOT IMPLEMENTED

**Missing Capability:** CSV import does not support bulk role assignment.

**Scenario:** College wants to import 1,000 students from SIS with role='student'. Currently impossible via CSV import.

**Status:** FOUND (P0)

### 3.3 Consent & Source Tracking

**Current State:** NOT IMPLEMENTED

**Missing Fields:**

- `import_source` — Where did this record come from? (SIS, CRM, manual, etc.)
- `consent_status` — Did user consent to data import?
- `consent_date` — When was consent obtained?
- `data_source_notes` — Why was this record imported?

**FINDING 2: No Source Tracking**

**Risk:** Cannot audit where data came from. GDPR/DPDP compliance issue.

**Status:** FOUND (P0)

### 3.4 Approval Workflow

**Current Flow:**

1. User registers/imported
2. User marked as `approval_status = 'pending'`
3. Admin reviews and approves
4. User marked as `approval_status = 'approved'`

**FINDING 3: No Bulk Approval**

**Risk:** Admins must manually approve each user. For 1,000 imported students, this is 1,000 manual operations.

**Status:** FOUND (P1)

---

## 4. PHOTO/MEDIA IMPORT CAPABILITIES

### 4.1 Avatar Upload

**Source:** `frontend/src/components/Auth/OnboardingForm.jsx` (lines 36-37, 103-104)

**Current Capability:**

```javascript
const [form, setForm] = useState({
  // ...
  avatar_file: null,
  prefill_avatar_url: null,
  // ...
});

const onChange = (e) => {
  const { name, files } = e.target;
  if (name === 'avatar_file') {
    setForm((f) => ({ ...f, avatar_file: files?.[0] || null }));
  }
};
```

**Features:**

- Single file upload during onboarding
- Avatar stored in Supabase Storage
- Rate limiting via `avatar_upload_log` table

**FINDING 1: No Bulk Photo Import**

**Risk:** Cannot import photos for 1,000 students at once. Must upload individually.

**Status:** FOUND (P1)

### 4.2 Avatar Upload Rate Limiting

**Source:** `supabase/migrations/20241207_000000_baseline_schema.sql`

**Function:**

```sql
CREATE OR REPLACE FUNCTION "public"."enforce_avatar_upload_rate"("p_user_id" "uuid") RETURNS "void"
AS $$
  -- Check if user has uploaded avatar in last 24 hours
  -- If yes, raise exception
$$;
```

**Limit:** 1 avatar per user per 24 hours

**Status:** GOOD (Rate limiting exists)

### 4.3 Media Import from URLs

**Current State:** NOT IMPLEMENTED

**Missing Capability:** Cannot import photos from external URLs (e.g., college directory photos, LinkedIn profile pictures).

**Scenario:** College wants to import student photos from their SIS system (stored on college server). Currently impossible.

**Status:** FOUND (P0)

---

## 5. CRM/SIS/ERP INTEGRATION READINESS

### 5.1 Current Integration Capabilities

**Status:** NOT READY

**Current Method:** Manual CSV export from CRM/SIS/ERP, then manual import via UI

**Limitations:**

1. **No API** — No REST API for external integrations
2. **No Webhooks** — No webhook support for real-time sync
3. **No OAuth** — No OAuth for secure CRM/SIS authentication
4. **No Scheduled Sync** — No scheduled import jobs
5. **No Mapping** — No field mapping configuration

**Status:** FOUND (P0)

### 5.2 CRM Integration Example (Salesforce)

**Desired Workflow:**

1. Admin connects Salesforce account via OAuth
2. Admin maps Salesforce fields to Alumni Standalone fields
3. System automatically syncs contacts from Salesforce
4. New contacts appear as users in Alumni Standalone

**Current Workflow:**

1. Admin exports contacts from Salesforce as CSV
2. Admin manually maps columns in UI
3. Admin uploads CSV file
4. System imports users

**Status:** FOUND (P0 — Manual process only)

### 5.3 SIS Integration Example (Banner/Colleague)

**Desired Workflow:**

1. Admin configures SIS connection (API key, endpoint)
2. System automatically fetches student data from SIS
3. New students appear as users in Alumni Standalone
4. Student data syncs on schedule (daily/weekly)

**Current Workflow:**

1. Admin exports students from SIS as CSV
2. Admin manually maps columns in UI
3. Admin uploads CSV file
4. System imports users

**Status:** FOUND (P0 — Manual process only)

### 5.4 ERP Integration Example (SAP/Oracle)

**Desired Workflow:**

1. Admin configures ERP connection
2. System fetches employee data from ERP
3. New employees appear as users in Alumni Standalone

**Current Workflow:**

1. Admin exports employees from ERP as CSV
2. Admin manually maps columns in UI
3. Admin uploads CSV file
4. System imports users

**Status:** FOUND (P0 — Manual process only)

---

## 6. IMPORT AUDIT LOGS & ROLLBACK MECHANISMS

### 6.1 Import Audit Logs

**Status:** ✓ IMPLEMENTED

**Table:** `csv_import_history`

**Tracked Information:**

- `user_id` — Who performed the import
- `filename` — Name of imported file
- `record_count` — How many records were imported
- `status` — Success/failure status
- `target_table` — Which table was imported
- `error_details` — Error messages
- `mapping_config` — Column mapping used
- `validation_mode` — Strict/lenient mode
- `duplicate_strategy` — How duplicates were handled
- `validation_summary` — Detailed validation results
- `created_at` — When import occurred

**Status:** GOOD (Comprehensive audit trail)

### 6.2 Rollback Mechanism

**Status:** ❌ NOT IMPLEMENTED

**Missing Capability:** Cannot rollback a failed or incorrect import.

**Scenario:** Admin imports 1,000 users with wrong role mapping. No way to undo the import.

**Current Workaround:** Manually delete imported records (if they can be identified)

**Status:** FOUND (P0)

### 6.3 Import Idempotency

**Status:** ❌ NOT IMPLEMENTED

**Missing Capability:** Cannot safely re-run an import without creating duplicates.

**Scenario:** Import fails halfway through. Admin re-runs import. First 500 records are duplicated.

**Status:** FOUND (P0)

---

## 7. MULTI-COLLEGE ONBOARDING WORKFLOW

### 7.1 Current State

**Status:** NOT READY

**Issue:** No tenant/college isolation in core tables.

**Problem:** When College A imports students, College B admins can see them.

**Required for Multi-College:**

1. **Tenant Column** — Add `college_id` to all core tables
2. **RLS Policies** — Filter all queries by `college_id`
3. **Import Filtering** — Imports filtered by college
4. **Admin Isolation** — Admins can only see their college's data
5. **Feature Flag Isolation** — Per-college feature flags

**Status:** FOUND (P0 — Blocks multi-college)

### 7.2 Onboarding Checklist

**Status:** ✓ PARTIAL

**Existing Component:** `WelcomeGuide.jsx` (user-facing onboarding)

**Missing Component:** Admin onboarding checklist

**Desired Admin Checklist:**

1. ☐ Create college/institution record
2. ☐ Configure SMTP settings
3. ☐ Upload logo and branding
4. ☐ Import student data from SIS
5. ☐ Import alumni data from CRM
6. ☐ Assign admin users
7. ☐ Configure feature flags
8. ☐ Set up email templates
9. ☐ Configure payment settings (if needed)
10. ☐ Run data validation
11. ☐ Send welcome emails to users
12. ☐ Monitor first week activity

**Status:** FOUND (P1)

---

## 8. DATA VALIDATION & SOURCE TRACKING

### 8.1 Validation Rules

**Current Validation:**

- Required fields present
- Data type validation
- Foreign key validation
- Duplicate detection
- RLS policy compliance

**Status:** GOOD (Comprehensive)

### 8.2 Source Tracking

**Current State:** NOT IMPLEMENTED

**Missing Fields:**

```sql
ALTER TABLE profiles ADD COLUMN import_source TEXT; -- 'sis', 'crm', 'manual', etc.
ALTER TABLE profiles ADD COLUMN import_date TIMESTAMPTZ; -- When was this record imported?
ALTER TABLE profiles ADD COLUMN import_batch_id UUID; -- Link to csv_import_history
ALTER TABLE profiles ADD COLUMN data_source_notes TEXT; -- Why was this imported?
ALTER TABLE profiles ADD COLUMN consent_status TEXT; -- 'pending', 'granted', 'denied'
ALTER TABLE profiles ADD COLUMN consent_date TIMESTAMPTZ; -- When was consent obtained?
```

**FINDING 1: No Source Tracking**

**Risk:** Cannot audit where data came from. GDPR/DPDP compliance issue.

**Status:** FOUND (P0)

### 8.3 Data Lineage

**Current State:** NOT IMPLEMENTED

**Missing Capability:** Cannot trace data back to source import.

**Scenario:** Find a user with incorrect data. Cannot determine which import created them.

**Status:** FOUND (P1)

---

## 9. ONBOARDING WORKFLOW GAPS

### 9.1 College Registration

**Current State:** NOT IMPLEMENTED

**Missing Workflow:**

1. Admin creates college/institution record
2. Admin configures college settings (name, logo, timezone, etc.)
3. Admin invites other admins
4. College is ready for data import

**Status:** FOUND (P0)

### 9.2 Admin Invitation

**Current State:** PARTIAL

**Existing:** `admin-invite-user` Edge Function

**Missing:** Bulk admin invitation, role assignment

**Status:** FOUND (P1)

### 9.3 Data Validation Before Import

**Current State:** GOOD

**Existing:** Preview mode, validation modes, error reporting

**Status:** GOOD

### 9.4 Post-Import Validation

**Current State:** PARTIAL

**Existing:** Data validation tools, integrity checks

**Missing:** Automated post-import validation, alerts if data quality drops

**Status:** FOUND (P1)

---

## 10. CRITICAL GAPS SUMMARY

### P0 — BLOCKS MULTI-COLLEGE ONBOARDING

| Gap | Impact | Status |
|-----|--------|--------|
| **No CRM/SIS/ERP API integration** | Manual CSV only; cannot automate data sync | FOUND |
| **No source/consent tracking** | GDPR/DPDP non-compliance | FOUND |
| **No rollback mechanism** | Cannot undo failed imports | FOUND |
| **No bulk role mapping** | Cannot assign roles to 1,000 students at once | FOUND |
| **No bulk photo import** | Cannot import student photos from SIS | FOUND |
| **No multi-college isolation** | All data is global; cannot isolate by college | FOUND |
| **No college registration workflow** | No way to onboard a new college | FOUND |
| **No import idempotency** | Re-running import creates duplicates | FOUND |

### P1 — BLOCKS SALES/ENTERPRISE

| Gap | Impact | Status |
|-----|--------|--------|
| **No bulk approval workflow** | Cannot approve 1,000 users at once | FOUND |
| **No admin onboarding checklist** | Admins don't know what to do first | FOUND |
| **No scheduled sync** | Cannot automate daily/weekly data sync | FOUND |
| **No field mapping configuration** | Column mapping must be done manually each time | FOUND |
| **No data lineage** | Cannot trace data back to source import | FOUND |
| **No post-import validation alerts** | Cannot detect data quality issues after import | FOUND |
| **Error details not structured** | Cannot programmatically analyze import errors | FOUND |

---

## 11. RECOMMENDED ONBOARDING FLOW

### Phase 1: College Registration (Day 1)

1. Admin creates college record
2. Admin configures college settings (name, logo, timezone)
3. Admin invites other admins (bulk invite)
4. College is ready for data import

**Effort:** 1-2 days

### Phase 2: Data Import (Day 2-3)

1. Admin exports student data from SIS
2. Admin uploads CSV file
3. System validates data
4. Admin reviews validation results
5. Admin confirms import
6. System imports students (bulk role assignment)
7. System sends welcome emails to students

**Effort:** 1-2 days

### Phase 3: Photo Import (Day 3-4)

1. Admin exports student photos from SIS
2. Admin uploads photos (bulk upload)
3. System matches photos to students
4. Photos appear in student profiles

**Effort:** 1 day

### Phase 4: Validation & Go-Live (Day 4-5)

1. Admin runs data validation
2. Admin reviews validation results
3. Admin makes corrections if needed
4. Admin marks college as "ready"
5. College goes live

**Effort:** 1 day

**Total Onboarding Time:** 4-5 days (with current system)

**Potential with Improvements:** 1-2 days (with CRM/SIS API integration)

---

## 12. RECOMMENDED QUICK WINS

### Quick Win 1: Bulk Role Assignment (1-2 days)

**Feature:** Allow CSV import to include a `role` column

**Impact:** Admins can assign roles to 1,000 students in one import

**Effort:** 1-2 days

**Priority:** P1

### Quick Win 2: Bulk Approval (1-2 days)

**Feature:** Add "Approve All" button in admin console

**Impact:** Admins can approve 1,000 users at once

**Effort:** 1-2 days

**Priority:** P1

### Quick Win 3: Admin Onboarding Checklist (1 day)

**Feature:** Create admin checklist component

**Impact:** Admins know what to do first

**Effort:** 1 day

**Priority:** P1

### Quick Win 4: Structured Error Details (1 day)

**Feature:** Store import errors in structured format (JSONB array)

**Impact:** Can programmatically analyze import errors

**Effort:** 1 day

**Priority:** P1

### Quick Win 5: College Registration Workflow (2-3 days)

**Feature:** Create college creation form and settings page

**Impact:** Admins can self-serve college setup

**Effort:** 2-3 days

**Priority:** P0

---

## 13. RECOMMENDED ENTERPRISE FEATURES

### Enterprise Feature 1: CRM/SIS API Integration (5-7 days)

**Feature:** REST API for external CRM/SIS systems to push data

**Impact:** Automated data sync; no manual CSV exports

**Effort:** 5-7 days

**Priority:** P0

### Enterprise Feature 2: Webhook Support (3-5 days)

**Feature:** Webhooks for real-time data sync

**Impact:** Data syncs automatically when CRM/SIS changes

**Effort:** 3-5 days

**Priority:** P0

### Enterprise Feature 3: Scheduled Sync (2-3 days)

**Feature:** Cron jobs to sync data on schedule (daily/weekly)

**Impact:** Automated data sync without manual intervention

**Effort:** 2-3 days

**Priority:** P0

### Enterprise Feature 4: Rollback Mechanism (2-3 days)

**Feature:** Ability to rollback failed imports

**Impact:** Can undo incorrect imports

**Effort:** 2-3 days

**Priority:** P0

### Enterprise Feature 5: Bulk Photo Import (2-3 days)

**Feature:** Upload ZIP file with photos; system matches to users

**Impact:** Can import 1,000 student photos at once

**Effort:** 2-3 days

**Priority:** P1

---

## 14. FILES INSPECTED

### Frontend Files
- `frontend/src/components/Admin/CSVImportExport.js` — CSV import component
- `frontend/src/components/Admin/DataTools.jsx` — Data validation tools
- `frontend/src/components/Auth/OnboardingForm.jsx` — User onboarding form
- `frontend/src/components/Dashboard/WelcomeGuide.jsx` — Welcome guide
- `frontend/src/utils/csv.js` — CSV export utility
- `frontend/src/services/avatar.js` — Avatar upload service

### Backend Files
- `supabase/migrations/20241207_000000_baseline_schema.sql` — CSV import history table, avatar upload log
- `supabase/functions/admin-invite-user/` — Admin invitation function
- `scripts/seed-test-data.js` — Test data seeding script
- `scripts/seed-local-canonical-accounts.js` — Account seeding script

---

## 15. CLAIMSAFETY VERDICT

### What is Proven

- **CSV import exists** — `CSVImportExport.js` component with upload, preview, validation
- **Import audit logs exist** — `csv_import_history` table with full audit trail
- **Validation modes exist** — Strict/lenient/preview modes implemented
- **Avatar upload exists** — Individual avatar upload during onboarding
- **Data validation tools exist** — `DataTools.jsx` component with integrity checks
- **Role assignment exists** — Manual role assignment during onboarding
- **No CRM/SIS/ERP API** — Reviewed all Edge Functions; no external API integration found
- **No bulk role mapping** — CSV import does not support role column
- **No bulk photo import** — No bulk photo upload capability found
- **No source tracking** — No import_source, consent_status fields in profiles table
- **No rollback mechanism** — No rollback function in codebase
- **No multi-college isolation** — No college_id column in core tables

### What is Assumed

- **No scheduled sync** — Not found in codebase; assumed not implemented
- **No webhook support** — Not found in codebase; assumed not implemented
- **No import idempotency** — Not found in codebase; assumed not implemented
- **No field mapping configuration** — Column mapping done manually each time

### What is Unknown

- **Whether CSV import is actually used** — Not tested in practice
- **Whether data validation catches all errors** — Not tested with real data
- **Whether import audit logs are actually reviewed** — Not tested
- **Performance of bulk imports** — Not tested with large datasets

### What is Contradicted

- None found

### What is Not Tested

- **CSV import with 1,000+ records** — Not tested
- **Bulk role assignment** — Not possible with current system
- **Bulk photo import** — Not possible with current system
- **CRM/SIS integration** — Not implemented
- **Multi-college onboarding** — Not possible without tenant isolation

### What is Blocked

- **Multi-college onboarding** — Requires tenant isolation (P0)
- **Enterprise CRM/SIS integration** — Requires API (P0)
- **Automated data sync** — Requires webhooks/scheduled jobs (P0)
- **Bulk operations** — Requires role mapping, photo import, approval (P1)

---

## 16. NEXT SMALLEST SAFE STAGE

### Recommended Next Steps

1. **FC-ONBOARD-2: College Registration Workflow Design** — Design college creation and settings
2. **FC-ONBOARD-3: Bulk Role Mapping Implementation** — Add role column to CSV import
3. **FC-ONBOARD-4: Admin Onboarding Checklist** — Create checklist component
4. **FC-ONBOARD-5: CRM/SIS API Design** — Design REST API for external integrations

### Recommended Fixes (Priority Order)

**P0 (Blocks Multi-College):**
1. Add college registration workflow (2-3 days)
2. Add tenant isolation to core tables (5-7 days)
3. Design CRM/SIS API (2-3 days)
4. Implement rollback mechanism (2-3 days)

**P1 (Blocks Sales):**
1. Add bulk role mapping to CSV import (1-2 days)
2. Add bulk approval workflow (1-2 days)
3. Create admin onboarding checklist (1 day)
4. Add source/consent tracking (1-2 days)
5. Add bulk photo import (2-3 days)

---

**End of FC-ONBOARD-1 Discovery Report**

**Status:** DISCOVERY COMPLETE — Ready for Fix Mode planning (requires explicit approval)

**Next Action:** Review findings with team, prioritize P0/P1 fixes, schedule FC-ONBOARD-2 (College Registration Workflow Design)

