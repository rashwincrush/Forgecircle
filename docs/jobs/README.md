# Job Portal Documentation

**Current verdict:** `JOB_PORTAL_LOCAL_UAT_FAILED_NEEDS_FIX_MODE`

**Latest evidence:** [`evidence/20260613_051919/`](evidence/20260613_051919/INDEX.md)

**Canonical report:** [`JOB_PORTAL_PRODUCTION_READINESS_DISCOVERY_REPORT.md`](JOB_PORTAL_PRODUCTION_READINESS_DISCOVERY_REPORT.md)

---

## Next Required Action

Fix E2E login / test-account environment mismatch:
1. Ensure test accounts exist in the local Supabase database that `localhost:3001` connects to
2. Implement `/logout` route or update E2E `logout()` helper
3. Apply migration `20260613_add_missing_admin_job_rpc_functions.sql` to remote Supabase if not yet applied
4. Re-run `JOBS_E2E_STRICT=true npx playwright test tests/e2e/jobs-lifecycle.spec.ts`
5. Target: ~31 discovered, ~29 passed, ~2 documented skips, 0 failed

---

**No production-ready claim is made.**  
**No push or deploy.**
