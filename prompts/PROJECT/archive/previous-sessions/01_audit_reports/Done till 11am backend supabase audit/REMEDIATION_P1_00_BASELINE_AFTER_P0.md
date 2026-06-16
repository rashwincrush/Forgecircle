# REMEDIATION_P1_00_BASELINE_AFTER_P0

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Commit Hash:** 1c577bd
**Baseline Date:** June 7, 2026
**Environment:** Production (sjksibkuxvduuuvakwqx.supabase.co)
**P0 Status:** P0_READY_FOR_P1_WITH_KNOWN_NON_BLOCKING_RISKS

---

## 1. GIT STATE

| Check | Result |
|-------|--------|
| Branch | `audit/existing-feature-db-gap-fixes-2025-06-07` |
| Commit | `1c577bd` |
| Uncommitted changes | Yes — frontend files, migration files, test files, docs |
| Untracked files | Yes — audit reports, migration files, test scripts, docs |

---

## 2. SUPABASE PROJECT

| Property | Value |
|----------|-------|
| Project ref | `sjksibkuxvduuuvakwqx` |
| URL | `https://sjksibkuxvduuuvakwqx.supabase.co` |

---

## 3. ANON-EXECUTABLE SECURITY DEFINER COUNT

```sql
SELECT count(*) as anon_executable_security_definer_functions
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = true
  AND has_function_privilege('anon', p.oid, 'EXECUTE');
```

**Result:** `21`

**Verification:** Count matches P0 closeout. No regression detected.

---

## 4. SECURITY ADVISOR OUTPUT

| Check | Level | Count | Detail |
|-------|-------|-------|--------|
| `rls_enabled_no_policy` | INFO | 1 | `public.registration_rate_limits` — internal rate-limit table, acceptable |
| `public_bucket_allows_listing` | WARN | 2 | `avatars` (`avatars_r_public_approved`), `logos` (`logos_r_public`) |
| `anon_security_definer_function_executable` | WARN | 21 | All 21 remaining functions are intentionally public |

---

## 5. PERFORMANCE ADVISOR OUTPUT

| Check | Level | Count | Detail |
|-------|-------|-------|--------|
| `unindexed_foreign_keys` | INFO | 5 | `group_document_pins_document_id_fkey`, `group_poll_votes_user_id_fkey`, `mentorship_goals_created_by_fkey`, `mentorship_progress_updated_by_fkey`, `mentorship_session_feedback_submitted_by_fkey` |
| `auth_rls_initplan` | WARN | Multiple | RLS policies re-evaluating `auth.<function>()` per row — performance issue at scale |

---

## 6. BUILD/TEST STATUS

| Command | Result |
|---------|--------|
| `npm run build` | ✅ PASS (exit code 0, pre-existing ESLint warnings) |
| `npm test` | ⚠️ 1 passed, 2 failed (`socialLinks.validation.test.js`), 2 skipped |
| `npm run lint` | ⚠️ Not configured |
| `npm run test:e2e` | ⚠️ Not configured |

---

## 7. P0 CLOSEOUT CONFIRMATION

| Check | Status |
|-------|--------|
| `REMEDIATION_P0_CLOSEOUT_DECISION.md` | ✅ Exists |
| `REMEDIATION_P0_CLOSEOUT_DECISION_UPDATED.md` | ✅ Exists |
| `REMEDIATION_PRODUCTION_P0_RESULTS.md` | ✅ Exists |
| All P0 rollback files | ✅ Confirmed — 27 rollback files |

---

## 8. PENDING P1/P2/P3 GAPS

| ID | Area | Severity | P Phase | Description |
|----|------|----------|---------|-------------|
| SEC-003 | Storage listing | LOW | P1 | `avatars` + `logos` broad SELECT policies |
| DB-001 | Jobs/applications | MEDIUM | P1 | Jobs with active applications cannot be deleted |
| DB-002 | Group admin | MEDIUM | P1 | Cannot remove last group owner/admin |
| DB-003 | Event RSVPs | MEDIUM | P1 | Cannot delete event with RSVPs |
| DB-004 | Event date | LOW | P1 | Event date rules |
| DB-005 | Mentorship self-request | LOW | P1 | Cannot request mentorship from self |
| DB-006 | Duplicate mentorship | LOW | P1 | Cannot duplicate active mentorship |
| DB-007 | Application withdrawal | LOW | P1 | Cannot withdraw after offer |
| DB-008–012 | FK indexes | LOW | P1 | 5 unindexed foreign keys |
| DB-013–014 | RLS/hardener | MEDIUM | P1 | `auth_rls_initplan` performance warnings |
| DB-015–016 | Storage/audit | MEDIUM | P1 | Storage policies + missing audit logs |
| FE-001 | Frontend tests | LOW | P1 | Fix `socialLinks.validation` test failures |

---

## BASELINE SUMMARY

| Area | Current State | Evidence | Risk | Next Action |
|------|--------------|----------|------|-------------|
| Anon-executable functions | 21 | SQL count verified | None — matches P0 | Start Phase 1 |
| Storage listing | 2 WARN | Advisor output | LOW | Phase 1: SEC-003 |
| FK indexes | 5 INFO | Advisor output | LOW | Phase 4: DB-008–012 |
| RLS performance | Multiple WARN | Advisor output | MEDIUM | Phase 5: DB-013–014 |
| Build | ✅ Pass | npm run build | None | Phase 7: FE fixes |
| Tests | ⚠️ Partial | 2 pre-existing failures | LOW | Phase 7: FE fixes |

---

**Status:** P1 BASELINE CAPTURED — Ready to proceed to Phase 1
