# Post P1 Batch 1 Next Gap Decision

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**PR:** #4  
**Council:** @HandoverOS + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ClaimSafety

---

## Options Considered

| Option | Focus | Pros | Cons |
|--------|-------|------|------|
| A. Full E2E health sweep | Run all existing E2E suites and triage failures | Gives a complete picture of what else is broken; prevents hidden regressions from being pushed to `main` | Time-consuming; may surface many non-P1 issues |
| B. Mentorship lifecycle stabilization | Fix the 5 known login-timeout failures in `mentorship-lifecycle.spec.ts` | Narrow, focused scope; may be a quick fix | Does not reveal other hidden failures |
| C. P2/P3 UX polish | Dashboard preferences 406, toast consistency, blocked-route copy | Improves UX quality | Not P1; may divert from establishing a stable baseline |
| D. Manual Ashwin acceptance | Founder manually validates the P1 fixes on the deployed branch | Captures real-world founder judgment | Should be done after automated suite is trustworthy; current non-P1 test failures reduce confidence |

---

## Recommended Next Phase

**A. Full E2E health sweep**

**Rationale:**
- P1 fixes are now in PR #4 and have passed the targeted 56 tests.
- Before manual acceptance or merging, we need to know whether the broader E2E suite is stable or if the 5 mentorship-lifecycle failures are part of a larger pattern.
- A full sweep creates the evidence packet needed for the next council decision (B, C, or D).
- It respects the P1 scope because the sweep is diagnostic; fixes are only made after triage and council approval.

**Plan:**
1. Run `npx playwright test` (or at least all `tests/e2e/` suites) with the current branch.
2. Categorize failures into:
   - Already-known issues (e.g., `mentorship-lifecycle` login timeouts)
   - New regressions caused by P1 changes
   - Pre-existing flaky or broken tests
3. Produce a triage report with P0/P1/P2/P3 classification.
4. Council decision: fix the highest-impact test blockers before manual acceptance.

---

## What This Recommendation Does NOT Mean

- It does not authorize fixing P2/P3 UX items.
- It does not authorize merging PR #4.
- It does not authorize deploying.
- It does not claim the product is ready for manual acceptance yet.

---

## ClaimSafety Verdict

- P1 Batch 1 fixes are proven by the targeted test suite.
- PR #4 is synced with the P1 commits.
- No new secrets were introduced.
- DB source-of-truth is captured in the repo.
- Broader product readiness is **unknown/unverified** until the full E2E health sweep is done.

---

## Exact Next Prompt

```text
@Council: HandoverOS + DatabaseRLS + SecurityAudit + QAEngineer + ClaimSafety
Mission: Run a full E2E health sweep on the local-source-of-truth-2026-06-25 branch.
- Run all existing Playwright E2E suites.
- Triage failures into known/P1 regression/pre-existing/flaky.
- Do not fix P2/P3 items without council approval.
- Produce a P0-P4 triage report in discovery/.
- Stop before manual acceptance or merge.
```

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
