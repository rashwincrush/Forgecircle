# RC P0/P1 Closure Discovery Report

**Date:** 2026-06-24  
**Branch:** `fados-role-workflow-closure-2026-06-17`  
**Scope:** Controlled pilot/demo-ready package for existing feature set only. No new modules, no stack migration, no full payment/SSO/SCIM/mobile implementation.  
**Mode:** Discovery / Read-only. No code edits, no deploys, no destructive SQL, no secret exposure.  
**Personas engaged:** `@EnterpriseProdReadiness`, `@DatabaseRLS`, `@SecurityAudit`, `@QAEngineer`, `@ClaimSafety`, `@ProductManager`

---

## 1. Executive Summary

The repository is on a feature-rich React + Supabase alumni platform. The latest known validation run returned **62 passed, 6 skipped, 0 flaky, 0 failed** (per founder context), but the remaining skips and hard blockers are concentrated in four areas that must be closed before a controlled pilot/demo:

| Area | Status | Key Finding |
|---|---|---|
| **Placement backend enforcement** | 🔴 P0 gap | `create_placement_offer` and 9+ other placement RPCs have **no** `placements_enabled` feature-flag check in the active migration chain. The proposed fix is in `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` but it is **not yet applied** and it only covers 1 of 10 placement RPCs. |
| **AI edge function readiness** | 🟡 P0/P1 border | 6 edge functions exist and are hardened (rate limiting, PII redaction, fallback chain), but there are **no deployment markers** and **no E2E/smoke tests**. Four frontend AI helpers still return hardcoded fallback text instead of calling the edge functions. |
| **Pending/rejected lifecycle seed** | 🔴 P0 gap | `scripts/seed-canonical-approval-state-e2e.js` exists to create the canonical pending/rejected accounts, but it is **not wired into CI**. The three `alumni-lifecycle.spec.ts` tests for pending/rejected states remain skipped. |
| **Customer-facing unsupported claims** | 🔴 P0 legal risk | Landing, pricing, and FAQ pages contain claims that imply production-ready enterprise features, GDPR/DPDP compliance, real payments, live WhatsApp/SMS/push, and unsubstantiated placement outcome metrics. |

**Verdict for this discovery pass:** The repository is **not yet RC_APPROVED**. It can reach **RC_CONDITIONALLY_APPROVED** for a controlled synthetic pilot/demo if the minimal fixes below are completed and the forbidden claims are removed or softened.

---

## 2. Proven Evidence

### 2.1 Repo & Migration Chain

- **Branch:** `fados-role-workflow-closure-2026-06-17`.
- **Active migration chain** (per `supabase/migrations/README_ACTIVE_CHAIN.md`):
  - `20241207_000000_baseline_schema.sql` — baseline schema, 189 tables, all with RLS enabled.
  - `20260622090026_p0b2_export_hardening.sql` — export rate limiting + denial audit.
  - `20260623_gdpr_dpdp_privacy_foundation.sql` — privacy tables + safe RPCs.
- **Proposed migrations** (pending staging review, not applied):
  - `20260624_210100_p0e1_storage_bucket_rls_active_chain.sql`
  - `20260624_210200_p0e3_feature_flag_backend_enforcement.sql` — alumni giving flag check.
  - `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` — mentorship + placement flag checks.
- **Legacy archive:** 80+ files in `supabase/migrations_legacy_archived/`. Functions such as `get_feature_flags_for_user()` and `get_user_plan()` are in the archive, not the active chain.

### 2.2 Placement RPCs — Active Baseline Has No Feature-Flag Enforcement

The following functions in `20241207_000000_baseline_schema.sql` are reachable by authenticated users and do **not** check `placements_enabled`:

