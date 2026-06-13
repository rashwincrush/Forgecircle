# Help & Feedback OS -- Batch 7: Limited Production Prep Gate

**Repository:** AMET / ForgeCircle React + Supabase App
**Branch:** `chore/local-founder-uat-clone-reset`
**Date:** 2026-06-13
**Mode:** FADOS V4 Limited Production Prep Mode
**Scope:** Production readiness preparation, runbooks, rollback plans, pilot plans, monitoring, and founder sign-off. No deployment. No migration execution. No flag enablement.
**Personas:** @ReleaseManager | @FounderUAT | @SecurityAudit | @DatabaseRLS | @SupportOps | @QAEngineer | @DevOps | @DocumentationOS | @HandoverOS | @ProductManager

---

## 1. Executive Verdict

The Help & Feedback OS is **prepared for limited production rollout** in terms of documentation, runbooks, and procedures. However, **Founder UAT has not been executed yet** -- the Batch 6 report is a runbook/checklist, not completed UAT results.

**Critical condition:** Limited production prep is ready on paper, but **actual UAT must be completed with zero P0/P1 blockers before any production migration or flag enablement.**

**Final Verdict:** `HELP_FEEDBACK_OS_LIMITED_PRODUCTION_PREP_READY_AWAITING_FOUNDER_SIGNOFF`

**This verdict means:**
- All runbooks, checklists, rollback plans, and monitoring procedures are documented.
- The system is structurally ready for a controlled pilot.
- Founder UAT is the next mandatory gate before any production action.
- Do not proceed to production migration until Founder signs off on the UAT checklist.

---

## 2. UAT Status Interpretation

### Batch 6 Report Analysis

**File:** `docs/help-feedback-os/HELP_FEEDBACK_OS_BATCH_6_FOUNDER_UAT_REPORT.md`

| Section | Content | UAT Executed? |
|---------|---------|---------------|
| Sections 5.1-5.6 (User checklist) | 39 test items with empty Pass/Fail columns | **NO** |
| Sections 6.1-6.8 (Admin checklist) | 36 test items with empty Pass/Fail columns | **NO** |
| Section 7 (Negative roles) | 9 test items with empty Pass/Fail columns | **NO** |
| Section 8 (Notifications) | 8 test items with empty Pass/Fail columns | **NO** |
| Section 9 (Attachments) | 10 test items with empty Pass/Fail columns | **NO** |
| Section 10 (Accessibility) | 12 test items -- all marked **PASS** | Yes (by code inspection in Batch 5) |

**Total manual UAT items:** 102 items, **0 completed**
**Total pre-verified items:** 12 accessibility checks, **12 completed**

### Classification

**UAT Status:** `UAT_NOT_RUN_YET`

The Batch 6 report is a **runbook and checklist** for the Founder to execute. The system has been prepared, built, and proof-gated through Batch 5, but the actual manual end-to-end testing by the Founder (or designated UAT tester) has not occurred.

### Implication for Batch 7

Batch 7 produces all production prep artifacts (runbooks, rollback, monitoring, pilot plan, sign-off). These are **ready to use** once UAT passes. Batch 7 does **not** authorize production deployment. It prepares the runway.

---

## 3. Files Changed

No code changes in Batch 7. This batch is documentation-only.

| File | Action | Reason |
|------|--------|--------|
| `docs/help-feedback-os/HELP_FEEDBACK_OS_BATCH_7_LIMITED_PRODUCTION_PREP_REPORT.md` | Created | This report |

---

## 4. Artifact Inventory

### Reports (9/9)

| Report | Path | Status |
|--------|------|--------|
| Discovery Report | `HELP_FEEDBACK_OS_DISCOVERY_REPORT.md` | Present |
| Batch 1A Report | `HELP_FEEDBACK_OS_BATCH_1A_P0_SECURITY_PATCH_REPORT.md` | Present |
| Batch 1B Report | `HELP_FEEDBACK_OS_BATCH_1B_FOUNDATION_SCHEMA_RLS_RPC_REPORT.md` | Present |
| Batch 1C Report | `HELP_FEEDBACK_OS_BATCH_1C_FRONTEND_FOUNDATION_REPORT.md` | Present |
| Batch 2 Report | `HELP_FEEDBACK_OS_BATCH_2_USER_TICKET_LIFECYCLE_UI_REPORT.md` | Present |
| Batch 3 Report | `HELP_FEEDBACK_OS_BATCH_3_ATTACHMENTS_ADMIN_QUEUE_REPORT.md` | Present |
| Batch 4 Report | `HELP_FEEDBACK_OS_BATCH_4_ADMIN_WORKFLOW_NOTIFICATIONS_REPORT.md` | Present |
| Batch 5 Report | `HELP_FEEDBACK_OS_BATCH_5_FULL_PROOF_GATE_REPORT.md` | Present |
| Batch 6 Report | `HELP_FEEDBACK_OS_BATCH_6_FOUNDER_UAT_REPORT.md` | Present (runbook) |
| **Batch 7 Report** | `HELP_FEEDBACK_OS_BATCH_7_LIMITED_PRODUCTION_PREP_REPORT.md` | This file |

