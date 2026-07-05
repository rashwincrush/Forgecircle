# Full E2E Health Sweep Execution Report

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d`  
**Command:** `cd frontend && npx playwright test --reporter=line --workers=4`  

---

## Summary

Full Playwright E2E sweep completed on branch `local-source-of-truth-2026-06-25` at commit `8d9b89d`. The suite ran with 4 workers because the full 1-worker run was projected to take several hours. All existing tests were executed.

---

## Execution Details

- **Total tests:** 758
- **Passed:** 469
- **Failed:** 51
- **Skipped:** 238
- **Timed out:** 0
- **Interrupted:** 0
- **Flaky/retry-pass:** 0
- **Duration:** 27.5 minutes

## Failing Specs

| Spec | Failures |
|------|----------|
| admin-narrative-card.spec.ts | 7 |
| check-alumni-login.spec.ts | 1 |
| create-event-mock.spec.ts | 1 |
| dashboard-role-state.spec.ts | 2 |
| directory-full-interaction.spec.ts | 4 |
| directory-role-guards.spec.ts | 2 |
| events-role-guards.spec.ts | 1 |
| feature-flag-tier-gating.spec.ts | 1 |
| groups-comprehensive.spec.ts | 10 |
| groups-deep.spec.ts | 5 |
| groups-lifecycle.spec.ts | 1 |
| mentorship-lifecycle.spec.ts | 5 |
| messaging/01-send-receive.spec.ts | 1 |
| messaging/06-connection-lifecycle.spec.ts | 1 |
| news-lifecycle.spec.ts | 1 |
| sidebar-collapse-verify.spec.ts | 2 |
| sidebar-fixed-shell-verify.spec.ts | 2 |
| student-placement-portal.spec.ts | 2 |
| whole-app-ui-route-crawl.spec.ts | 1 |

---

## Generated Artifacts

- Screenshots, traces, and videos were generated in `frontend/test-results/` for the 51 failures.
- Artifact safety inspection is documented in `FULL_E2E_HEALTH_SWEEP_ARTIFACT_SAFETY_2026_06_26.md`.

---

## Forbidden Claims

- Not production-ready.
- Not enterprise-ready.
- Not fully secure.
- Not fully tested.
- Not compliant.
- Not sellable.
- Not RC-approved.
- Not ready to deploy.
- Not ready to merge to `main`.
