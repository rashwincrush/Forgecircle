# ALUMNI LOCAL FEATURE HARVEST PLAN

**Date:** 2026-06-09
**Canonical:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Branch:** `rescue/clean-product-snapshot-20260609`
**Persona:** DebugDeep + RepoForensics + ProductArchitect + QAEngineer + SecurityAudit + ReleaseCaptain
**Mode:** Discovery Only — no files ported or deleted

---

## 1. Executive Summary

| Metric | Value |
|---|---|
| Total local instances found | 10 directories |
| Git repos | 5 |
| Non-git folders | 5 |
| Tenant-architecture instances | 1 (Alumni Tenant) |
| Standalone instances | 2 (Alumni Standalone, CLEAN_RESCUE) |
| Feature candidates for port | 3 migrations (standalone), 4-5 features (tenant — needs genericization) |
| Security fix candidates | 16 migrations (tenant) — most are tenant-coupled |
| Items rejected (tenant) | 35+ files, 20+ migrations |
| Items rejected (AMET) | All old runtime branding in non-canonical repos |
| Test coverage gap | Canonical has 0 test files; Tenant has 17 |

**Verdict:** The canonical clean rescue repo is already the most feature-complete standalone build. It has more Supabase edge functions (23 vs 3-5), more frontend components (Jobs: 37 vs 26-28), and the only landing-page. The main gaps are:
1. **Offer letter / hiring lifecycle** (tenant migration only)
2. **Group notification triggers** (tenant migration only)
3. **Notification batching** (tenant migration only)
4. **Job approval flow hardening** (standalone migration only)
5. **Test coverage** (tenant has 17 tests; canonical has 0)
6. **Security/RLS hardening** (tenant has many; need careful review for standalone applicability)

---

## 2. Canonical Repo Status

| Attribute | Value |
|---|---|
| Path | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |
| Size | 64M |
| Git repo | YES |
| Branch | `rescue/clean-product-snapshot-20260609` |
| Latest commit | `a2c88a8 chore: add private PR readiness report` |
| Frontend | YES (React, 300+ components) |
| Landing page | YES (Next.js 16, `/` and `/login` static pages) |
| Supabase | YES (migrations + 23 edge functions) |
| Tenant pages | NO |
| AMET runtime branding | Minimal (16 matches, mostly docs/reports) |
| Test files | 0 |
| `.env` tracked | NO (3 `.env.example` files only) |
| Build status | Frontend PASS, Landing PASS |
| Local dev status | RUNNING on localhost:3000/3001 |

---

## 3. All Local Instances Found

| # | Path | Type | Size | Git | Branch | Tenant Pages | Action |
|---|------|------|------|-----|--------|--------------|--------|
| 1 | `Alumni-Standalone-CLEAN-RESCUE` | CANONICAL_KEEP | 64M | YES | `rescue/clean-product-snapshot-20260609` | NO | **KEEP** |
| 2 | `Alumni Standalone` | SOURCE_OLD_ARCHIVE | 1.9G | YES | `29-dec-2025` | NO | ARCHIVE_THEN_DELETE_LATER |
| 3 | `Alumni Tenant` | TENANT_IGNORE + FEATURE_CANDIDATE | 3.5G | YES | `update-to-11-dec` | YES | REVIEW_FEATURES (non-tenant only) |
| 4 | `Backup/Alumni Standalone-74727f50` | SOURCE_OLD_ARCHIVE | 36M | NO | N/A | NO | ARCHIVE_THEN_DELETE_LATER |
| 5 | `Backup/ForgeCircle_EVIDENCE_VAULT` | DOCS_CANDIDATE | 142M | NO | N/A | N/A | KEEP_AS_BACKUP_TEMPORARY |
| 6 | `Backup/ForgeCircle_TRASH_REVIEW` | DELETE_LATER_CANDIDATE | 501M | NO | N/A | N/A | ARCHIVE_THEN_DELETE_LATER |
| 7 | `Don't delete AMET Supabase backup/AMET full project backup before Handover` | SOURCE_OLD_ARCHIVE | ~1G | YES | `29-dec-2025` | NO | KEEP_AS_BACKUP_TEMPORARY |
| 8 | `.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50` | WINDSURF_WORKTREE | 2.8G | NO | N/A | N/A | DELETE_LATER_CANDIDATE |
| 9 | `.windsurf/worktrees/Alumni Standalone/Alumni Standalone-ad1f3533` | WINDSURF_WORKTREE | 761M | NO | N/A | N/A | DELETE_LATER_CANDIDATE |
| 10 | `.windsurf/worktrees/Alumni Standalone/Alumni Standalone-c8b8d18f` | WINDSURF_WORKTREE | 118M | NO | N/A | N/A | DELETE_LATER_CANDIDATE |
| 11 | `_ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145` | BACKUP_ROOT | — | N/A | N/A | N/A | KEEP |

