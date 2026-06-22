# HISTORY

Chronological log of all significant control tower actions.

---

## 2026-06-22 — Control Tower Initialization

**Session:** CT-2026-06-22-001
**Operator:** Claude Code

### Actions Taken
1. Inspected repo state: branch `fados-role-workflow-closure-2026-06-17`, remote Alumni-Standalone.git
2. Read prior reset error: port 54322 allocated by school-reviews-saas-pr1-review
3. Confirmed suggested ports (55421-55424, 55427) are free
4. Applied temporary port patch to supabase/config.toml
5. Ran `supabase start` — PASSED on alternate ports
6. Ran `supabase db reset` — PASSED (storage bucket dir warning is non-fatal; migrations applied)
7. Verified 10 privacy tables, RLS, feature flags, trigger, RPC via psql queries
8. Restored config.toml to original ports — zero diff confirmed
9. Ran `supabase stop`
10. Created .claude/settings.json permission allowlist (22 allow, 17 deny rules)
11. Created automation/claude-devin-control/ control tower directory
12. Created all 13 required control tower files

### Findings
- Migration chain: 2 active migrations (baseline + privacy), 287 legacy archived
- DB reset: PASSED — 198 tables, 656 policies, 246 triggers
- Privacy P0B1 DB foundation: FULLY VERIFIED (10 tables, all 9 feature flags false, audit trigger present, DEFERRED RPC confirmed)
- fados-privacy-p0b1-db container (port 54340): independently validated with same results
- Frontend build: PASS (0 errors, 51 warnings per prior session)
- school-reviews-saas-pr1-review: NOT stopped (per standing decision)

### Blockers Resolved
- QUEUE-1 (Supabase reset blocker): RESOLVED

### Open Items
- QUEUE-3 through QUEUE-13 remain PENDING
- Devin MCP: not yet tested this session (no session needed for QUEUE-1 or QUEUE-2)
- 3 proposed commits await Ashwin approval

---

## 2026-06-22 — QUEUE-2 Commit-Safe Review

**Session:** CT-2026-06-22-001

### Actions Taken
1. Captured full repo state: branch, status, diff stat, log
2. Classified all changed files into categories A-E
3. Scanned migration files for hardcoded secrets → NONE found
4. Audited .claude/settings.json for secrets/paths → CLEAN
5. Confirmed active migrations: exactly 2 files + 1 gitignored .bak
6. Confirmed legacy archive: 287 files
7. Ran `npm run build` → PASS (0 errors)
8. Ran `npx eslint src --max-warnings 60` → PASS (51 warnings, 0 errors)
9. Produced 3-commit split plan with exact git add commands
10. Produced rollback commands for all file groups
11. Updated REPORTS/README.md, STATE.md, HISTORY.md

### Verdict
**QUEUE_2_COMMIT_SAFE_REVIEW_ACCEPTED** — pending Ashwin approval to execute commits.

### Pre-existing Out-of-Scope Changes (NOT to commit in this queue)
- 31 modified tracked frontend/k6/functions/types files
- 474 tracked deletions outside supabase/migrations/
- 77 untracked new files (e2e tests, placement, presentations, k6/results)
These require a separate commit pass with their own gate review.

---

## 2026-06-22 — QUEUE-2 Commits Executed (Ashwin Approved)

**Session:** CT-2026-06-22-001
**Operator:** Claude Code
**Approved by:** Ashwin

### Commits Created

| # | SHA | Message |
|---|-----|---------|
| 1 | `5c275f3` | feat(migrations): baseline+privacy chain; archive 287 legacy migrations |
| 2 | `7ee96a6` | chore(automation): add Claude-Devin control tower and permission allowlist |
| 3 | `8bb4e6f` | docs(evidence): baseline schema recovery and privacy P0B1 validation reports |

### Post-Commit Verification

| Check | Result |
|-------|--------|
| No out-of-scope frontend/k6/e2e/generated files committed | PASS |
| Active migrations: exactly 2 .sql + 1 .bak (gitignored) | PASS |
| .bak still gitignored (not committed) | PASS |
| .claude/settings.json — only key: `permissions` (no secrets) | PASS |
| Legacy migrations: 287 files archived | PASS |
| Remaining uncommitted changes are all pre-existing deferred items | PASS |
| No push, no deploy, no live DB write | PASS |