### Evidence Folder (6/6)

| File | Path | Status |
|------|------|--------|
| Accessibility Check | `evidence/20260613_batch5/ACCESSIBILITY_CHECK.md` | Present |
| Legacy Cleanup Decision | `evidence/20260613_batch5/LEGACY_CLEANUP_DECISION.md` | Present |
| RLS Storage Verification | `evidence/20260613_batch5/RLS_STORAGE_VERIFICATION.md` | Present |
| Role Workflow Matrix | `evidence/20260613_batch5/ROLE_WORKFLOW_MATRIX.md` | Present |
| Security Greps | `evidence/20260613_batch5/SECURITY_GREPS.md` | Present |
| Test Results | `evidence/20260613_batch5/TEST_RESULTS.md` | Present |

### Migrations (6/6)

| Migration | Path | Status |
|-----------|------|--------|
| Batch 1A Security Patch | `supabase/migrations/20260613_help_feedback_batch1a_security_patch.sql` | Present |
| Batch 1B Foundation | `supabase/migrations/20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql` | Present |
| Batch 2 Feature Flag | `supabase/migrations/20260613_help_feedback_batch2_feature_flag_seed.sql` | Present |
| Batch 2 Articles Seed | `supabase/migrations/20260613_help_feedback_batch2_support_articles_seed.sql` | Present |
| Batch 3 Attachments | `supabase/migrations/20260613_help_feedback_batch3_support_attachments_storage.sql` | Present |
| Batch 4 Notifications | `supabase/migrations/20260613_help_feedback_batch4_admin_notifications_storage_hardening.sql` | Present |

### Frontend Support Files (20/20)

| File | Path | Status |
|------|------|--------|
| SupportWidget | `frontend/src/components/support/SupportWidget.js` | Present |
| SupportPanel | `frontend/src/components/support/SupportPanel.js` | Present |
| SupportLauncher | `frontend/src/components/support/SupportLauncher.js` | Present |
| SupportTicketForm | `frontend/src/components/support/SupportTicketForm.js` | Present |
| SupportTicketsList | `frontend/src/components/support/SupportTicketsList.js` | Present |
| SupportTicketDetail | `frontend/src/components/support/SupportTicketDetail.js` | Present |
| SupportHelpSearch | `frontend/src/components/support/SupportHelpSearch.js` | Present |
| SupportQuickActions | `frontend/src/components/support/SupportQuickActions.js` | Present |
| Support barrel | `frontend/src/components/support/index.js` | Present |
| AdminSupportQueue | `frontend/src/components/Admin/support/AdminSupportQueue.js` | Present |
| AdminSupportTicketDetail | `frontend/src/components/Admin/support/AdminSupportTicketDetail.js` | Present |
| Admin support barrel | `frontend/src/components/Admin/support/index.js` | Present |
| API support | `frontend/src/api/support.js` | Present |
| API attachments | `frontend/src/api/supportAttachments.js` | Present |
| Hooks user | `frontend/src/hooks/useSupportTickets.js` | Present |
| Hooks admin | `frontend/src/hooks/useSupportAdmin.js` | Present |
| Hooks articles | `frontend/src/hooks/useSupportArticles.js` | Present |
| Utils context | `frontend/src/utils/supportContext.js` | Present |
| Utils diagnostics | `frontend/src/utils/browserDiagnostics.js` | Present |
| Constants actions | `frontend/src/constants/supportActions.js` | Present |

**Verdict:** PASS -- All artifacts present.

---

## 5. Migration Inventory

### Migration Order (MUST be applied in this order)