---

## 4. Classification Table

| Path | Type | Branch/Commit | Size | Product Value | Tenant Risk | AMET Risk | Secret Risk | Action |
|------|------|---------------|------|---------------|-------------|-----------|-------------|--------|
| `Alumni-Standalone-CLEAN-RESCUE` | CANONICAL_KEEP | `a2c88a8` | 64M | **HIGH** | NONE | LOW (docs only) | LOW | **KEEP** |
| `Alumni Standalone` | SOURCE_OLD_ARCHIVE | `6ea5198` | 1.9G | MEDIUM | NONE | HIGH (122 AMET matches) | MEDIUM | ARCHIVE_THEN_DELETE_LATER |
| `Alumni Tenant` | TENANT_IGNORE + FEATURE_CANDIDATE | `f7eb76e` | 3.5G | MEDIUM | **HIGH** (11 tenant refs, 35+ tenant files) | MEDIUM (71 AMET matches) | MEDIUM | REVIEW_FEATURES (non-tenant only) |
| `Backup/Alumni Standalone-74727f50` | SOURCE_OLD_ARCHIVE | `d75696c` | 36M | LOW | NONE | LOW | LOW | ARCHIVE_THEN_DELETE_LATER |
| `Backup/ForgeCircle_EVIDENCE_VAULT` | DOCS_CANDIDATE | N/A | 142M | LOW | N/A | N/A | HIGH (has `.env.e2e.SENSITIVE`) | KEEP_AS_BACKUP_TEMPORARY |
| `Backup/ForgeCircle_TRASH_REVIEW` | DELETE_LATER_CANDIDATE | N/A | 501M | NONE | N/A | N/A | MEDIUM | ARCHIVE_THEN_DELETE_LATER |
| `Don't delete AMET Supabase backup/...` | SOURCE_OLD_ARCHIVE | `2bb0436f` | ~1G | LOW | NONE | HIGH | HIGH | KEEP_AS_BACKUP_TEMPORARY |
| `WS_WT_74727f50` | WINDSURF_WORKTREE | `d75696c` | 2.8G | NONE | N/A | N/A | MEDIUM | DELETE_LATER_CANDIDATE |
| `WS_WT_ad1f3533` | WINDSURF_WORKTREE | `0076479` | 761M | NONE | N/A | N/A | MEDIUM | DELETE_LATER_CANDIDATE |
| `WS_WT_c8b8d18f` | WINDSURF_WORKTREE | `670b066` | 118M | NONE | N/A | N/A | MEDIUM | DELETE_LATER_CANDIDATE |

---

## 5. Feature Comparison Matrix