| RPC | Line | Role/Access Check | `placements_enabled` Check |
|---|---|---|---|
| `create_placement_offer` | 9721 | admin/super_admin | ❌ missing |
| `schedule_interview` | 32569 | admin/super_admin | ❌ missing |
| `record_interview_feedback` | 29976 | admin/super_admin | ❌ missing |
| `withdraw_placement_offer` | 40848 | admin/super_admin | ❌ missing |
| `respond_to_placement_offer` | 31565 | applicant (student/alumni) | ❌ missing |
| `update_application_pipeline_status` | 37842 | admin/super_admin | ❌ missing |
| `get_drive_applicants` | 15924 | admin/super_admin | ❌ missing |
| `get_eligible_students_for_drive` | 16002 | admin/super_admin | ❌ missing |
| `get_placement_drive_summary` | 19713 | admin/super_admin | ❌ missing |
| `check_student_eligibility` | 7136 | student/alumni | ❌ missing |

**Proposed fix:** `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` adds a `placements_enabled` check only to `create_placement_offer` (lines 305–310). The other 9 RPCs remain unprotected in the proposal.

**Frontend gating:** `frontend/src/App.js` wraps admin placement routes in `isEnabled('placements_enabled')`, and `frontend/src/components/Placement/PlacementFeatureGate.jsx` gates student/alumni UI. This is UX-only; it does not prevent direct RPC calls.

**Frontend API layer:** `frontend/src/api/placementApi.js` calls the RPCs without its own flag check (it relies on the backend). Lines 322–326 call `create_placement_offer`; lines 252–272 call `schedule_interview` / `record_interview_feedback`; lines 395–411 call offer response/withdraw.

### 2.3 AI Edge Functions — Implemented, Not Fully Deployed or Tested

**Functions that exist and are hardened:**
- `supabase/functions/ai-job-post-assistant/index.ts`
- `supabase/functions/check-job-fit/index.ts`
- `supabase/functions/generate-profile/index.ts`
- `supabase/functions/find-mentor-match/index.ts`
- `supabase/functions/tone-rewrite/index.ts`
- `supabase/functions/generate-alert-suggestions/index.ts`

**Shared safeguards:**
- `_shared/llmProxy.ts` — multi-provider fallback (Gemini → Groq → OpenRouter).
- `_shared/pii.ts` — redaction for name/email/phone/bio.
- `_shared/rateLimit.ts` — DB-backed rate limiting, 5–20/min per function.
- `_shared/aiLogger.ts` — usage logging to `ai_usage_logs`.
- `_shared/responseHelpers.ts` — JSON extraction and validation.

**Frontend integration gaps:**
- `frontend/src/services/aiJobService.js` calls `ai-job-post-assistant` directly.
- `frontend/src/services/groqService.js` still returns **hardcoded fallback suggestions** for `generateProfileCompletionSuggestions`, `generateJobImprovementSuggestions`, `generateMentorMatchSuggestions`, and `generateAnalyticsNarrative` instead of calling the corresponding edge functions.
- `frontend/src/components/Auth/Profile.js` uses `generateProfileCompletionSuggestions` (fallback).
- `frontend/src/components/Jobs/JobAlerts.js` uses `generateJobAlertSuggestions` (edge function).

**Test coverage:**
- `frontend/src/services/__tests__/aiJobService.test.js` — unit tests for the job-post helper.
- No E2E tests for any AI edge function.
- No smoke test for the fallback chain or provider failure.

**Deployment status:** No version comments, deployment timestamps, or README files inside function folders. Cannot prove from code alone whether the latest code is deployed to production.

### 2.4 Test Setup & Skipped Tests

**Canonical test accounts:** `frontend/tests/e2e/_canonical-accounts.ts` defines:
- `alumniPending`: `alumni.pending@forgecircle.in`
- `alumniRejected`: `alumni.rejected@forgecircle.in`

**Seed script exists:** `scripts/seed-canonical-approval-state-e2e.js` is designed to create these two accounts with the correct `approval_status` values. It is guarded: dry-run by default, requires `E2E_TEST_MODE=true`, a `--run-id`, and a non-production Supabase URL.

**CI wiring gap:** `.github/workflows/e2e-daily-tests.yml` runs `scripts/seed_golden_dataset.js` but **does not run** `scripts/seed-canonical-approval-state-e2e.js`.