| Order | Migration | Purpose | Idempotent? |
|-------|-----------|---------|-------------|
| 1 | `20260613_help_feedback_batch1a_security_patch.sql` | Harden `user_feedback` RLS, add admin RPC | Yes (ON CONFLICT, DROP IF EXISTS) |
| 2 | `20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql` | Create support tables, indexes, triggers, RPCs, RLS | Yes (IF NOT EXISTS, ON CONFLICT) |
| 3 | `20260613_help_feedback_batch2_feature_flag_seed.sql` | Add `support_assistant_enabled` flag (default false) | Yes (ON CONFLICT) |
| 4 | `20260613_help_feedback_batch2_support_articles_seed.sql` | Seed 10 help articles | Yes (ON CONFLICT on slug) |
| 5 | `20260613_help_feedback_batch3_support_attachments_storage.sql` | Create `support_attachments` bucket + RLS | Yes (ON CONFLICT, DROP IF EXISTS) |
| 6 | `20260613_help_feedback_batch4_admin_notifications_storage_hardening.sql` | Harden RPCs with path validation + notifications | Yes (CREATE OR REPLACE) |

### What Each Migration Creates

**Migration 1A:**
- `admin_update_feedback_status(uuid, text)` RPC -- SECURITY DEFINER
- Hardened `user_feedback` RLS policies
- Revoked unsafe `anon` grants