| Feature/Workflow | Canonical Status | Better Version Found? | Source Path | Tenant Coupled? | AMET Coupled? | Port Decision | Notes |
|------------------|------------------|-----------------------|-------------|-----------------|---------------|---------------|-------|
| **Auth/Login/Register** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | Login, OTP, social, approval flow all present |
| **Approval/Pending/Rejected states** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | PendingApprovalPage.js exists only in canonical |
| **Profile creation/editing** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | ProfileGenieStep, avatar upload, AI suggestions |
| **Alumni directory** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 14 components, search, filter, company preference fix in canonical |
| **Jobs list / posting** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 37 components (most of any repo) |
| **Job applications / status** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | applicationStatus.js present in all |
| **Employer dashboard** | MINIMAL | NO | — | NO | NO | ALREADY_IN_CANONICAL | Only EmployerGuard.js in all repos |
| **Events / RSVPs** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 18 components, Google Calendar integration |
| **Groups** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | GroupResourcesTab, GroupPollsTab only in canonical |
| **Mentorship** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 41 components (most of any repo) |
| **Messaging** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 12 components, realtime fix applied |
| **Notifications** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 8 components |
| **Admin dashboard** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | 36 components, email templates, narrative card |
| **Super admin** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | Admin settings, user approval, RLS audit |
| **Landing page** | COMPLETE | **YES** (canonical only) | — | NO | NO | ALREADY_IN_CANONICAL | Next.js 16, static `/` and `/login` |
| **Email templates** | COMPLETE | NO | — | NO | NO | ALREADY_IN_CANONICAL | Manager, Editor, Preview — canonical only |
| **Supabase edge functions** | **RICH** | **YES** (canonical) | — | NO | NO | ALREADY_IN_CANONICAL | 23 functions vs 3-5 in others |
| **Offer letter / hiring lifecycle** | **MISSING** | **YES** | Tenant migration `20260413290000_offer_letter_flow.sql` | NO | NO | **PORT_AS_STANDALONE** | Standalone hiring workflow; not tenant-specific |
| **Group notification triggers** | **MISSING** | **YES** | Tenant migration `20260413210000_group_membership_notification_triggers.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic group membership notifications |
| **Message notification RPC** | **MISSING** | **YES** | Tenant migration `20260413220000_message_notification_rpc.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic message notifications |
| **Notification batching** | **MISSING** | **YES** | Tenant migration `202604141600_notification_batching_system.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic notification batching |
| **Job approval flow hardening** | **MISSING** | **YES** | Standalone migration `xxxxxx_harden_job_approval_flow.sql` | NO | NO | **PORT_AS_STANDALONE** | Security fix for job approval |
| **Job notifications** | **MISSING** | **YES** | Standalone migration `xxxxxx_jobs_notifications.sql` | NO | NO | **PORT_AS_STANDALONE** | Job application status notifications |
| **Event notifications** | **MISSING** | **YES** | Standalone migration `xxxxxx_events_notifications.sql` | NO | NO | **PORT_AS_STANDALONE** | Event RSVP/reminder notifications |
| **Directory company preference fix** | **MISSING** | **YES** | Standalone migration `xxxxxx_fix_directory_company_preference.sql` | NO | NO | **PORT_AS_STANDALONE** | Directory UX fix |
| **Test coverage** | **0 tests** | **YES** | Tenant `frontend/src/**/*.test.{js,jsx}` | NO | NO | **PORT_AS_STANDALONE** | 17 test files in tenant; generic enough to port |
| **Security hardening/RLS** | PARTIAL | **YES** | Tenant migrations (16 files) | **MIXED** | NO | **NEEDS_HUMAN_REVIEW** | Many are generic; some are tenant-coupled |
| **Rate limiting** | **MISSING** | **YES** | Tenant migration `20260105_rate_limiting_system.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic rate limiting |
| **Audit logging** | **MISSING** | **YES** | Tenant migration `20260105_audit_logging_enhancement.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic audit logging |
| **Storage RLS complete** | **MISSING** | **YES** | Tenant migration `20260105_storage_rls_complete.sql` | NO | NO | **PORT_AS_STANDALONE** | Storage bucket RLS |
| **Cron automated tasks** | **MISSING** | **YES** | Tenant migration `202604141500_pg_cron_automated_tasks.sql` | NO | NO | **PORT_AS_STANDALONE** | Generic pg_cron tasks |
| **Health check / monitoring** | **MISSING** | **YES** | Tenant migrations (2 files) | NO | NO | **PORT_AS_STANDALONE** | Generic health checks |
| **TSA Onboarding / Portal setup** | N/A | **YES** | Tenant components `TsaOnboardingShell.jsx`, etc. | **YES** | NO | **DO_NOT_PORT_TENANT** | Tenant-specific onboarding wizard |
| **Tenant console / admin** | N/A | **YES** | Tenant components `TenantConsolePage.jsx`, etc. | **YES** | NO | **DO_NOT_PORT_TENANT** | Active tenant architecture |
| **Feature flags** | **MISSING** | **YES** | Tenant `featureFlags.js`, `20251228_feature_flags.sql` | NO | NO | **PORT_AFTER_GENERICIZE** | Simple feature flag system; genericize first |
| **Institutions / directory display** | N/A | **YES** | Tenant `institutions.js`, `directoryDisplay.js` | NO | NO | **NEEDS_HUMAN_REVIEW** | May be generic; check for tenant coupling |

---

## 6. Best Standalone Features Missing from Canonical

### High Priority (Port Recommended)

1. **Offer Letter Flow** (`tenant/supabase/migrations/20260413290000_offer_letter_flow.sql`)
   - Standalone hiring lifecycle feature
   - Not tenant-coupled based on filename
   - Fills a major product gap

2. **Job Approval Flow Hardening** (`standalone/supabase/migrations/xxxxxx_harden_job_approval_flow.sql`)
   - Security fix for job posting approval
   - Directly improves standalone product safety

3. **Job Notifications** (`standalone/supabase/migrations/xxxxxx_jobs_notifications.sql`)
   - Email/webhook notifications for job applications
   - Complements existing jobs module

4. **Event Notifications** (`standalone/supabase/migrations/xxxxxx_events_notifications.sql`)
   - RSVP reminders and event broadcast notifications
   - Complements existing events module

5. **Group Notification Triggers** (`tenant/supabase/migrations/20260413210000_group_membership_notification_triggers.sql`)
   - Generic group membership change notifications
   - Not tenant-specific

6. **Notification Batching** (`tenant/supabase/migrations/202604141600_notification_batching_system.sql`)
   - Performance improvement for high-volume notifications
   - Generic system improvement

### Medium Priority (Port After Review)

7. **Rate Limiting System** (`tenant/supabase/migrations/20260105_rate_limiting_system.sql`)
8. **Audit Logging Enhancement** (`tenant/supabase/migrations/20260105_audit_logging_enhancement.sql`)
9. **Storage RLS Complete** (`tenant/supabase/migrations/20260105_storage_rls_complete.sql`)
10. **Cron Automated Tasks** (`tenant/supabase/migrations/202604141500_pg_cron_automated_tasks.sql`)
11. **Health Check + Monitoring** (`tenant/supabase/migrations/20260105_health_check_monitoring.sql`, `20260413240000_health_check_alerting.sql`)

### Low Priority / Backlog

12. **Test Coverage** (17 test files from tenant)
   - Needs review for genericness
   - Good long-term investment

13. **Feature Flags** (`tenant/frontend/src/utils/featureFlags.js`)
   - Simple system; useful for A/B or soft launches
   - Genericize first

---

## 7. Security Fixes Missing from Canonical

From **Alumni Standalone** (safe to port):
- `xxxxxx_harden_job_approval_flow.sql` — job approval security hardening

From **Alumni Tenant** (review first):
- `20251227_security_hardening.sql`
- `20251230_console_audit_and_access_guard.sql`
- `20260102_feature_flags_hardening.sql`
- `20260105_audit_logging_enhancement.sql`
- `20260105_complete_rls_policies.sql`
- `20260105_function_security_hardening.sql`
- `20260105_storage_rls_complete.sql`
- `20260408000000_enterprise_rbac_system.sql`
- `20260408000001_rbac_completion.sql`
- `20260410160000_enable_rls_messages_complete.sql`
- `202604140001_rate_limit_error_code_fix.sql`
- `20260413240000_health_check_alerting.sql`

**Warning:** Several tenant migrations contain `tenant_id` or `workspace_id` columns. Each must be individually reviewed before porting.

---

## 8. Docs/Setup Improvements Missing from Canonical

| Item | Source | Port Decision | Notes |
|------|--------|---------------|-------|
| `supabase/migrations/README.md` | Tenant | PORT_GENERIC_DOC | Migration documentation |
| `supabase/functions/README.md` | Standalone | PORT_GENERIC_DOC | Edge function docs |
| `RESCUE_PRODUCT_SNAPSHOT_REPORT.md` | Canonical | ALREADY_IN_CANONICAL | Good as-is |
| `FINAL_CLEAN_RESCUE_BUILD_VERIFICATION.md` | Canonical | ALREADY_IN_CANONICAL | Good as-is |

---

## 9. Items Rejected Because Tenant

### Frontend Components (DO NOT PORT)
- `TenantContext.js`
- `TenantRouteGuard.jsx`
- `SiteLayout.js` / `SiteHeader.js`
- `SuperAdminOnboarding.jsx`
- `AdminTenantsPage.jsx`
- `TenantCreatePage.jsx`
- `TenantManagePage.jsx`
- `TenantUsersPage.jsx`
- `TenantSetupWizard.jsx`
- `PortalAdminInvitation.jsx`
- `AlumniRosterIngest.jsx`
- `TenantConsolePage.jsx`
- `TsaOnboardingShell.jsx` + all step components
- `PortalLanguageBanner.jsx`
- `GroupsFeatureGate.jsx`

### Migrations (DO NOT PORT)
- `20260105_tenant_data_export.sql`
- `20260105_cross_tenant_features.sql`
- `20251229_console_tenant_admins.sql`
- `20260102_tenant_owners_mgmt.sql`
- `20260103_owner_contact_details.sql`
- Any migration with `tenant_id` or `workspace_id` table columns

---

## 10. Items Rejected Because AMET/Client-Specific

| Repo | AMET Matches | Action |
|------|-------------|--------|
| Alumni Standalone | 122 runtime matches | **REJECT** — old runtime branding, not clean |
| Alumni Tenant | 71 runtime matches | **REJECT** — mixed with tenant architecture |
| CLEAN_RESCUE | 16 matches (docs only) | **ACCEPT** — documentation references only |

The 16 AMET matches in CLEAN_RESCUE are all in:
- `RESCUE_PRODUCT_SNAPSHOT_REPORT.md` (historical documentation)
- `FINAL_CLEAN_RESCUE_BUILD_VERIFICATION.md` (audit report)
- `LOCAL_ENV_RESTORE_*` reports (debug reports)

No runtime AMET branding exists in the canonical frontend code.

---

## 11. Items Rejected Because Secret/Evidence Risk

| Path | Risk | Action |
|------|------|--------|
| `Backup/ForgeCircle_EVIDENCE_VAULT/.env.e2e.SENSITIVE` | Real secrets in filename | **DO NOT PORT** — keep in evidence vault only |
| `Alumni Standalone/frontend/.env.local` | Real Supabase URL + key | **DO NOT PORT** — already harvested safely for canonical |
| `Alumni Tenant/frontend/.env.local` | Real Supabase URL + key | **DO NOT PORT** — different project |
| `Don't delete AMET Supabase backup/.../frontend/.env` | Real env | **DO NOT PORT** — historical backup |