### Status
**COMMITS_EXECUTED** — all 3 commits landed on `fados-role-workflow-closure-2026-06-17`.
Proceeding to QUEUE-3A (Devin MCP Dry Run).

---

## 2026-06-22 — QUEUE-3A Devin MCP Dry Run

**Session:** CT-2026-06-22-001
**Operator:** Claude Code

### Steps Executed
1. Loaded Devin MCP tools via ToolSearch → SUCCESS (5 tools resolved)
2. Called `list_available_repos` → 4 repos visible (all under `rashwincrush`) → SUCCESS
3. Called `list_integrations(filter=installed)` → GitHub integration installed → SUCCESS
4. Checked actual git remote → `forgeashtechnologies-wq/Alumni-Standalone` → NOT in Devin-visible repos
5. Attempted `devin_session_create` with no-op prompt → **403 Forbidden — out_of_quota**

### Findings
| Item | Result |
|------|--------|
| Devin MCP tools reachable | YES — 5 tools loaded |
| GitHub integration installed | YES |
| Devin API authenticated | YES (403 is quota, not auth) |
| Devin session creation | BLOCKED — out_of_quota |
| Target repo visible to Devin | UNKNOWN — session never started |
| Code changed by Devin | NO |
| Files modified | NONE |
| Live DB touched | NO |

### Repo Visibility Note
Devin currently lists 4 repos under `rashwincrush`. The target repo `forgeashtechnologies-wq/Alumni-Standalone` is not in the list. This may require adding the repo via GitHub integration settings at devin.ai before P0B2 begins. Cannot confirm branch visibility until quota is resolved.

### Verdict
**QUEUE_3A_DEVIN_MCP_DRY_RUN_BLOCKED**
- Root cause: Devin org quota exceeded (`out_of_quota`)
- Required action: Ashwin must resolve Devin billing/quota at devin.ai before P0B2 export hardening can begin
- P0B2 is BLOCKED pending this resolution

---

## 2026-06-22 — QUEUE-3A Kimi 2.7 Retry

**Session:** CT-2026-06-22-002
**Operator:** Claude Code
**Requested:** Retry QUEUE-3A using Kimi 2.7 model only

### Steps Executed
1. `git branch --show-current` → `fados-role-workflow-closure-2026-06-17` ✓
2. `git status --short` → 599 deferred lines, no new local changes ✓
3. Devin MCP tools confirmed available (ToolSearch) ✓
4. `list_available_repos` → 4 repos (all `rashwincrush/*`) — SAME AS BEFORE
5. `forgeashtechnologies-wq/Alumni-Standalone` → STILL NOT VISIBLE
6. Per task step 6: STOPPED before session creation
7. Inspected `devin_session_create` schema for Kimi 2.7 support
8. `devin_mode` values: normal / fast / lite / ultra — NO Kimi option

### Findings
| Item | Result |
|------|--------|
| Repo `forgeashtechnologies-wq/Alumni-Standalone` visible to Devin | NO (unchanged) |
| Kimi 2.7 selectable via `devin_mode` | NO — not in MCP schema |
| Session created | NO — stopped at step 6 |
| Quota status | UNKNOWN — not retested (repo check stopped us first) |
| Code changed | NONE |
| DB touched | NONE |

### Two-Blocker Summary
1. **REPO_VISIBILITY_BLOCKED** — `forgeashtechnologies-wq/Alumni-Standalone` not in Devin's GitHub integration. Needs org auth grant at devin.ai → Integrations → GitHub.
2. **MODEL_SELECTION_BLOCKED** — Devin MCP `devin_session_create` exposes only agent-tier modes (normal/fast/lite/ultra). Kimi 2.7 cannot be explicitly requested or verified via the MCP interface.

### Required Actions Before Next Retry
1. Authorize `forgeashtechnologies-wq` in Devin GitHub integration
2. Confirm Kimi 2.7 availability — contact Devin support or check devin.ai Settings → Model for org-default model selection
3. Resolve billing quota if still active
4. Re-run QUEUE-3A dry run only after all three items above are resolved