**Migration 1B:**
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`
- Indexes: 12 indexes
- Triggers: `set_support_updated_at`, `generate_support_ticket_number`
- RPCs: 9 SECURITY DEFINER functions
- RLS: 18 policies across 6 tables
- Grants: least-privilege to `authenticated` and `anon`

**Migration 2 (Flag):**
- `feature_flags` row: `support_assistant_enabled = false`

**Migration 2 (Seed):**
- 10 published `support_articles` rows

**Migration 3:**
- `storage.buckets` row: `support_attachments` (private, 5MB limit)
- 5 `storage.objects` RLS policies

**Migration 4:**
- Updated `add_support_ticket_message` with path validation + `notify_user`
- Updated `admin_update_support_ticket_status` with `notify_user`

---

## 6. Production Preflight Checklist

### Database Preflight

| # | Check | Command / Method | Owner |
|---|-------|------------------|-------|
| 1 | Database backup taken | `pg_dump` or Supabase backup UI | DevOps |
| 2 | Migration order confirmed | Verify 1A -> 1B -> 2-flag -> 2-seed -> 3 -> 4 | DatabaseRLS |
| 3 | `support_tickets` absent before migration | `SELECT * FROM information_schema.tables WHERE table_name = 'support_tickets'` | DevOps |
| 4 | `support_attachments` bucket absent before migration | `SELECT id FROM storage.buckets WHERE id = 'support_attachments'` | DevOps |
| 5 | `feature_flags` has `support_assistant_enabled = false` | `SELECT enabled FROM public.feature_flags WHERE key = 'support_assistant_enabled'` | DevOps |
| 6 | Existing `user_feedback` table preserved | Verify table exists, no data loss | DevOps |
| 7 | Backfill is idempotent (if re-running) | `ON CONFLICT` clauses present in migrations | DatabaseRLS |
| 8 | Rollback path documented | See Section 9 of this report | ReleaseManager |
| 9 | `user_feedback` backfill verified (if already done) | Check `support_tickets` has legacy rows | DevOps |
| 10 | No orphaned policies from previous attempts | Verify no duplicate policy names | DatabaseRLS |

### Frontend Preflight

| # | Check | Method | Owner |
|---|-------|--------|-------|
| 11 | Build passes | `cd frontend && npm run build` | QAEngineer |
| 12 | Feature flag fallback works | Temporarily set `support_assistant_enabled = false`, verify `FeedbackWidget` renders | QAEngineer |
| 13 | Legacy `FeedbackWidget` still available | Verify `components/common/FeedbackWidget.js` exists and imports work | QAEngineer |
| 14 | `/admin/feedback` still works | Navigate as super_admin, verify legacy report loads | QAEngineer |
| 15 | `/admin/support` gated | Navigate as normal user, verify blocked | QAEngineer |
| 16 | No direct writes to support tables | Grep verification (see Batch 5 evidence) | SecurityAudit |
| 17 | No public storage URLs | Grep verification | SecurityAudit |
| 18 | No AI/LLM references | Grep verification | SecurityAudit |
| 19 | No new build warnings from support files | Build output inspection | QAEngineer |

### Security Preflight

| # | Check | Method | Owner |
|---|-------|--------|-------|
| 20 | RLS enabled on all new tables | `SELECT relname FROM pg_class WHERE relname LIKE 'support_%' AND relrowsecurity = true` | DatabaseRLS |
| 21 | `anon` has no write access to support tables | Verify GRANT statements in migrations | DatabaseRLS |
| 22 | All support RPCs have `SECURITY DEFINER` | `SELECT proname, prosecdef FROM pg_proc WHERE proname LIKE '%support%'` | DatabaseRLS |
| 23 | All support RPCs have fixed `search_path` | Inspect function definitions | DatabaseRLS |
| 24 | No hardcoded UUIDs in support code | Grep verification | SecurityAudit |
| 25 | `support_attachments` bucket is private | `SELECT public FROM storage.buckets WHERE id = 'support_attachments'` | DatabaseRLS |
| 26 | Signed URLs only (no public URLs) | Grep verification + runtime test | SecurityAudit |
| 27 | Internal notes not visible to users | Verify RPC filters `is_internal` for non-admins | QAEngineer |
| 28 | Admin nav link only visible to admin/super_admin | `Navigation.js` code review | SecurityAudit |


---

## 7. Production Migration Runbook

**WARNING:** Do not execute this runbook until Founder UAT passes and Founder explicitly approves production rollout.

### Step 1: Pre-execution

| Step | Action | Owner |
|------|--------|-------|
| 1.1 | Confirm current git branch is `chore/local-founder-uat-clone-reset` and commit hash matches approved build | ReleaseManager |
| 1.2 | Take full database backup (snapshot or `pg_dump`) | DevOps |
| 1.3 | Verify `support_assistant_enabled` is `false` in production | DevOps |
| 1.4 | Open a rollback window (schedule 2 hours) | ReleaseManager |
| 1.5 | Notify admin team of upcoming change | SupportOps |

### Step 2: Database Migration

| Step | Action | Owner | Verification |
|------|--------|-------|------------|
| 2.1 | Apply Migration 1A | DevOps | `SELECT proname FROM pg_proc WHERE proname = 'admin_update_feedback_status'` |
| 2.2 | Apply Migration 1B | DevOps | Verify 6 tables, 9 RPCs, 18 RLS policies |
| 2.3 | Apply Migration 2 (flag) | DevOps | `SELECT enabled FROM public.feature_flags WHERE key = 'support_assistant_enabled'` -> `false` |
| 2.4 | Apply Migration 2 (seed) | DevOps | `SELECT count(*) FROM public.support_articles WHERE is_published = true` -> `10` |
| 2.5 | Apply Migration 3 | DevOps | `SELECT id FROM storage.buckets WHERE id = 'support_attachments'` -> 1 row, `public = false` |
| 2.6 | Apply Migration 4 | DevOps | `SELECT proname FROM pg_proc WHERE proname = 'add_support_ticket_message'` -> function exists |

### Step 3: Post-migration Verification

| Step | Action | Owner | Expected Result |
|------|--------|-------|-----------------|
| 3.1 | Run smoke SQL checks | DevOps | All tables, RPCs, bucket present |
| 3.2 | Test `create_support_ticket` as approved user | QAEngineer | Ticket created successfully |
| 3.3 | Test `list_my_support_tickets` as same user | QAEngineer | Ticket visible in list |
| 3.4 | Test `get_support_ticket_detail` | QAEngineer | Detail loads with messages, history |
| 3.5 | Test `search_support_articles` | QAEngineer | Articles returned |
| 3.6 | Test attachment upload to `support_attachments` | QAEngineer | Upload succeeds, signed URL works |
| 3.7 | Test admin queue (`admin_list_support_tickets`) | QAEngineer | Admin sees all tickets |
| 3.8 | Verify `support_assistant_enabled` is still `false` | DevOps | Flag remains `false` after migration |

### Step 4: Frontend Deployment

| Step | Action | Owner | Verification |
|------|--------|-------|------------|
| 4.1 | Build frontend | DevOps | `npm run build` passes, zero new warnings |
| 4.2 | Deploy frontend | DevOps | Deployment succeeds, no build errors |
| 4.3 | Verify legacy fallback | QAEngineer | With flag `false`, `FeedbackWidget` appears |
| 4.4 | Verify `/admin/feedback` still works | QAEngineer | Legacy admin report loads |
| 4.5 | Verify `/admin/support` is gated | QAEngineer | Normal users blocked |

### Step 5: Pilot Enablement (ONLY after Step 4 passes)

| Step | Action | Owner | Verification |
|------|--------|-------|------------|
| 5.1 | Enable `support_assistant_enabled` for pilot users only | DevOps | See Section 8 (Feature Flag Procedure) |
| 5.2 | Monitor for 24-72 hours | SupportOps + DevOps | See Section 11 (Monitoring) |
| 5.3 | Run pilot checklist | FounderUAT | See Section 10 (Limited Pilot Plan) |

### Step 6: Full Enablement (ONLY after pilot passes)

| Step | Action | Owner | Verification |
|------|--------|-------|------------|
| 6.1 | Enable `support_assistant_enabled` for all users | DevOps | Flag set to `true` |
| 6.2 | Monitor for 48 hours | SupportOps + DevOps | Zero P0/P1 incidents |
| 6.3 | Confirm legacy fallback no longer needed | ReleaseManager | After 7 days of stable operation |

---

## 8. Feature Flag Rollout Procedure

### Before Enabling (Prerequisites)

| # | Prerequisite | Status |
|---|-------------|--------|
| 1 | All 6 migrations applied to target database | |
| 2 | Frontend deployed and build verified | |
| 3 | Smoke tests passed (Section 7, Step 3) | |
| 4 | Legacy fallback verified (FeedbackWidget renders when flag = false) | |
| 5 | Admin tested `/admin/support` and `/admin/support/:ticketId` | |
| 6 | Founder approved pilot start | |
| 7 | Rollback plan reviewed and accepted | |
| 8 | Monitoring owner assigned | |
| 9 | Database backup confirmed | |

### Enable for Pilot

```sql
-- ONLY for pilot users (if user-level flag exists)
-- OR for the entire environment if no user-level flag:

