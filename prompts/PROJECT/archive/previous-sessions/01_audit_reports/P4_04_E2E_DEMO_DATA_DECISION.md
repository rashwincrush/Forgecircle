# P4 04 — E2E / Demo Data Cleanup Decision

**Date:** 2026-06-07
**Phase:** 4
**Status:** DECISION DOCUMENT — No data mutations performed

---

## E2E Data Classification

| Table | E2E Records Count | E2E Prefix/Pattern | Used for Demo? | Safe to Keep? | Cleanup Recommended? |
|-------|------------------|-------------------|---------------|--------------|-------------------|
| **jobs** | ~20+ | Company names: `E2E TechCorp India`, `E2E DataSolutions`, `E2E StartupHub` | Yes — provides sample jobs for demo | Yes | No |
| **job_applications** | ~15+ | Associated with E2E jobs | Yes — shows application flow | Yes | No |
| **companies** | ~3 | `E2E TechCorp India`, `E2E DataSolutions`, `E2E StartupHub` | Yes — employer demo | Yes | No |
| **events** | Unknown | May include E2E test events | Maybe | Probably | Monitor |
| **groups** | Unknown | May include E2E test groups | Maybe | Probably | Monitor |
| **profiles** | 7 | `e2e.*@forgecircle.test` | Yes — all demo accounts | Yes — essential | No |
| **mentorship_requests** | Unknown | May include E2E test requests | Maybe | Probably | Monitor |
| **connections** | Unknown | May include E2E test connections | Maybe | Probably | Monitor |
| **messages** | Unknown | May include E2E test messages | Maybe | Probably | Monitor |

---

## Jobs Detail (from P3.5)

| Status | Count | Description | Demo Value |
|--------|-------|-------------|------------|
| Active with submitted applications | 8 | E2E test jobs with real application records | **High** — shows active platform |
| Draft with withdrawn applications | 4 | E2E test jobs in draft state | **Low** — clutter, not demo-worthy |
| Closed with withdrawn applications | 8 | E2E test jobs in closed state | **Low** — clutter, not demo-worthy |

---

## Recommendation

**`KEEP_E2E_DATA_FOR_DEMO`**

**Rationale:**
1. The active jobs with submitted applications are **valuable demo data** — they show a live, functioning platform
2. The 7 E2E accounts are **essential** for role-based demo flows
3. The draft/closed jobs are low-clutter and do not affect demo quality
4. Cleaning up E2E data risks breaking E2E tests and demo scripts
5. If the user wants a pristine dataset before public launch, that should be a separate, explicitly approved operation with a fresh data seed

**Caveats:**
- If a public sales demo requires a completely clean slate, create a **fresh demo dataset** instead of deleting existing data
- The `e2e.rejected@forgecircle.test` account has `approval_status = 'pending'` rather than `'rejected'` — this may need fixing if you want to demonstrate the rejection flow

---

## Future Options

| Option | Effort | Risk | When |
|--------|--------|------|------|
| **Keep as-is** | None | None | Now |
| **Archive draft/closed jobs** | Low | Low | Before public launch |
| **Create fresh demo dataset** | Medium | Medium | Before public sales demo |
| **Hard-delete all E2E data** | Medium | High (breaks tests) | Not recommended |

---

## No Mutations Performed

No data was deleted, archived, or modified in this phase. This is a decision document only.

---

## Next Step

Proceed to **Phase 5 — Emergency Rollback Runbook**.