---

## 12. Exact Fix Mode Implementation Plan

### Branch
```bash
git checkout rescue/clean-product-snapshot-20260609
git pull origin rescue/clean-product-snapshot-20260609
git checkout -b consolidation/standalone-feature-harvest-20260609
```

### Port Order (small commits)

| # | Commit | Source | Files |
|---|--------|--------|-------|
| 1 | `fix: port job approval flow hardening` | Standalone | `supabase/migrations/xxxxxx_harden_job_approval_flow.sql` |
| 2 | `feat: port job notification triggers` | Standalone | `supabase/migrations/xxxxxx_jobs_notifications.sql` |
| 3 | `feat: port event notification triggers` | Standalone | `supabase/migrations/xxxxxx_events_notifications.sql` |
| 4 | `fix: port directory company preference fix` | Standalone | `supabase/migrations/xxxxxx_fix_directory_company_preference.sql` |
| 5 | `feat: port offer letter workflow` | Tenant | `supabase/migrations/20260413290000_offer_letter_flow.sql` |
| 6 | `feat: port group membership notification triggers` | Tenant | `supabase/migrations/20260413210000_group_membership_notification_triggers.sql` |
| 7 | `feat: port message notification RPC` | Tenant | `supabase/migrations/20260413220000_message_notification_rpc.sql` |
| 8 | `feat: port notification batching system` | Tenant | `supabase/migrations/202604141600_notification_batching_system.sql` |
| 9 | `feat: port pg_cron automated tasks` | Tenant | `supabase/migrations/202604141500_pg_cron_automated_tasks.sql` |
| 10 | `feat: port rate limiting system` | Tenant | `supabase/migrations/20260105_rate_limiting_system.sql` |
| 11 | `feat: port audit logging enhancement` | Tenant | `supabase/migrations/20260105_audit_logging_enhancement.sql` |
| 12 | `feat: port storage RLS complete` | Tenant | `supabase/migrations/20260105_storage_rls_complete.sql` |
| 13 | `feat: port health check monitoring` | Tenant | `supabase/migrations/20260105_health_check_monitoring.sql` |
| 14 | `docs: add migration and function READMEs` | Standalone + Tenant | `supabase/migrations/README.md`, `supabase/functions/README.md` |
| 15 | `test: port standalone frontend test coverage` | Tenant | Review and port generic test files |