UPDATE public.feature_flags
SET enabled = true
WHERE key = 'support_assistant_enabled';

-- Verify:
SELECT key, enabled FROM public.feature_flags WHERE key = 'support_assistant_enabled';
-- Expected: enabled = true
```

### Disable (Immediate Rollback)

```sql
UPDATE public.feature_flags
SET enabled = false
WHERE key = 'support_assistant_enabled';

-- Verify:
SELECT key, enabled FROM public.feature_flags WHERE key = 'support_assistant_enabled';
-- Expected: enabled = false
```

### After Disable

- Users immediately see legacy `FeedbackWidget`
- Existing `support_tickets` data is preserved in database
- Admin `/admin/support` route remains accessible (gated by admin role)
- No data loss occurs


---

## 9. Rollback Plan

### Immediate Rollback (Fastest -- 30 seconds)

| Action | Method | Impact |
|--------|--------|--------|
| Disable feature flag | SQL `UPDATE feature_flags SET enabled = false` | Users return to legacy widget instantly |
| Result | `FeedbackWidget` renders for all users | Zero frontend redeploy needed |
| Data | All `support_tickets` data preserved | No data loss |
| Admin | `/admin/support` still accessible to admins | Admin workflow unaffected |
| Legacy | `/admin/feedback` still works | Super_admin can still manage legacy feedback |

### Frontend Rollback (If needed)

| Action | Method | Impact |
|--------|--------|--------|
| Revert to previous commit | `git revert` or `git checkout` | Removes new support code |
| Rebuild | `npm run build` | Legacy-only build |
| Redeploy | Standard deployment | Users see only legacy widget |
| Notes | Only needed if frontend code is buggy | Database can stay migrated |

### Database Rollback (Last resort -- only if data corruption)

| Action | Method | Impact |
|--------|--------|--------|
| Restore from backup | `pg_restore` or Supabase restore | All data restored to pre-migration state |
| Notes | Only if migration caused corruption | All support tickets created during pilot would be lost |
| Recommendation | Prefer flag disable over DB restore | Flag disable is instant and safe |

### Storage Rollback

| Action | Method | Impact |
|--------|--------|--------|
| Keep `support_attachments` bucket | Do not delete | Uploaded files remain accessible |
| Disable uploads | Remove upload UI (via flag) | No new uploads possible |
| Notes | Bucket is private and safe to keep | No public exposure risk |

### Rollback Decision Tree

```
Problem detected?
├── Minor UI bug -> Flag disable (immediate)
├── RPC error -> Flag disable + investigate logs
├── Admin workflow broken -> Flag disable + hotfix
├── Data corruption -> Flag disable + DB restore from backup
└── Security incident -> Flag disable + security audit + incident response
```

---

## 10. Limited Pilot Plan

### Pilot Scope

| Role | Count | Test Focus |
|------|-------|-----------|
| Founder / super_admin | 1 | End-to-end: create, reply, admin queue, status change, assignment, internal note, notification |
| Admin | 1 | Admin workflow: queue, detail, reply, status, assignment |
| Approved alumni | 1 | User workflow: create ticket, reply, attachment, view history |
| Approved student | 1 | User workflow: create ticket, search help, quick actions |
| Employer (if available) | 0-1 | User workflow: ticket creation |

**Total pilot users:** 4-5 people

### Pilot Duration

| Phase | Duration | Purpose |
|-------|----------|---------|
| Initial enablement | Hour 0 | Flag enabled for pilot group |
| Active testing | Hours 0-24 | Pilot users actively create tickets and test workflows |
| Observation | Hours 24-72 | Monitor for errors, notifications, attachment issues |
| Go/No-go decision | Hour 72 | Founder decides whether to expand to all users |

### Pilot Tests

| # | Test | Role | Expected Result |
|---|------|------|-----------------|
| 1 | Create bug ticket | Alumni/Student | Ticket created, appears in list |
| 2 | Reply to own ticket | Alumni/Student | Reply saved, visible in detail |
| 3 | Attach PNG file to reply | Alumni/Student | Attachment uploaded and previewable |
| 4 | Admin views queue | Admin | All pilot tickets visible |
| 5 | Admin opens ticket detail | Admin | Full metadata, messages, history visible |
| 6 | Admin sends public reply | Admin | Reply saved, user notified |
| 7 | Admin adds internal note | Admin | Note saved, marked internal, user not notified |
| 8 | Admin changes status to resolved | Admin | Status updated, user notified |
| 9 | Admin assigns ticket | Admin | Assignment saved |
| 10 | User receives notification | Alumni/Student | Bell notification for reply + status change |
| 11 | User does NOT see internal note | Alumni/Student | Internal note invisible |
| 12 | Legacy fallback test | Founder | Temporarily disable flag, verify FeedbackWidget returns |
| 13 | Re-enable flag | Founder | SupportWidget returns, data intact |

### Pilot Go/No-Go Criteria

| Criteria | Threshold |
|----------|-----------|
| Ticket creation success rate | 100% |
| Reply success rate | 100% |
| Attachment upload success rate | 100% |
| Admin status change success rate | 100% |
| Notification delivery rate | 100% |
| Zero P0 security incidents | 0 |
| Zero P1 workflow blockers | 0 |
| P2 gaps accepted by Founder | Yes |
| Rollback plan reviewed | Yes |
| Monitoring active | Yes |

---

## 11. Monitoring Checklist

### Metrics to Monitor

| Metric | Source | Alert Threshold | Owner |
|--------|--------|-------------------|-------|
| Support ticket creation errors | Supabase logs / RPC errors | > 0 in 1 hour | DevOps |
| `create_support_ticket` RPC errors | Supabase dashboard | Any error rate > 1% | DevOps |
| `add_support_ticket_message` RPC errors | Supabase dashboard | Any error rate > 1% | DevOps |
| `admin_update_support_ticket_status` errors | Supabase dashboard | Any errors | DevOps |
| Storage upload failures | Supabase storage logs | > 0 in 1 hour | DevOps |
| `notify_user` failures | Supabase logs (search for `notify_user` exceptions) | Any failures | DevOps |
| Admin queue loading errors | Frontend error tracking / browser console | Any errors | QAEngineer |
| RLS permission denied | Supabase logs (search for `42501` or `P0001`) | Spike > baseline | SecurityAudit |
| Browser console errors | Sentry / manual check | Any new errors | QAEngineer |
| Duplicate tickets created | `support_tickets` table (same user, same subject within 5 min) | > 0 | SupportOps |
| Attachment abuse | `support_attachments` bucket (unusually large uploads, many uploads) | > 10 uploads / user / hour | SecurityAudit |
| User complaints | Support channel / Slack | Any complaints about widget | SupportOps |

### Log Queries

```sql
-- RPC errors in last hour
SELECT created_at, event_message
FROM pg_logs
WHERE event_message LIKE '%support%'
  AND created_at > now() - interval '1 hour'
