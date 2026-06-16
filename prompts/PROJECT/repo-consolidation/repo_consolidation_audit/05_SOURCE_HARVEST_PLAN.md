# Phase 5 — Source Harvest Plan

**Audit Date:** 2026-06-09
**Auditor:** FeatureSourceArchivist OS (FADOS V4)
**Mode:** DISCOVERY ONLY — harvest not executed
**Canonical Repo:** `Alumni-Standalone-CLEAN-RESCUE`

---

## Harvest Candidate: Job Offer Letter Flow

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** `frontend/src/components/Jobs/`
**Files to Compare:**
- `Alumni Tenant/frontend/src/components/Jobs/SendOfferModal.jsx`
- `Alumni Tenant/frontend/src/components/Jobs/OfferResponse.jsx`
- `Alumni Tenant/frontend/src/components/Jobs/JobManage.jsx` (if contains offer logic)

**Files to Copy/Adapt:**
- `SendOfferModal.jsx` → `frontend/src/components/Jobs/SendOfferModal.jsx`
- `OfferResponse.jsx` → `frontend/src/components/Jobs/OfferResponse.jsx`

**DB Changes Needed:**
- `offer_letters` table already exists in CLEAN_RESCUE schema. Verify columns match.
- Add RLS policies for `offer_letters` if missing.

**RLS/Policy Changes Needed:**
- Employer can create offer letters for their own job postings
- Applicant can read offer letters sent to them
- Admin can read all offer letters

**Env Vars Needed:** None additional

**Dependencies Needed:** None additional

**Tests Needed:**
- Employer can send offer
- Applicant can view and respond to offer
- Admin can view all offers

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Copy `SendOfferModal.jsx` and `OfferResponse.jsx` from Alumni Tenant
2. Adapt props and API calls to use CLEAN_RESCUE's `jobService.js` patterns
3. Remove any tenant-scoped API calls (e.g., `institution_id` filters)
4. Wire into `ManageJobApplications.js` and `JobApplicationStatus.js`
5. Add manual test path before merge

---

## Harvest Candidate: Group Polls & Resources

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** `frontend/src/components/Groups/`
**Files to Compare:**
- `Alumni Tenant/frontend/src/components/Groups/GroupPollsTab.jsx`
- `Alumni Tenant/frontend/src/components/Groups/GroupResourcesTab.jsx`

**Files to Copy/Adapt:**
- `GroupPollsTab.jsx` → `frontend/src/components/Groups/GroupPollsTab.jsx`
- `GroupResourcesTab.jsx` → `frontend/src/components/Groups/GroupResourcesTab.jsx`

**DB Changes Needed:**
- `group_polls`, `group_poll_options`, `group_poll_votes`, `group_resources` tables already exist in CLEAN_RESCUE. Verify columns.

**RLS/Policy Changes Needed:**
- Verify existing RLS policies on poll/resource tables
- Ensure group members can vote, admins can create polls

**Env Vars Needed:** None

**Dependencies Needed:** None

**Tests Needed:**
- Create poll, vote, view results
- Upload resource, download resource

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Copy components from Alumni Tenant
2. Adapt API calls to use CLEAN_RESCUE `groups.js` / `groups.ts` patterns
3. Integrate into `GroupDetail.js` or `GroupManage.jsx` tabs
4. Verify DB tables and RLS exist in CLEAN_RESCUE

---

## Harvest Candidate: Notification Batching

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** `supabase/migrations/` and `frontend/src/api/notifications.ts`
**Files to Compare:**
- `Alumni Tenant/supabase/migrations/202604141600_notification_batching_system.sql`
- `Alumni Tenant/supabase/migrations/20260413220000_message_notification_rpc.sql`
- `Alumni Tenant/frontend/src/api/notifications.ts`

**Files to Copy/Adapt:**
- Migration file for notification batching
- Any frontend batching logic from `notifications.ts`

**DB Changes Needed:**
- Add `notification_batches` table
- Add batching RPC/functions
- Update notification triggers to use batching

**RLS/Policy Changes Needed:**
- RLS on `notification_batches` table

**Env Vars Needed:** None

**Dependencies Needed:** None

**Tests Needed:**
- Batching trigger behavior
- Frontend displays batched notifications correctly

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Copy migration file into CLEAN_RESCUE `supabase/migrations/`
2. Remove any `institution_id` references from migration
3. Run migration locally and test
4. Update frontend notification API if batching UI changes needed

---

## Harvest Candidate: Alumni Roster CSV Ingest

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** `frontend/src/components/Admin/` and `supabase/functions/`
**Files to Compare:**
- `Alumni Tenant/frontend/src/components/Admin/AlumniRosterIngest.jsx`
- `Alumni Tenant/supabase/functions/alumni-ingest-csv/index.ts`

**Files to Copy/Adapt:**
- `AlumniRosterIngest.jsx` → `frontend/src/components/Admin/AlumniRosterIngest.jsx`
- `alumni-ingest-csv/index.ts` → `supabase/functions/alumni-ingest-csv/index.ts`

**DB Changes Needed:**
- `alumni_ingest_runs` table already exists in Alumni Tenant. Add to CLEAN_RESCUE if missing.

**RLS/Policy Changes Needed:**
- Admin-only access to ingest function and table

**Env Vars Needed:** None

**Dependencies Needed:** None

**Tests Needed:**
- Upload CSV, verify users created
- Error handling for malformed CSV
- Duplicate detection

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Copy edge function and UI component
2. Remove `institution_id` filtering from edge function
3. Add to admin navigation
4. Test with sample CSV

