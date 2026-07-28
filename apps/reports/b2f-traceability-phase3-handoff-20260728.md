# B2F Traceability Phase 3 Handoff Report
**Generated:** 2026-07-28T14:18:11.700039Z

## Executive Summary
- **route_count:** 204
- **component_count:** 124
- **helper_count:** 61
- **contract_count:** 221
- **dead_endpoints:** 0
- **orphaned_imports:** 0
- **boundary_violations:** 0
- **test_gaps:** 0
- **risk_counts:** {'P0': 0, 'P1': 0, 'P2': 0, 'P3': 0, 'P4': 0}

## Top Trace Paths
- **Route `/approval-pending`** in `apps/web/src/App.js`
  - Components: apps/web/src/components/Auth/ApprovalPendingScreen.jsx
    - RPC `are_users_connected` (b2f_id=B2F-043) via [apps/web/src/api/auth.js -> apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `assign_tenant_entitlement` (b2f_id=B2F-045) via [apps/web/src/api/auth.js -> apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `dm_get_or_create_thread` (b2f_id=B2F-079) via [apps/web/src/api/auth.js -> apps/web/src/utils/supabase.js] -> backend `supabase/applied_migrations_log.sql`
- **Route `/onboarding`** in `apps/web/src/App.js`
  - Components: apps/web/src/components/Onboarding/OnboardingWizard.jsx
    - EDGE `generate-profile` (b2f_id=n/a) via [(direct component)] -> backend `supabase/functions/generate-profile/index.ts`
    - RPC `admin_count_profiles_for_approval` (b2f_id=B2F-007) via [apps/web/src/api/admin.js] -> backend `supabase/main_schema.sql`
    - RPC `admin_create_invitation` (b2f_id=B2F-008) via [apps/web/src/api/admin.js] -> backend `supabase/main_schema.sql`
- **Route `/help`** in `apps/web/src/App.js`
  - Components: apps/web/src/pages/HelpCenter.js
    - RPC `are_users_connected` (b2f_id=B2F-043) via [apps/web/src/contexts/AuthContext.js -> apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `assign_tenant_entitlement` (b2f_id=B2F-045) via [apps/web/src/contexts/AuthContext.js -> apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `dm_get_or_create_thread` (b2f_id=B2F-079) via [apps/web/src/contexts/AuthContext.js -> apps/web/src/utils/supabase.js] -> backend `supabase/applied_migrations_log.sql`
- **Route `/contact`** in `apps/web/src/App.js`
  - Components: apps/web/src/pages/ContactUs.js
    - RPC `are_users_connected` (b2f_id=B2F-043) via [apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `assign_tenant_entitlement` (b2f_id=B2F-045) via [apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `dm_get_or_create_thread` (b2f_id=B2F-079) via [apps/web/src/utils/supabase.js] -> backend `supabase/applied_migrations_log.sql`
- **Route `/institution/signup`** in `apps/web/src/App.js`
  - Components: apps/web/src/pages/InstitutionSignupPage.jsx
    - RPC `are_users_connected` (b2f_id=B2F-043) via [apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `assign_tenant_entitlement` (b2f_id=B2F-045) via [apps/web/src/utils/supabase.js] -> backend `supabase/main_schema.sql`
    - RPC `create_institution` (b2f_id=B2F-062) via [(direct component)] -> backend `supabase/applied_migrations_log.sql`

## Dead Endpoints
| B2F ID | Type | Name | Callers | Status | Claim |
|--------|------|------|---------|--------|-------|

## Boundary Violations
| File | Kind | Call | Snippet |
|------|------|------|---------|

## Orphaned Imports (Top 20)
| File | Line | Name | Source |
|------|------|------|--------|

## Test Gaps
| Kind | Name |
|------|------|

## P0-P4 Risk Map
| Severity | Count |
|----------|-------|
| P0 | 0 |
| P1 | 0 |
| P2 | 0 |
| P3 | 0 |
| P4 | 0 |

## Claim-Safety Labels
| Label | Count |
|-------|-------|
| PROVEN | 16 |
| FALSE_POSITIVE | 10 |
| PROVEN_ABSENCE | 0 |
| ASSUMED | 0 |

## Handoff to Phase 4 / Fix Mode
- **Phase 4 (Dynamic Trace Instrumentation):** instrument the top untested RPC/edge/table contracts, validate dead-endpoint runtime failures, and add runtime assertions around boundary calls.
- **Fix Mode:** remove or implement dead RPCs/tables, route direct `supabase.*` calls in components through `api/services/hooks` helpers, replace non-relative `fetch` calls with helper wrappers, and clean orphaned imports.

## P2 Fixes Applied (2026-07-28)
- **AI output provenance:** All 5 AI Edge Functions (`admin-narrative`, `check-job-fit`, `find-mentor-match`, `generate-profile`, `tone-rewrite`) now log every output to `ai_usage_logs` via the centralized `_shared/llmProxy.ts` logger. Deterministic/fallback paths in `check-job-fit` and `find-mentor-match` are now covered. Each response includes `_meta` with `source`, `provider`, and `model`.
- **Contract versioning:** Added `apps/web/src/config/apiVersion.js` exporting `API_VERSION = '1.0'`. All Edge Function invocations from the frontend now send the `X-API-Version` header. New `_shared/apiVersion.ts` validates the header against the `api_versions` table on every AI Edge Function and rejects mismatches with HTTP 426.
- **Verification:** `deno check` passes for the 5 AI Edge Functions and shared modules; `pnpm lint` and `pnpm build` pass for `apps/web`.
- **Deployment:** All 26 locally checked Edge Functions were redeployed to the linked ForgeCircle Supabase project (`sjksibkuxvduuuvakwqx`) via `supabase functions deploy --use-api` and are reported ACTIVE with bumped versions. Five functions (`email-webhook`, `email-worker`, `import-processor`, `process-email-action`, `send-weekly-digest`) have pre-existing `deno check` type errors and were intentionally skipped.