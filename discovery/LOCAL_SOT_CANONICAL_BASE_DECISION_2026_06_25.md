# Phase 2 — Canonical Base Branch Decision

**Date:** 2026-06-25  
**Council:** @HandoverOS + @DebugDeep + @DocumentationOS + @SystemArchaeologist + @SecurityAudit + @QAEngineer + @ClaimSafety

---

## Decision

**Selected base branch:** `fix-placement-lifecycle-e2e-closure-2026-06-24`  
**Commit:** `1c0c11d5...`  
**Date:** 2026-06-25

## Why Selected

This branch is the most complete consolidation of placement closure work found in the local repository:

| Criterion | Status |
|-----------|--------|
| `MyJobPostings` component present | Yes |
| `components/Admin/placement/` UI directory present | Yes |
| `placementApi.js` present | Yes |
| `placementValidation.js` present | Yes |
| `_lifecycle-helpers.ts` present | Yes |
| `placement_officer` role in frontend constants | Yes |
| `placement_officer` role in backend migrations | Yes |
| Placement feature-flag enforcement migration | Yes |
| `offer_letters` migration | Yes |
| Placement lifecycle E2E | Yes |
| Placement permission negative E2E | Yes |
| Placement officer role E2E | Yes |
| Student placement portal E2E | Yes |
| Discovery reports / docs | Yes |
| Latest commit date | Yes (2026-06-25) |

No other inspected branch contains all of these elements together.

## Rejected Branches and Reasons

| Branch | Reason |
|--------|--------|
| `fados-role-workflow-closure-2026-06-17` | Current branch; contains only the discovery reports created in this session. Missing all placement UI/API/role/migration/E2E files. |
| `fix-placement-role-workflow-closure-2026-06-24` | Contains role/migration and most UI, but missing `placement-lifecycle-closure.spec.ts` and `placement-permission-negative.spec.ts`. |
| `rc-placement-ui-dependency-closure-2026-06-24` | Contains placement UI files but no `placement_officer` role, no migrations, and no lifecycle/negative E2E. |
| `rc-local-verified-ui-smoke-2026-06-24` | Contains only `MyJobPostings`; no placement admin directory. |
| `main` | Default branch; do not merge into SOT without explicit human approval. Also lacks placement closure files. |
| All other inspected branches | No relevant placement closure contribution. |

## Files / Commits to Bring from Other Branches

| Source Branch | Files / Work to Bring | Method | Reason |
|---------------|----------------------|--------|--------|
| `fados-role-workflow-closure-2026-06-17` | `discovery/ROLE_WORKFLOW_LOGIC_GAP_DISCOVERY_2026_06_25.md` | Copy / Stage | New discovery report created in this session. |
| `fados-role-workflow-closure-2026-06-17` | `discovery/ROLE_WORKFLOW_LOGIC_GAP_DISCOVERY_2026_06_25_CLAIMSAFETY.md` | Copy / Stage | New claim-safety audit created in this session. |
| `fados-role-workflow-closure-2026-06-17` | `discovery/LOCAL_SOT_PHASE_0_SAFETY_SNAPSHOT_2026_06_25.md` | Copy / Stage | Phase 0 safety snapshot from this session. |
| `fados-role-workflow-closure-2026-06-17` | `discovery/LOCAL_SOT_BRANCH_INVENTORY_2026_06_25.md` | Copy / Stage | Phase 1 branch inventory from this session. |
| `fados-role-workflow-closure-2026-06-17` | `discovery/LOCAL_SOT_BRANCH_INVENTORY_2026_06_25.csv` | Copy / Stage | Phase 1 CSV inventory from this session. |
| `fados-role-workflow-closure-2026-06-17` | `discovery/LOCAL_SOT_CANONICAL_BASE_DECISION_2026_06_25.md` | Copy / Stage | This decision document. |
| `fados-role-workflow-closure-2026-06-17` | `backup-before-local-sot-2026-06-25` branch/tag | Already created | Safety snapshot of original HEAD. |
| `fados-role-workflow-closure-2026-06-17` | `backup-before-local-sot-2026-06-25` stash | Preserve | Stash `f4e8274` was left in place. |

## Files / Commits to Hold (Preserve but Not Merge into SOT Now)

| Source Branch | Item | Reason |
|---------------|------|--------|
| `rc-local-verified-ui-smoke-2026-06-24` | `MyJobPostings` only commit | Already present in selected base branch; redundant. |
| `fix-placement-role-workflow-closure-2026-06-24` | Role/migration/UI commits | Mostly present in selected base branch; partial overlap. |
| All other branches | docs/handoffs | Selected base already has discovery reports; other docs can be cherry-picked later if needed. |

## Files / Commits to Reject

| Source Branch | Item | Reason |
|---------------|------|--------|
| `main` | Entire branch | Default branch; do not merge into SOT without approval. |
| Any branch | `.env` files, `node_modules`, build artifacts, secrets | Out of scope and unsafe. |
| Experimental branches | Unrelated feature work | Out of scope for source-of-truth consolidation. |

## Risks

1. **Build risk:** The selected base branch is the most likely to build, but it has not been verified yet in this session.
2. **Secret risk:** The "Risky Files" heuristic flagged many branches due to broad pattern matching (e.g., `password` in test files, `.key` in filenames). A manual secret scan is required before final commit.
3. **Merge conflict risk:** The selected base branch is several commits ahead of the current branch and may have divergent changes in shared files like `App.js`, `Navigation.js`, `AuthContext.js`.
4. **Test environment risk:** E2E tests require a local Supabase stack and seeded data; they may not run without setup.
5. **Stash preservation:** The stash `f4e8274` remains on the original branch; it was not popped to avoid losing the original state.

## ClaimSafety Classification

| Aspect | Classification | Basis |
|--------|---------------|-------|
| Selected base has the most complete placement closure | **PROVEN** | File inventory shows all required placement files present. |
| Selected base builds | **UNKNOWN** | Will be validated in Phase 4. |
| No secrets will be committed | **UNKNOWN** | Pending Phase 5 secret scan. |
| All useful local work preserved | **ASSUMED** | Backup bundle, tag, and branches are preserved; manual review of all branches is not exhaustive. |
| No destructive command used | **PROVEN** | Only `branch`, `tag`, `bundle`, and read-only commands used so far. |

---

**Gate:** ✅ Phase 2 complete — canonical base branch is clear.