### After each port
- Run `grep -ri "tenant_id\|tenant_admin\|workspace_id"` on ported files
- Run `git ls-files | grep -E '\.env'` to ensure no env leaks
- Update `FEATURE_HARVEST_IMPLEMENTATION_LOG.md`

### Final validation
```bash
cd frontend && npm ci && npm run build
cd landing-page && npm ci && npm run build
cd .. && rm -rf frontend/node_modules landing-page/node_modules frontend/build landing-page/.next landing-page/out
git status --short
```

### Push
```bash
git push origin consolidation/standalone-feature-harvest-20260609
```

---

## 13. Backup/Archive/Delete Plan for Old Local Instances

### Phase A: Create git bundles for all git repos

```bash
BACKUP="/Users/ashwin/Desktop/AI Projects/_OLD_ALUMNI_INSTANCES_ARCHIVE_20260609"
mkdir -p "$BACKUP"

git -C "/Users/ashwin/Desktop/AI Projects/Alumni Standalone" bundle create "$BACKUP/alumni-standalone.bundle" --all
git -C "/Users/ashwin/Desktop/AI Projects/Alumni Tenant" bundle create "$BACKUP/alumni-tenant.bundle" --all
git -C "/Users/ashwin/Desktop/AI Projects/Don't delete AMET Supabase backup/AMET full project backup before Handover" bundle create "$BACKUP/amet-backup.bundle" --all
```