### Verdict
**REPO_VISIBILITY_BLOCKED** (primary) + **MODEL_SELECTION_BLOCKED** (secondary)

---

## 2026-06-22 — QUEUE-3A Hidden MCP Retry

**Session:** CT-2026-06-22-003
**Operator:** Claude Code
**Setup:** Hidden credential (macOS Keychain + ~/.local/bin/devin-mcp-headers.sh)

### Steps Executed
1. Repo path confirmed: `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` ✓
2. Branch: `fados-role-workflow-closure-2026-06-17` ✓
3. Git status: 599 deferred lines, no new changes ✓
4. Devin MCP auth: CONFIRMED WORKING — API responding, no auth error ✓
5. `list_available_repos` → 4 repos (all `rashwincrush/*`) — STILL UNCHANGED
6. `forgeashtechnologies-wq/Alumni-Standalone` → STILL NOT VISIBLE
7. `list_integrations(installed)` → GitHub installed, no new orgs
8. Stopped per step 7 — no session created

### Key Progress vs Prior Runs
- **Auth layer: RESOLVED** — hidden credential setup is working
- **Quota: UNKNOWN** — MCP calls succeed, session creation not tested (blocked by repo check)
- **Repo visibility: STILL BLOCKED** — GitHub App not granted to `forgeashtechnologies-wq` org

### Remaining Single Action
Grant Devin GitHub App access to `forgeashtechnologies-wq` at:
devin.ai → Settings → Integrations → GitHub → Configure → add org

### Verdict
**REPO_VISIBILITY_BLOCKED** — auth resolved, quota likely resolved, one GitHub org grant remains

---

## 2026-06-22 — LOCAL IDE MODE PIVOT (Ashwin Decision)

**Session:** CT-2026-06-22-004
**Operator:** Claude Code

### Decision
Ashwin confirmed: NOT using Devin Cloud for this project. All three QUEUE-3A cloud
attempts (quota / repo visibility / auth) are closed by strategy decision. Pivot to
LOCAL IDE MODE using local Devin Desktop + Devin CLI.

### Actions Taken
1. Inspected local Devin availability:
   - Binary: `/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin`
   - Version: `2026.7.23 (3bd47f77)`
   - Status: RUNNING (`/Applications/Devin.app` active, `devin acp` processes live)
   - Workspace `Alumni-Standalone-CLEAN-RESCUE` already open in Devin Desktop
2. Confirmed CLI non-interactive mode: `devin -p "..."` (local, no cloud required)
3. Confirmed `devin cloud` is the cloud boundary — base `devin` command is local-only
4. Acquired LOCK.md
5. Ran QUEUE-3B no-op dry run: `devin -p "<read-only prompt>" --permission-mode auto`
6. Devin responded: cwd + branch confirmed; exited cleanly
7. Git status: +1 line (LOCK.md only, intentional); no app files changed
8. Released LOCK.md
9. Rewrote control tower files for LOCAL IDE MODE:
   - STATE.md, RUNBOOK.md, SAFETY_GATES.md, QUEUE.md
   - SESSION_REGISTRY.md, HISTORY.md, LOCK.md
   - REPORTS/REPORT-LOCAL-IDE-MODE-PIVOT-2026-06-22.md

### QUEUE-3B Result
**LOCAL_DEVIN_IDE_READY** — local Devin CLI validated, no-op dry run passed

### Updated Queue
QUEUE-3B: COMPLETE
QUEUE-4 (was QUEUE-3): P0B2 Export Hardening → PENDING (next)
QUEUE-5 through QUEUE-14: all rebased from prior QUEUE-4 through QUEUE-13

---

## 2026-06-22 — QUEUE-3C Automation Hardening

**Session:** CT-2026-06-22-005
**Operator:** Claude Code

