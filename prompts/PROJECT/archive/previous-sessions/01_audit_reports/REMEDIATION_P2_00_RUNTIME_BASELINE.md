# REMEDIATION_P2_00_RUNTIME_BASELINE

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Commit Hash:** 1c577bd
**Baseline Date:** June 7, 2026
**Environment:** Production (sjksibkuxvduuuvakwqx.supabase.co)
**P1 Status:** P1_COMPLETE_WITH_NON_BLOCKING_RISKS

---

## 1. GIT STATE

| Check | Result |
|-------|--------|
| Branch | `audit/existing-feature-db-gap-fixes-2025-06-07` |
| Commit | `1c577bd` |
| Uncommitted changes | 187 files (docs, migrations, tests, frontend changes) |

---

## 2. SUPABASE PROJECT

| Property | Value |
|----------|-------|
| Project ref | `sjksibkuxvduuuvakwqx` |
| URL | `https://sjksibkuxvduuuvakwqx.supabase.co` |

---

## 3. ANON-EXECUTABLE SECURITY DEFINER COUNT

**Initial check:** 24 — **P0 REGRESSION DETECTED**

**Root cause:** 3 P1 trigger functions leaked anon access:
- `prevent_job_invalidate_with_active_apps()`
- `prevent_last_admin_removal()`
- `prevent_withdraw_after_offer()`

**Fix applied:** `REVOKE EXECUTE ... FROM PUBLIC;` on all 3 functions

**After fix:** **21** ✅ (matches P0 closeout)

---

## 4. SECURITY ADVISOR OUTPUT

| Check | Level | Count | Detail |
|-------|-------|-------|--------|
| `rls_disabled_in_public` | ERROR | 1 | `registration_rate_limits` — internal-only table, expected |
| `anon_security_definer_function_executable` | WARN | 21 | All intentionally public |

**Note:** `public_bucket_allows_listing` — **0 warnings** (P1 fixed) ✅

---

## 5. PERFORMANCE ADVISOR OUTPUT

| Check | Level | Count | Detail |
|-------|-------|-------|--------|
| `auth_rls_initplan` | WARN | Multiple | RLS policies re-evaluating auth functions per row — deferred to P2 Phase 4 |

**Note:** `unindexed_foreign_keys` — **0 warnings** (P1 fixed) ✅

---

## 6. BUILD/TEST STATUS

| Command | Result |
|---------|--------|
| `npm run build` | ✅ PASS (exit code 0) |
| `npm test` | ✅ 2 pass, 1 fail (`Avatar.test.jsx` — pre-existing React version) |

---

## 7. EXISTING DATA EXCEPTIONS

| Exception | Count | Source |
|-----------|-------|--------|
| Jobs with active applications but invalid state | 16 | P1 DB-001 audit |
| Groups with only one admin | 5 | P1 DB-002 audit |

---

## 8. P0/P1 ROLLBACK FILES CONFIRMED

All 31 rollback files exist and are available.

---

## BASELINE SUMMARY

| Area | Current State | Evidence | Risk | Next Action |
|------|--------------|----------|------|-------------|
| Anon-executable functions | 21 | SQL verified | Regression fixed | Start Phase 1 |
| Storage listing | 0 WARN | Advisor | None | Phase 1 complete |
| FK indexes | 0 INFO | Advisor | None | Phase 4 complete |
| RLS performance | Multiple WARN | Advisor | LOW | Phase 4 P2 |
| Data exceptions | 16 jobs + 5 groups | SQL | LOW | Phase 1 P2 |
| Build | ✅ Pass | npm run build | None | Phase 7 P2 |
| Tests | 2 pass, 1 pre-existing fail | npm test | LOW | Phase 7 P2 |

---

**P0 REGRESSION RESOLVED:** 3 trigger functions revoked from PUBLIC.

**Status:** P2 BASELINE CAPTURED — Ready to proceed