**Skipped tests:** `frontend/tests/e2e/alumni-lifecycle.spec.ts` lines 37, 45, 56 are `test.skip` with comments explicitly stating the canonical accounts do not yet exist in the current DB.

**Backend enforcement test:** `frontend/tests/e2e/feature-flag-backend-enforcement.spec.ts` has `MIGRATION_APPLIED = false` (line 20) and is therefore skipped entirely.

### 2.5 Customer-Facing Claims Requiring Softening/Removal

| Claim | Location | Issue |
|---|---|---|
| GDPR/DPDP compliance language | `frontend/src/components/Landing/HomePage.js`, `frontend/src/pages/PrivacyPolicy.js` | Implies readiness/compliance; privacy policy is explicitly a draft placeholder and legal review is pending. |
| Online/real payments | `frontend/src/pages/PlanUpgradePage.jsx`, `frontend/src/components/Landing/HomePage.js` | No Stripe/Razorpay/PayPal integration; only manual/mock payment mode exists. |
| Unsubstantiated placement outcomes | `frontend/src/components/Landing/HomePage.js` | "40% increase in placements" and "67% improvement" with no disclosed source or methodology. |
| SSO/SAML/SCIM/API access | `frontend/src/pages/PricingPage.js`, `frontend/src/hooks/useFeatureFlag.js` | Feature flags exist, but SSO requires Supabase Enterprise plan, SCIM and API access are not implemented. |
| WhatsApp/SMS/push | `frontend/src/components/Notifications/NotificationSettings.jsx` | Marked as `coming_soon` in UI; not implemented. |
| White-label/custom branding | `frontend/src/components/Landing/HomePage.js`, `frontend/src/components/Landing/LandingPage.js` | CSS injection helper exists; custom domain/email templates are not implemented. |

---

## 3. Assumed / Not Verified

- **Production flag values:** It is assumed `placements_enabled` is `true` in the production DB because the admin UI is in use, but no direct evidence was inspected.
- **AI edge function deployment:** The functions are present in the repo and appear complete, but there is no code-level evidence that the latest versions are deployed to Supabase production.
- **AI provider keys:** It is assumed at least one of `GEMINI_API_KEY`, `GROQ_API_KEY`, or `OPENROUTER_API_KEY` is configured in Supabase, but no env file was inspected for values.
- **62 passed / 6 skipped run:** This was provided as founder context. The exact command, timestamp, and report artifact were not located in the repo during this scan.
- **Baseline RLS coverage:** The baseline migration states 189 tables with `ENABLE ROW LEVEL SECURITY`; this was verified by grep but not by a live DB query.

---

## 4. Missing Evidence

- **Backend feature-flag enforcement for placement:** No active migration applies a `placements_enabled` check to the 10 placement RPCs listed above.
- **Direct RPC bypass test:** `feature-flag-backend-enforcement.spec.ts` is skipped because `MIGRATION_APPLIED = false`.
- **Pending/rejected lifecycle proof:** The canonical accounts are not created in the active DB, so the three skipped tests cannot run.
- **AI E2E/smoke proof:** No Playwright spec calls any AI edge function end-to-end or verifies the fallback chain.
- **Deployment evidence:** No version comments, git tags, or deployment runbook for AI edge functions.
- **Legal sign-off:** No approved privacy policy or GDPR/DPDP compliance documentation.
- **Real payment gateway:** No provider SDK, webhook, or transaction flow.
- **WhatsApp/SMS/push provider integration:** No real provider implementation or test evidence.

---

## 5. Risk Assessment

### 🔴 P0 — Blocks RC