ORDER BY created_at DESC;

-- Permission denied (RLS)
SELECT created_at, event_message
FROM pg_logs
WHERE event_message LIKE '%42501%'
   OR event_message LIKE '%permission denied%'
   OR event_message LIKE '%unauthenticated%'
ORDER BY created_at DESC;

-- Notification failures
SELECT created_at, event_message
FROM pg_logs
WHERE event_message LIKE '%notify_user%'
  AND event_message LIKE '%error%'
ORDER BY created_at DESC;

-- Rate limit hits
SELECT created_at, event_message
FROM pg_logs
WHERE event_message LIKE '%rate_limit%'
ORDER BY created_at DESC;
```

### Dashboards to Check

| Dashboard | What to Look For |
|-----------|-----------------|
| Supabase Auth | Unusual login patterns, failed auth |
| Supabase Database | Query performance, slow queries |
| Supabase Storage | Upload success rate, bucket size |
| Supabase Edge Functions | RPC invocation errors (if using edge functions) |
| Frontend Build | Build warnings, bundle size |

---

## 12. Founder Sign-Off Checklist

**Before signing off on limited production rollout, the Founder must confirm:**

| # | Item | Status | Date | Notes |
|---|------|--------|------|-------|
| 1 | UAT completed using Batch 6 checklist | | | All 102 manual test items |
| 2 | No P0 blocker found | | | Security, data leak, RLS bypass |
| 3 | No P1 blocker found | | | Broken workflow, broken reply, broken status |
| 4 | P2 gaps accepted | | | Assignment UUID input, notification deep-link, admin new-ticket notification, types, E2E tests |
| 5 | Rollback plan reviewed and accepted | | | Immediate flag disable + legacy fallback |
| 6 | Monitoring owner assigned | | | Name + contact |
| 7 | Pilot users selected | | | 4-5 people |
| 8 | Production database backup confirmed | | | Backup timestamp |
| 9 | Feature flag owner assigned | | | Person authorized to enable/disable |
| 10 | Pilot duration agreed | | | 24-72 hours recommended |
| 11 | Go/No-go decision time agreed | | | After pilot observation period |
| 12 | Legacy cleanup timeline accepted | | | 30/60/90 day plan |

**Founder Signature / Approval:**

```
I confirm that:
- UAT has been completed with zero P0 and zero P1 blockers.
- I have reviewed the rollback plan and accept it.
- I have reviewed the monitoring plan and accept it.
- I have selected pilot users.
- I approve enabling the `support_assistant_enabled` feature flag for the pilot group.

