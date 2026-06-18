# P1_LINT_THRESHOLD_RECONCILIATION.md

**Generated:** 2026-06-17
**Branch:** `fados-role-workflow-closure-2026-06-17`
**Scope:** P1-G — Lint Warning Threshold Verification

---

## 1. CI Lint Command

From `.github/workflows/ci.yml`:

```yaml
- name: Run ESLint
  run: npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60
  continue-on-error: true  # Don't fail on pre-existing warnings

- name: Check for critical security issues
  run: npx eslint src --ext .js,.jsx,.ts,.tsx --rule '{"no-eval": "error", "no-implied-eval": "error"}' --quiet
  continue-on-error: true
```

## 2. package.json Lint Command

No explicit `lint` script exists in `package.json`. The CI runs ESLint directly.

## 3. Local Lint Results

```bash
cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60
```

**Result:** 0 errors, 88 warnings (after this branch's fixes).

## 4. Threshold Analysis

| Metric | Value |
|--------|-------|
| CI threshold | 60 warnings |
| Local warnings | 88 warnings |
| CI `continue-on-error` | `true` (lint step does NOT fail CI) |
| Would CI fail? | NO — `continue-on-error: true` prevents failure |

## 5. Warning Breakdown (Pre-existing)

The 88 warnings are all pre-existing and fall into categories:

| Category | Count | Examples |
|----------|-------|----------|
| `react-hooks/exhaustive-deps` | ~25 | Missing dependencies in useEffect/useCallback |
| `no-unused-vars` | ~30 | Unused imports, variables, function parameters |
| `jsx-a11y/img-redundant-alt` | ~2 | Redundant alt text |
| `testing-library/no-node-access` | ~2 | Direct node access in tests |
| `import/no-anonymous-default-export` | ~1 | Anonymous default export |
| Other | ~28 | Various style warnings |

**None of these warnings are introduced by this branch.** All 18 files changed in this branch were verified to produce no new warnings.

## 6. Recommendation

1. **Keep CI `continue-on-error: true`** until warnings are reduced below 60
2. **Add `lint` script to package.json** for consistency:
   ```json
   "lint": "eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60"
   ```
3. **Gradually reduce warnings** in dedicated cleanup PRs:
   - Fix `react-hooks/exhaustive-deps` warnings (highest impact)
   - Remove unused imports/variables
4. **Do NOT block this PR on lint warnings** — they are pre-existing and CI is configured to not fail

## 7. ClaimSafety Verdict

| Claim | Status |
|-------|--------|
| "Lint errors exist" | FALSE — 0 errors |
| "Lint warnings exceed CI threshold" | TRUE — 88 > 60 |
| "CI fails on lint warnings" | FALSE — `continue-on-error: true` |
| "This branch introduces new warnings" | FALSE — all 88 are pre-existing |
