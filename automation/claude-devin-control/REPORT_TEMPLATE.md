# REPORT TEMPLATE

Use this template for all task completion reports. Save as REPORTS/REPORT-QUEUE-N-<date>.md

---

```markdown
# Report: QUEUE-N — <Task Name>

**Date:** <date>
**Branch:** <branch>
**Session:** <session-id>
**Devin Session:** <devin-id or NONE>

---

## 1. Summary
<1-2 sentences: what was done and what the result was>

## 2. Evidence

### DB Verification
| Check | Result | Evidence |
|-------|--------|----------|
| <check> | PASS/FAIL | <command output snippet> |

### Build/Lint
| Check | Result |
|-------|--------|
| npm run build | PASS/FAIL (errors: N, warnings: N) |
| ESLint | PASS/FAIL |

### Test Results
| Suite | Tests | Pass | Fail |
|-------|-------|------|------|
| <suite> | N | N | N |

## 3. Files Changed
| File | Change Type |
|------|-------------|
| <file> | added/modified/deleted |

## 4. ClaimSafety Checkpoint
| Claim | Status | Evidence |
|-------|--------|----------|
| <claim> | PROVEN/ASSUMED/UNKNOWN/UNTESTED | <evidence> |

## 5. Blockers
<None, or list>

## 6. Rollback Notes
<How to undo this task's changes if needed>

## 7. Next Queue Item
QUEUE-<N+1> — <description>

## 8. Final Gate Tags
- [ ] BUILD_PASS
- [ ] LINT_PASS
- [ ] DB_VERIFIED
- [ ] CLAIMSAFETY_PASS
- [ ] NO_SECRETS_EXPOSED
- [ ] NO_PROD_MUTATION
```