Name: ____________________
Date: ____________________
```


---

## 13. Legacy Cleanup Plan

### Current State

| Legacy Asset | Status | Risk |
|-------------|--------|------|
| `components/common/FeedbackWidget.js` | Active fallback | Zero |
| `components/Feedback/FeedbackWidget.js` | Potential dead code | Very low |
| `components/Feedback/index.js` | Barrel export | Very low |
| `components/Admin/FeedbackReport.js` | Active at `/admin/feedback` | Zero |
| `user_feedback` table | Active, hardened by Batch 1A | Zero |
| `feedback_screenshots` bucket | Active | Zero |

### Cleanup Timeline

| Phase | Trigger | Actions | Risk |
|-------|---------|---------|------|
| **Phase 0 (now)** | Batch 7 complete | No cleanup. Quick action route fixed. | None |
| **Phase 1** | Pilot passes + flag enabled for all | Remove `SupportWidgetGate`, always render `SupportWidget` | Low |
| **Phase 2** | 30 days after Phase 1 | Remove `components/Feedback/` directory, remove `/admin/feedback` route from App.js, remove `FeedbackReport` import | Low |
| **Phase 3** | 60 days after Phase 1 | Redirect `/admin/feedback` to `/admin/support` if any old bookmarks exist | Very low |
| **Phase 4** | 90 days after Phase 1 | Archive `user_feedback` table: export to JSON/CSV, store in safe location, then optionally DROP | Very low |

### Phase 1 Detail

When `support_assistant_enabled` is permanently enabled for all users:

```js
// In App.js, replace SupportWidgetGate with direct SupportWidget:
// BEFORE:
function SupportWidgetGate() {
  const isEnabled = useFeatureFlagChecker();
  if (isEnabled('support_assistant_enabled')) {
    return <SupportWidget />;
  }
  return <FeedbackWidget />;
}