### Probes Run
1. `--prompt-file` standalone → FAIL (scrollback TTY error)
2. `-p --prompt-file` combined → PASS (correct migration count returned)
3. `--permission-mode smart` → FAIL (invalid at runtime in v2026.7.23)
4. `--permission-mode normal` → PASS (shell exec correctly blocked)
5. `--model claude-sonnet-4` → FAIL (unknown model — exposed full model list)
6. `--model kimi-k2.7` → PASS (cwd + branch correct)

### Key Findings
1. `--permission-mode smart` INVALID — RUNBOOK was wrong; corrected to `dangerous`
2. `--prompt-file` requires `-p` flag for non-TTY use
3. `kimi-k2.7` IS available locally — cloud MODEL_SELECTION_BLOCKED is irrelevant
4. 24 models available locally including Claude, Kimi, GPT, Gemini, SWE variants

### Files Updated
PROMPT_BANK.md, DEVIN_SESSION_TEMPLATE.md, WATCHDOG.md, APPROVALS.md,
RUNBOOK.md, SAFETY_GATES.md, QUEUE.md, LOCK.md

### Verdict
**QUEUE-3C COMPLETE — AUTOMATION_HARDENING_COMPLETE**

---

## 2026-06-22 — QUEUE-4 P0B2 Export Hardening

**Session:** CT-2026-06-22-006
**Operator:** Claude Code (orchestrator) + Devin kimi-k2.7 (worker)
**Approval:** APPROVAL-4 (Ashwin: "Go ahead for Q4")

### Pre-flight
- Audited existing execute_approved_export: super_admin check present, success logs present, NO denial logging, NO rate limiting
- Verified export_audit_logs schema: action CHECK includes 'denied', export_scope NOT NULL, metadata JSONB available
- Confirmed no frontend references to export RPC
- Timestamp for migration: 20260622090026

### Devin Run
- Command: `devin -p --prompt-file /tmp/q4_p0b2_prompt.txt --permission-mode dangerous --model kimi-k2.7`
- Output: All 8 gate tags confirmed by Devin

### Post-run Audit (Claude Code)
- Migration file verified line by line: 133 lines, all required elements present
- git status: +1 file only (migration); all frontend M/? files are pre-existing deferred items
- No frontend files created or modified by Devin
- ClaimSafety: 10/10 claims PROVEN

### Migration Delivered
`supabase/migrations/20260622090026_p0b2_export_hardening.sql` (133 lines):
- Feature flags: export_rate_limit_enabled (false), export_daily_limit_super_admin (false)
- execute_approved_export: denial logging with EXCEPTION guard
- execute_approved_export: rate limit check (max 10/24h) behind feature flag
- execute_approved_export: rate limit denial also logged
- Original success path: unchanged
- GRANT EXECUTE + SECURITY DEFINER: preserved

### Verdict
**QUEUE-4 COMPLETE — MIGRATION_FILE_WRITTEN, CLAIMSAFETY_PASS**

---

## 2026-06-22 — QUEUE-5 P0C Cookie Consent UI

**Session:** CT-2026-06-22-007
**Operator:** Claude Code (direct — no Devin needed for pure JSX)
**Approval:** Ashwin: "go for Queue5"

### Pre-flight
- cookie_consent_enabled confirmed in TIER_GATES (line 91, value: [])
- cookie_consent_enabled = false in DB feature_flags — banner will be hidden by default
- useFeatureFlag hook confirmed at frontend/src/hooks/useFeatureFlag.js
- BlockedUserBanner pattern reviewed as mount reference
- App.js App() function reviewed — mount point identified (after SupportWidgetGate, inside NotificationProvider)

### Implementation
- Created: frontend/src/components/Privacy/CookieConsentBanner.jsx (60 lines)
- Modified: frontend/src/App.js (+1 import, +1 mount line)
- Behavior: fail-closed (returns null unless cookie_consent_enabled === true); localStorage persistence (key: alumni_cookie_consent); Accept/Decline paths; /privacy-policy link; a11y roles

### Verification
- npm run build → "Compiled with warnings" (0 errors, pre-existing warnings only)
- ClaimSafety: 10/10 claims PROVEN

### Verdict
**QUEUE-5 COMPLETE — COMPONENT_CREATED, BUILD_PASS_ZERO_ERRORS**