### Phase B: Move non-git folders

```bash
mv "/Users/ashwin/Desktop/AI Projects/Backup/Alumni Standalone-74727f50" "$BACKUP/"
mv "/Users/ashwin/Desktop/AI Projects/Backup/ForgeCircle_EVIDENCE_VAULT" "$BACKUP/"
mv "/Users/ashwin/Desktop/AI Projects/Backup/ForgeCircle_TRASH_REVIEW" "$BACKUP/"
mv "/Users/ashwin/Desktop/AI Projects/Backup/_NODE_MODULES_BACKUP_74727f50" "$BACKUP/"
```

### Phase C: Delete Windsurf worktrees

```bash
rm -rf "/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50"
rm -rf "/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-ad1f3533"
rm -rf "/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-c8b8d18f"
```

### Phase D: After 7-day hold, delete

```bash
rm -rf "/Users/ashwin/Desktop/AI Projects/Alumni Standalone"
rm -rf "/Users/ashwin/Desktop/AI Projects/Alumni Tenant"
rm -rf "/Users/ashwin/Desktop/AI Projects/Don't delete AMET Supabase backup"
```

**Only execute Phase D after:**
- consolidation branch is pushed
- builds pass
- feature smoke tests pass
- GitHub has final source of truth
- explicit human approval

---

## 14. Final Recommendation

**The canonical clean rescue repo (`Alumni-Standalone-CLEAN-RESCUE`, branch `rescue/clean-product-snapshot-20260609`) is already the best standalone alumni product codebase.**

It has:
- More Supabase edge functions (23 vs 3-5)
- More frontend components (Jobs: 37 vs 26-28)
- The only landing page
- The only email template system
- The only VerifyEmail + PendingApproval flows
- No tenant architecture
- Minimal AMET references (documentation only)
- Clean build
- Working local dev

**Recommended next steps:**
1. Create PR from `rescue/clean-product-snapshot-20260609` to `main`
2. Optionally port the 6-8 high-priority migrations from Phase 12 into a follow-up branch
3. Archive old instances after 7-day hold
4. Rotate secrets before public release
5. Add test coverage as a backlog item

---

**DISCOVERY COMPLETE. Awaiting approval before porting features or deleting local instances.**