| # | Risk | Evidence | Consequence if Not Fixed |
|---|---|---|---|
| 1 | **Placement RPC bypass** | `create_placement_offer` and 9 other placement RPCs lack `placements_enabled` check; proposed migration only covers one. | Admin can create placement offers/interviews/offers when the feature is disabled. Violates feature-flag contract and pilot boundary. |
| 2 | **Pending/rejected lifecycle untested** | `alumni-lifecycle.spec.ts` lines 37, 45, 56 skipped; seed script not in CI. | Critical approval-state paths may be broken; cannot demonstrate safe lifecycle gating to pilot users. |
| 3 | **Misleading customer-facing claims** | HomePage, LandingPage, PricingPage, PrivacyPolicy contain production-ready/compliance/payment/outcome claims. | Legal/commercial risk; pilot participants may be misled; founder liability. |

### 🟡 P1 — High, Must Fix for Pilot or Clearly Document

| # | Risk | Evidence | Consequence if Not Fixed |
|---|---|---|---|
| 4 | **AI edge functions not smoke-tested** | No E2E tests; 4 frontend helpers return hardcoded fallbacks. | Cannot claim AI is pilot-ready; users may see generic instead of AI-generated output. |
| 5 | **Unverified deployment of AI functions** | No deployment markers or runbook. | Cannot rollback or know which version is live. |
| 6 | **WhatsApp/SMS/push marked as live in marketing** | UI shows `coming_soon`, but landing/pricing may imply availability. | Feature mismatch for pilot. |

### 🟢 P2 — Medium, Pilot Can Proceed with Documented Limitations

| # | Risk | Evidence | Mitigation |
|---|---|---|---|
| 7 | **Rate-limit fail-open** | `rateLimit.ts` returns `allowed: true` if DB query fails. | Acceptable for pilot if monitored; fix for production. |
| 8 | **Conditional credential skips in E2E** | Many tests skip when env vars are missing. | Use strict mode in CI for pilot validation runs. |
| 9 | **Custom branding is CSS-only** | `useWhiteLabel.js` injects CSS; no custom domain. | Clarify "CSS branding only" in pilot materials. |

---

## 6. Recommended Minimal Fix (P0 First, Then P1)

### P0 — Must Complete Before RC

1. **Backend feature-flag enforcement for placement**
   - Expand `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` to add a `placements_enabled` check at the top of every placement RPC listed in section 2.2.
   - At minimum, the pilot-critical mutations must be protected: `create_placement_offer`, `schedule_interview`, `record_interview_feedback`, `withdraw_placement_offer`, `respond_to_placement_offer`, `update_application_pipeline_status`.
   - Add a reusable helper function `check_feature_flag(key)` if the same pattern is repeated.
   - Apply the migration to a confirmed staging/test DB and verify.

2. **Direct RPC bypass test**
   - Change `frontend/tests/e2e/feature-flag-backend-enforcement.spec.ts` `MIGRATION_APPLIED` from `false` to `true` only after staging verification.
   - Implement the `create_placement_offer` test so it calls `supabase.rpc('create_placement_offer', ...)` as an authenticated admin with `placements_enabled=false` and asserts an error.
   - Add tests for `schedule_interview`, `record_interview_feedback`, and `respond_to_placement_offer` with the flag disabled.

3. **Pending/rejected lifecycle seed**
   - Add a step to `.github/workflows/e2e-daily-tests.yml` (and any pilot validation runbook) to run `scripts/seed-canonical-approval-state-e2e.js --apply` with the same E2E guards and run ID used for the golden dataset.
   - Unskip the three tests in `frontend/tests/e2e/alumni-lifecycle.spec.ts` once the accounts are confirmed present.

4. **Soften/remove unsupported customer-facing claims**
   - HomePage / LandingPage: remove or qualify "40% increase in placements" and "67% improvement" (add "illustrative" or remove).
   - PrivacyPolicy: keep the draft disclaimer but do not claim GDPR/DPDP compliance on the landing page.
   - PlanUpgradePage: keep the "online payment not yet available" message; ensure no other page contradicts it.
   - PricingPage: label SSO/SAML as "requires Supabase Enterprise plan", SCIM/API access as "roadmap", WhatsApp/SMS/push as "coming soon".
   - Remove or qualify white-label/custom branding claims to "CSS branding" only.

