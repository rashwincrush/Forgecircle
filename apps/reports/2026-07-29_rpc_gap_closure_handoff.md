# RPC Gap Closure & Migration Reset Handoff
**Date:** 2026-07-29  
**Scope:** Close missing RPC surface, make `supabase db reset` reproducible, restore db_health_check and E2E login smoke.

## What changed
- Consolidated canonical schema preamble, gap-closure functions, manual RPC fixes, and DB health lockdown into one active migration:
  - `supabase/migrations/20260729000000_rpc_gap_closure.sql` (14,364 lines)
- Added/updated helper artifacts in `apps/reports/`:
  - `gap_closure_preamble.sql` — views, types, helper functions (`can_view_profile_avatar`), missing columns/tables
  - `draft_gap_closure_v8.sql` — 255 `CREATE OR REPLACE` functions
  - `fix_remaining_v8.sql` — manual canonical versions of 5 v8 unresolved functions + 12 module RPCs extracted cleanly from `draft_module_rpcs_consolidation.sql`
  - `db_health_remediation_idempotent.sql` — primary keys, indexes, NOT NULL fixes
  - `db_health_lockdown.sql` — revoke/anon grants, safe `search_path`
- Fixed `apps/landing/src/app/layout.tsx` children type to `ReactNode | bigint` so lint and build both pass.

## Verification (all green)
| Check | Result |
|-------|--------|
| `supabase db reset` | passes |
| `node scripts/compute_rpc_coverage.js` | 355/355 RPCs (100%) |
| `supabase/scripts/db_health_check.sql` | 24/24 PASS |
| `pnpm build` | passes (web + landing) |
| `pnpm lint` | 0 errors (existing warnings only) |
| `pnpm test` | 11 suites / 480 tests PASS |
| `npx playwright test tests/e2e/check-login.spec.ts` | 5/5 PASS |

## Remaining limitations
- Full 233-spec Playwright suite still has failures in deeper module tests (e.g., `admin-csv-import`, `lifecycle/approval-flow`, `lifecycle/blocked-user-jobs`, mentorship deep seed) due to column/schema mismatches (`degree_programs.label`, `mentorship_requests.goals`, `profiles.alumni_verification_status`, `activity_log.tenant_id`, etc.). These are pre-existing schema drift issues outside the RPC gap-closure scope.
- A fresh reset still requires post-reset canonical account seed (`node scripts/seed-local-canonical-accounts.js --apply` with env) for E2E; seed data is not part of `supabase/seed.sql`.

## Rollback
- Delete the new migration `supabase/migrations/20260729000000_rpc_gap_closure.sql` and run `supabase db reset` to revert to the baseline active chain.