---

## Harvest Candidate: Audit Log Archive

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** `supabase/migrations/`
**Files to Compare:**
- `Alumni Tenant/supabase/migrations/` (audit logging enhancements)

**Files to Copy/Adapt:**
- Migration files related to `admin_audit_log_archive` table and archival logic

**DB Changes Needed:**
- Add `admin_audit_log_archive` table
- Add archival function/trigger

**RLS/Policy Changes Needed:**
- RLS on archive table

**Env Vars Needed:** None

**Dependencies Needed:** None

**Tests Needed:**
- Verify old logs are archived correctly

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Identify and copy relevant audit archive migrations
2. Remove tenant-specific columns if any
3. Apply migration and verify

---

## Harvest Candidate: Vitest + Playwright Test Infrastructure

**Source Instance:** `Alumni Tenant`
**Target Canonical Location:** Root and `frontend/`
**Files to Compare:**
- `Alumni Tenant/package.json` (test scripts)
- `Alumni Tenant/vitest.config.ts`
- `Alumni Tenant/playwright.config.ts` (if exists)
- `Alumni Tenant/frontend/src/components/Directory/__tests__/DirectoryPage.integration.test.jsx`
- `Alumni Tenant/frontend/src/routes/__tests__/TenantGuards.test.jsx`
- `Alumni Tenant/frontend/src/routes/__tests__/TenantPlanesRouting.test.jsx`

**Files to Copy/Adapt:**
- `vitest.config.ts` → root `vitest.config.ts`
- Add test scripts to `frontend/package.json`
- Copy non-tenant-specific integration tests

**DB Changes Needed:** None

**RLS/Policy Changes Needed:** None

**Env Vars Needed:** None

**Dependencies Needed:**
- `vitest`, `@vitest/ui`, `playwright` (dev dependencies)

**Tests Needed:**
- Run Vitest unit tests
- Run Playwright E2E tests (critical path)

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic infrastructure
**Exact Recommended Action:**
1. Copy `vitest.config.ts` and install dependencies
2. Migrate existing Jest tests to Vitest where beneficial
3. Keep Jest for existing tests (dual runner acceptable)
4. Copy integration tests for Directory, Jobs (non-tenant versions)
5. Do NOT copy tenant-specific routing tests

---

## Harvest Candidate: Mobile App Shell (Capacitor)

**Source Instance:** `Alumni Standalone`
**Target Canonical Location:** `mobile/` (new directory)
**Files to Copy/Adapt:**
- `Alumni Standalone/archive/mobile/` → `mobile/`

**DB Changes Needed:** None

**RLS/Policy Changes Needed:** None

**Env Vars Needed:** None

**Dependencies Needed:** Capacitor CLI and dependencies

**Tests Needed:**
- Build iOS/Android shells
- Verify deeplinks/auth callback works

**Risk Level:** LOW
**Generic or Tenant-Specific:** Generic product code
**Exact Recommended Action:**
1. Copy `archive/mobile/` to new `mobile/` directory
2. Update `capacitor.config.ts` with current app bundle ID
3. Update auth callback URL schemes
4. Add mobile build scripts to root `package.json`
5. Document as experimental feature

---

## Harvest Candidate: FastAPI Backend Reference

**Source Instance:** `Alumni Standalone` and `Alumni Tenant`
**Target Canonical Location:** `archive/backend/` (reference only)
**Files to Copy/Adapt:**
- `Alumni Standalone/archive/backend/` → `archive/backend-reference/`
- `Alumni Tenant/archive/backend/` (merge if different)

**DB Changes Needed:** None

**RLS/Policy Changes Needed:** None

**Env Vars Needed:** None

**Dependencies Needed:** None (archived reference)

**Tests Needed:** None

**Risk Level:** LOW
**Generic or Tenant-Specific:** Reference architecture
**Exact Recommended Action:**
1. Copy backend code to `archive/backend-reference/` for future reference
2. Do NOT wire into current frontend
3. Document as architectural reference only

---

## Do Not Harvest (Tenant-Specific)

The following features from `Alumni Tenant` should NOT be harvested into the standalone product:

| Feature | Reason |
|---------|--------|
| Product Owner / Console Admin Plane | Platform-level multi-tenant management |
| Institute Owner Plane | Tenant-specific ownership model |
| Portal Admin Plane (tenant-scoped) | Requires tenant context |
| TenantRouteGuard | Requires TenantContext provider |
| Feature Flags / Kill Switches | Requires institution tables |
| TSA Onboarding | Requires tenant setup flow |
| Cross-Tenant Discovery / Sharing | Requires multi-tenant architecture |
| Health Monitoring Dashboard | Platform-level monitoring |
| Rate Limiting System | Tenant-scoped enforcement |
| Data Export / GDPR (tenant-scoped) | Requires tenant isolation |
| `institution_id` columns in any table | Would break standalone simplicity |

---

## Harvest Execution Order (Recommended)

1. **LOW RISK FIRST:** Notification Batching, Audit Log Archive, Test Infrastructure
2. **MEDIUM RISK:** Group Polls & Resources, Alumni Roster CSV Ingest
3. **HIGHER RISK / PRODUCT GAPS:** Job Offer Letter Flow, Mobile App Shell
4. **REFERENCE ONLY:** FastAPI Backend

---

*End of Phase 5. No files were modified. Harvest not executed.*
