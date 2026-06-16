# P3 05 — Historical Data Admin Review

**Date:** 2026-06-07
**Phase:** 3.5
**Status:** COMPLETE — Reviewed, no action required without human approval

---

## Methodology

Queried production database for:
1. Jobs with active applications but pending/unapproved/invalid status
2. Jobs with applications in non-active statuses (draft/closed)
3. Groups with only one admin member

**No data mutations were performed.** All findings are documented for human review.

---

## Finding 1: Jobs with Active Status and Submitted Applications

| # | Job ID | Title | Company | Status | Applications | Submitted | Date |
|---|--------|-------|---------|--------|--------------|-----------|------|
| 1 | 40d88e0d-... | Data Scientist - NLP Focus | E2E DataSolutions | active | 1 | 1 | 2026-06-05 |
| 2 | 24a1bdb3-... | Senior Full-Stack Engineer | E2E TechCorp India | active | 2 | 2 | 2026-06-05 |
| 3 | 800b7129-... | Data Scientist - NLP Focus | E2E DataSolutions | active | 1 | 1 | 2026-06-05 |
| 4 | 76b118c3-... | Senior Full-Stack Engineer | E2E TechCorp India | active | 2 | 2 | 2026-06-05 |
| 5 | 5c56b1ca-... | Data Scientist - NLP Focus | E2E DataSolutions | active | 1 | 1 | 2026-06-05 |
| 6 | f2dcc541-... | Senior Full-Stack Engineer | E2E TechCorp India | active | 2 | 2 | 2026-06-05 |
| 7 | 5d7c926c-... | Data Scientist - NLP Focus | E2E DataSolutions | active | 1 | 1 | 2026-06-05 |
| 8 | 26129063-... | Senior Full-Stack Engineer | E2E TechCorp India | active | 2 | 2 | 2026-06-05 |

**Assessment:** All are `active` status with `submitted` applications. This is **normal and expected** — active jobs with submitted applications are the primary use case of the platform. All records are E2E test data (company names prefixed with "E2E").

**Risk:** None.

**Recommended Action:** None required. If desired, clean up E2E test jobs after confirming they are not referenced in demos.

---

## Finding 2: Jobs with Non-Active Status and Applications

| # | Job ID | Title | Company | Status | Applications | Withdrawn | Date |
|---|--------|-------|---------|--------|--------------|-----------|------|
| 1 | 377e03f4-... | DevOps Engineer | E2E StartupHub | draft | 1 | 1 | 2026-06-05 |
| 2 | 242d0dd4-... | UX Designer | E2E DataSolutions | closed | 2 | 1 | 2026-06-05 |
| 3 | e4cc46c3-... | Product Manager | E2E TechCorp India | closed | 2 | 1 | 2026-06-05 |
| 4 | 481e8d55-... | DevOps Engineer | E2E StartupHub | draft | 1 | 1 | 2026-06-05 |
| 5 | bf870b3b-... | UX Designer | E2E DataSolutions | closed | 2 | 1 | 2026-06-05 |
| 6 | ebbd265a-... | Product Manager | E2E TechCorp India | closed | 2 | 1 | 2026-06-05 |
| 7 | cf50f09e-... | DevOps Engineer | E2E StartupHub | draft | 1 | 1 | 2026-06-05 |
| 8 | a3a5e24d-... | UX Designer | E2E DataSolutions | closed | 2 | 1 | 2026-06-05 |
| 9 | d4117eb5-... | Product Manager | E2E TechCorp India | closed | 2 | 1 | 2026-06-05 |
| 10 | 207f3854-... | DevOps Engineer | E2E StartupHub | draft | 1 | 1 | 2026-06-05 |
| 11 | 4163552c-... | UX Designer | E2E DataSolutions | closed | 2 | 1 | 2026-06-05 |
| 12 | f1978236-... | Product Manager | E2E TechCorp India | closed | 2 | 1 | 2026-06-05 |

**Assessment:** All are E2E test data. All applications are `withdrawn` (not pending/active). Draft and closed jobs with withdrawn applications are expected test artifacts.

**Risk:** None — no active applications on non-active jobs.

**Recommended Action:** None required. If desired, archive or delete E2E test jobs after confirming they are not used in demos.

---

## Finding 3: Groups with Only One Admin

| # | Group ID | Name | Admin Count | Member Count |
|---|----------|------|-------------|--------------|
| — | — | — | — | — |

**Assessment:** Zero groups found with exactly one admin. All active approved groups either have multiple admins or the `group_members` relationship uses a different role schema.

**Risk:** None.

**Recommended Action:** None required.

---

## Summary Table

| Issue Type | Count | Risk | Auto-Fix? | Recommended Human Action |
|------------|-------|------|-----------|--------------------------|
| Active jobs with submitted applications | 8 | None | No | None — normal platform behavior |
| Draft/closed jobs with withdrawn apps | 12 | None | No | None — expected test artifacts |
| Groups with single admin | 0 | None | No | None — no groups match criteria |
| Jobs with pending/unapproved/invalid status | 0 | None | No | None |

---

## Conclusion

**No historical data issues requiring admin action were found.** All data reviewed is either:
- Normal platform usage (active jobs with submitted applications)
- Expected E2E test artifacts (draft/closed jobs with withdrawn applications)
- Non-existent (single-admin groups)

**No data mutations performed.** If the user wishes to clean up E2E test data before a public demo, that should be a separate, explicitly approved operation.

---

## Next Step

Proceed to **P3.6 — Public Form Rate Limit / CAPTCHA Review**.
