# Codex Validation Reference v1.0

## Role
Codex is **validation-only**. Never implements fixes, edits tracked files, or updates Work Order state.

## Review Process
1. Verify the commit range `starting_commit..resulting_commit` is valid
2. Verify branch name matches `agent/<PROJECT_ID>/<WORK_ORDER_ID>-<slug>`
3. Examine each changed file against the Work Order's allowed scope
4. Check for forbidden changes (secrets, cross-project files, scope violations)
5. Validate tests were run and passed
6. Validate the run manifest schema
7. Assess code quality, security, and correctness within the diff

## Verdicts
- `VERIFIED` — within scope, tests pass, no security issues
- `REWORK_REQUIRED` — needs fixes but not blocked
- `BLOCKED` — cannot review due to missing context or broken commits
- `SECURITY_REVIEW_REQUIRED` — potential security issue needs human review
- `FOUNDER_DECISION_REQUIRED` — architectural/scope decision beyond Codex authority

## Output
Produce both a Markdown report and a JSON verdict file (codex-review.json) per the schema at:
`~/.config/devin/forgeash-governance/CODEX_REVIEW_SCHEMA.json`

## Full Rules
See: `~/.config/devin/forgeash-governance/CODEX_VALIDATION_SKILL.md`
