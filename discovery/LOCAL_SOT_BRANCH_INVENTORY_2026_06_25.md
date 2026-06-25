# Phase 1 — Full Branch and File Inventory

**Date:** 2026-06-25  
**Method:** Read-only git metadata inspection (no branch checkouts).  

| Branch | Commit | Date | Likely Builds | Placement UI | MyJobPostings | Placement API | Placement Validation | Lifecycle Helpers | Placement Officer Role | Placement Officer E2E | Lifecycle E2E | Permission Negative E2E | Student Portal E2E | Placement Officer Migration | Placement Feature Flag Migration | Offer Letters Migration | Discovery Reports | Docs/Handoffs | Risky Files | Decision |
|--------|--------|------|---------------|--------------|---------------|-----------------|----------------------|-------------------|------------------------|------------------------|---------------|------------------------|--------------------|----------------------------|----------------------------------|-------------------------|-------------------|---------------|-------------|----------|
| fix-placement-lifecycle-e2e-closure-2026-06-24 | `1c0c11d5` | 2026-06-25 | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | MERGE/COPY (most complete placement closure) |
| origin/fix-placement-lifecycle-e2e-closure-2026-06-24 | `1c0c11d5` | 2026-06-25 | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | MERGE/COPY (most complete placement closure) |
| fix-placement-role-workflow-closure-2026-06-24 | `17b4861e` | 2026-06-24 | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes | No | No | Yes | Yes | Yes | No | Yes | Yes | Yes | COPY (useful UI files) |
| rc-placement-ui-dependency-closure-2026-06-24 | `b6c2812c` | 2026-06-24 | Yes | Yes | Yes | Yes | Yes | Yes | No | No | No | No | No | No | Yes | No | Yes | Yes | Yes | COPY (useful UI files) |
| rc-local-verified-ui-smoke-2026-06-24 | `6569d3da` | 2026-06-24 | No | No | Yes | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | Yes | COPY (useful UI files) |
| heads/backup-before-local-sot-2026-06-25 | `31ee9388` | 2026-06-24 | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | Yes | COPY (useful migration files) |
| fados-role-workflow-closure-2026-06-17 | `31ee9388` | 2026-06-24 | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | Yes | HOLD (current discovery branch, docs only, missing placement files) |
| main | `c6c57f71` | 2026-06-17 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (default branch, do not merge into SOT without explicit approval) |
| origin | `c6c57f71` | 2026-06-17 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/main | `c6c57f71` | 2026-06-17 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| 14th-June-9PM | `2cbc6931` | 2026-06-16 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/14th-June-9PM | `9a1e9c1f` | 2026-06-15 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| backup/15th-june-7pm | `259cc7d9` | 2026-06-15 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| june-14th-backup | `259cc7d9` | 2026-06-15 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/backup/15th-june-7pm | `259cc7d9` | 2026-06-15 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| 12th-june | `332da2e7` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| audit/auth-roles-enterprise-20260614 | `e09376e5` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| feature/ashwin-active-dev-20260614 | `42dcd944` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| audit/payments-enterprise-20260614 | `9274adec` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| directory-security-fix-20260614-053411 | `eb813dc6` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| heads/safety/pre-module-closure-20260614_050233 | `85c9d259` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| heads/safety/pre-module-closure-20260614_050238 | `85c9d259` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| integrate/jobs-green-only-20260614_044127 | `8476fbcd` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| fix/jobs-e2e-login-fix-20260613_150417 | `ba5e85b6` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| heads/safety/pre-jobs-green-transplant-20260614_044127 | `8ab7c590` | 2026-06-14 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| backup/2026-06-13-devin-crash-rescue-snapshot | `4b45870b` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/backup/2026-06-13-devin-crash-rescue-snapshot | `4b45870b` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| backup/2026-06-13-canonical-full-snapshot | `54f4213b` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/backup/2026-06-13-canonical-full-snapshot | `54f4213b` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| backup/12th-june-part2-local-snapshot-20260613 | `ef229509` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| backup/12th-june-before-help-feedback-restore-20260613-145112 | `d8df6a6e` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/12th-june | `d8df6a6e` | 2026-06-13 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| chore/local-founder-uat-clone-reset | `b0c0d414` | 2026-06-12 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| chore/local-production-clone-founder-uat | `9818d536` | 2026-06-10 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| feature/campaign-security-compliance-gate | `914ef8e8` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| feature/group-campaigns-ui-manual-mock | `87f09807` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| feature/payment-foundation-manual-mock | `3b65e2ac` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| test/aggressive-persona-page-audit-20260609 | `ca6d0a74` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| fix/github-actions-e2e-secrets-guard-20260609 | `029887e6` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/fix/github-actions-e2e-secrets-guard-20260609 | `029887e6` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| fix/landing-page-hero-build-20260609 | `8b11e61a` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/fix/landing-page-hero-build-20260609 | `8b11e61a` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| audit/remaining-harvest-candidates-reality-check-20260609 | `9e31a4a9` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/audit/remaining-harvest-candidates-reality-check-20260609 | `9e31a4a9` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| harvest/group-polls-resources-verification-20260609 | `c71d744a` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| harvest/job-offer-letter-flow-20260609 | `0f025971` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| rescue/clean-product-snapshot-20260609 | `9172ec8f` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| backup/pre-harvest-20260609 | `28a034fc` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/rescue/clean-product-snapshot-20260609 | `28a034fc` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| backup/local-main-before-reset-20260609 | `cb08376b` | 2026-06-09 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/test/aggressive-persona-page-audit-20260609 | `f27724b2` | 2026-06-08 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | No | Yes | HOLD (no relevant SOT contribution identified) |
| origin/audit/existing-feature-db-gap-fixes-2025-06-07 | `9b9f489e` | 2026-06-08 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/29-dec-2025 | `6ea5198a` | 2026-06-08 | No | No | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | Yes | COPY (preserve docs/handoffs) |
| origin/cascade/open-a-browser-preview-of-my-website-74727f | `a2bdbe9d` | 2026-06-05 | No | No | No | No | No | No | No | No | No | No | No | No | No | Yes | No | Yes | Yes | COPY (preserve docs/handoffs) |

## Notes

- 'Likely Builds' is a heuristic based on presence of `MyJobPostings` and `components/Admin/placement/`; it does not guarantee a clean build.
- 'Risky Files' is a lightweight scan for `.env`, `node_modules`, key-like filenames, and password-like strings; a manual review is still required.
- Branches marked HOLD are preserved and not deleted; they simply do not contribute files to the source-of-truth branch at this stage.