### P1 — Complete for Pilot Readiness

5. **AI edge function deployment markers & smoke tests**
   - Add a version comment and README.md to each AI function folder with last deployed date and git ref.
   - Wire `generateProfileCompletionSuggestions` and `generateMentorMatchSuggestions` in `frontend/src/services/groqService.js` to call the `generate-profile` and `find-mentor-match` edge functions; remove hardcoded fallback text or clearly label it as examples.
   - Create a Playwright smoke test that calls `ai-job-post-assistant` with a valid job description and verifies a non-empty suggestion response.

6. **Outcome Report Generator MVP / Trust Center Lite**
   - Only if they reuse existing `activity_logs`, `export_requests`, or `privacy_incidents` tables without new modules.

7. **Manual billing/invoice copy**
   - Add clear UI copy and a fallback path for manual invoicing; do not implement a real gateway.

8. **WhatsApp/SMS/push status**
   - Ensure all customer-facing surfaces say "Disabled / coming soon" or "Configurable with external provider".

---

## 7. Blockers by Owner

| Owner | Blocker | Next Action |
|---|---|---|
| **Founder** | Legal review of privacy policy; whether to remove or substantiate outcome claims; whether to approve synthetic pilot under documented limitations. | Approve claim-softening language and pilot scope. |
| **Legal** | GDPR/DPDP compliance cannot be claimed. | Review and approve final privacy policy and landing-page disclaimers. |
| **DevOps** | Apply proposed migration `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` (expanded) to staging/test DB; verify AI edge functions are deployed with latest code. | Run migration on non-production DB; run `supabase functions deploy` if needed; provide deployment log. |
| **Engineering** | Expand P0F2 to cover all placement RPCs; wire seed script into CI; unskip lifecycle tests; wire AI frontend helpers; add smoke tests. | Implement minimal fixes; rerun targeted tests. |

---

## 8. Safe Claim for This Stage

**Allowed claim:**  
"The repository has a hardened React + Supabase alumni platform with implemented role/RLS gating, a frontend feature-flag system, and a complete Placement Lite UI. A controlled synthetic pilot/demo is feasible **provided** the P0 placement backend-enforcement, pending/rejected lifecycle seed, and unsupported-claim softening are completed first."

**Forbidden claims (without evidence):**  
- "Production-ready"  
- "Enterprise-ready"  
- "GDPR/DPDP compliant"  
- "AI production-ready"  
- "Placement production-ready"  
- "Real payments enabled"  
- "WhatsApp/SMS/push live"  
- "SSO/SAML/SCIM/API access implemented"  
- Any unsubstantiated outcome metric (40%, 67%, etc.)

---

## 9. Verdict

**Current discovery verdict:** `RC_HELD`

The four P0 gaps above must be closed before the RC can move to `RC_CONDITIONALLY_APPROVED`. No new modules or stack migrations are required; the fixes are minimal, targeted, and reversible.

---

## 10. Files to Review for Fix Mode

- `supabase/migrations/20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` — expand placement coverage.
- `supabase/migrations/20241207_000000_baseline_schema.sql` — reference for current placement RPC bodies (read-only).
- `frontend/src/api/placementApi.js` — verify no frontend bypass introduced.
- `frontend/tests/e2e/feature-flag-backend-enforcement.spec.ts` — unskip and implement bypass tests.
- `frontend/tests/e2e/alumni-lifecycle.spec.ts` — unskip pending/rejected tests.
- `scripts/seed-canonical-approval-state-e2e.js` — already correct; wire into CI.
- `.github/workflows/e2e-daily-tests.yml` — add seed step for approval-state accounts.
- `frontend/src/services/groqService.js` — wire real edge functions or label fallbacks.
- `frontend/src/components/Landing/HomePage.js`, `LandingPage.js`, `frontend/src/pages/PricingPage.js`, `PlanUpgradePage.jsx`, `PrivacyPolicy.js` — soften claims.

---

*Discovery report complete. No code changes were made.*