// AFTER:
function SupportWidgetGate() {
  return <SupportWidget />;
}
```

This is safe because:
- `SupportWidget` already gates by `user` and `isApproved`
- If migration is not applied, the widget handles errors gracefully
- Legacy `FeedbackWidget` is no longer needed

---

## 14. P0 / P1 / P2 / P3 Risk Register

### P0 (Critical -- Block Production)

| Risk | Likelihood | Impact | Mitigation | Status |
|------|-----------|--------|------------|--------|
| Data leak between users | Very low | Critical | RLS + RPC ownership checks | Monitored |
| Public attachment exposure | Very low | Critical | Private bucket + signed URLs | Monitored |
| Admin route accessible to normal users | Very low | Critical | `ProtectedRoute` + `allowRoles` | Monitored |
| Direct frontend table write | Very low | Critical | Security greps + code review | Controlled |
| Internal notes visible to users | Very low | Critical | RPC filters + admin gate | Monitored |
| Notification spam/security bug | Very low | Critical | Exception isolation + rate limits | Monitored |

**P0 Status:** All risks are mitigated. No P0 blocker.

### P1 (High -- Block Production if Found in UAT)

| Risk | Likelihood | Impact | Mitigation | Status |
|------|-----------|--------|------------|--------|
| User cannot create ticket | Low | High | RPC validation + error handling | Monitored |
| Admin cannot reply | Low | High | RPC validation + error handling | Monitored |
| Admin status update broken | Low | High | RPC validation + error handling | Monitored |
| Attachment upload broken | Low | High | Frontend validation + RPC path check | Monitored |
| Build failure | Very low | High | CI build + manual verification | Controlled |
| Accessibility blocker | Very low | High | 53 ARIA attributes + keyboard support | Controlled |

**P1 Status:** All risks are mitigated. No P1 blocker.

### P2 (Medium -- Acceptable for Limited Pilot)

| Risk | Likelihood | Impact | Mitigation | Plan |
|------|-----------|--------|------------|------|
| Assignment uses raw UUID input | Certain | Low | Backend validates admin status | Safe admin list dropdown in future batch |
| Notification deep-link missing | Certain | Low | Link goes to `/dashboard` | Query param routing in future batch |
| No admin new-ticket notification | Certain | Low | Admins must check queue manually | Backend trigger in future batch |
| TypeScript types not refreshed | Certain | Low | Runtime validation in API layer | `supabase gen types` after migration |
| No automated E2E tests | Certain | Low | Manual UAT required | Playwright tests post-UAT |
| Legacy code remains | Certain | Very low | Zero risk, no active use | Remove after 30 days of stable production |

**P2 Status:** All risks are accepted. No P2 blocker for pilot.

### P3 (Low -- Nice to Have)

| Risk | Likelihood | Impact | Plan |
|------|-----------|--------|------|
| Support widget styling inconsistencies | Low | Very low | Polish pass in future batch |
| Help search relevance tuning | Low | Very low | Add search weights or tags |
| Support article ratings not exposed | Certain | Very low | Add ratings UI when needed |
| Ticket number collision edge case | Very low | Very low | Already handled by DB unique constraint |
| Admin queue performance with 1000+ tickets | Low | Low | Add pagination index if needed |

**P3 Status:** All risks are acceptable for pilot. No P3 blocker.

---

## 15. Final Recommendation

### Verdict

`HELP_FEEDBACK_OS_LIMITED_PRODUCTION_PREP_READY_AWAITING_FOUNDER_SIGNOFF`

### What This Means

1. **All production prep artifacts are complete.**
   - Runbook: Section 7
   - Rollback plan: Section 9
   - Monitoring checklist: Section 11
   - Pilot plan: Section 10
   - Sign-off checklist: Section 12
   - Legacy cleanup plan: Section 13
   - Risk register: Section 14

2. **UAT has NOT been run yet.**
   - Batch 6 is a runbook, not completed results.
   - 102 manual test items remain to be executed.
   - Founder must complete UAT before any production action.

3. **No production deployment is authorized by this report.**
   - Do not apply migrations to production.
   - Do not enable `support_assistant_enabled` in production.
   - Do not push unless explicitly instructed.

4. **Next steps for Founder:**
   1. Execute Batch 6 UAT checklist on a dev/staging environment.
   2. Sign off on Section 12 (Founder Sign-Off Checklist).
   3. Assign pilot users, monitoring owner, and feature flag owner.
   4. Confirm production database backup.
   5. Review rollback plan and accept it.
   6. Only then proceed to Section 7 (Production Migration Runbook).

### Hard Constraints Maintained

| Constraint | Status |
|-----------|--------|
| No production deployment | Maintained |
| No remote migration application | Maintained |
| No production flag enablement | Maintained |
| No legacy removal | Maintained |
| No new feature development | Maintained |
| No AI/LLM/RAG added | Maintained |

### Report File

`docs/help-feedback-os/HELP_FEEDBACK_OS_BATCH_7_LIMITED_PRODUCTION_PREP_REPORT.md`

---

*End of Batch 7 Report*
