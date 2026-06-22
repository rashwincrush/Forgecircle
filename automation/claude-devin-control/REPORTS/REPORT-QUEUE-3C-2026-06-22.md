# Report: QUEUE-3C — Automation Hardening

**Date:** 2026-06-22
**Branch:** fados-role-workflow-closure-2026-06-17
**Session:** CT-2026-06-22-005
**Lock:** Acquired and released cleanly

---

## 1. Executive Summary

QUEUE-3C Automation Hardening completed. Six stale or incorrect items in the control
tower were identified and fixed. The most critical finding: `kimi-k2.7` IS available
in local Devin CLI — the prior cloud-era model blocker is entirely resolved in local mode.
A secondary critical finding: `--permission-mode smart` is INVALID at runtime in v2026.7.23,
which would have silently broken QUEUE-4 if not caught now.

All fixes are documentation/template updates only. No app code changes. No migrations.
No DB writes. No push.

---

## 2. Hardening Probes Executed

| Probe | Command | Result |
|-------|---------|--------|
| Binary reachable (full path) | `devin --version` | PASS — v2026.7.23 ✓ |
| `-p` + inline prompt | `devin -p "..." --permission-mode auto` | PASS — QUEUE-3B confirmed |
| `--prompt-file` standalone | `devin --prompt-file /tmp/f.txt` | FAIL — scrollback/TTY error |
| `-p --prompt-file` combined | `devin -p --prompt-file /tmp/f.txt --permission-mode auto` | PASS ✓ |
| `--permission-mode smart` | `devin -p "..." --permission-mode smart` | FAIL — "Invalid permission mode" |
| `--permission-mode normal` | `devin -p "..." --permission-mode normal` | PASS — shell exec blocked (correct) |
| `--permission-mode dangerous` | (not run — not needed for dry run) | UNTESTED (safe assumption) |
| `--model claude-sonnet-4` | `devin -p "..." --model claude-sonnet-4` | FAIL — "Unknown model" |
| `--model kimi-k2.7` | `devin -p "..." --model kimi-k2.7` | **PASS ✓** — cwd + branch correct |

---

## 3. Hardening Findings

### FINDING-1 — `--permission-mode smart` is INVALID (CRITICAL)
**Status before:** RUNBOOK specified `smart` for implementation tasks.
**Finding:** `smart` is rejected at runtime: `Invalid permission mode: smart. Valid options: normal (auto), dangerous (yolo, bypass)`
**Impact:** QUEUE-4 would have failed immediately if we had used `smart`.
**Fix:** Updated RUNBOOK.md, SAFETY_GATES.md, DEVIN_SESSION_TEMPLATE.md.
**Correct modes:** `auto` (alias: `normal`) for read-only; `dangerous` for implementation.

### FINDING-2 — `--prompt-file` requires `-p` flag (IMPORTANT)
**Status before:** RUNBOOK documented `--prompt-file` as standalone for long prompts.
**Finding:** `devin --prompt-file <file>` alone fails with "Scrollback error: io error" in non-TTY.
**Fix:** Combined form `devin -p --prompt-file <file>` works correctly.
**Confirmed:** Returned correct migration count (2 files) from supabase/migrations/.
**Updated in:** RUNBOOK.md, PROMPT_BANK.md.

### FINDING-3 — `kimi-k2.7` IS available locally (MAJOR POSITIVE)
**Status before:** QUEUE-3A marked `MODEL_SELECTION_BLOCKED` because Devin Cloud MCP had no Kimi option.
**Finding:** `--model kimi-k2.7` is valid and working in local CLI v2026.7.23.
**Confirmed:** `devin -p "..." --model kimi-k2.7` returned correct cwd + branch.
**Impact:** Resolves the prior Kimi model concern entirely. Local mode supports Kimi.
**Updated in:** PROMPT_BANK.md (default model), DEVIN_SESSION_TEMPLATE.md, RUNBOOK.md.

### FINDING-4 — Full model list obtained (24 models)
Available models in v2026.7.23:
```
adaptive, claude-haiku-4.5, claude-opus-4.5, claude-opus-4.6, claude-opus-4.7,
claude-opus-4.8, claude-sonnet-4.5, claude-sonnet-4.6, deepseek-v4-pro,
gemini-3-flash, gemini-3.1-pro, gemini-3.5-flash, glm-5.1, glm-5.2,
gpt-5.2, gpt-5.3-codex, gpt-5.4, gpt-5.4-mini, gpt-5.5,
kimi-k2.6, kimi-k2.7, swe-1.5, swe-1.6, swe-1.6-fast
```
**Updated in:** PROMPT_BANK.md (validated models table).

### FINDING-5 — PROMPT_BANK.md safety header was cloud-era (STALE)
**Status before:** Said "Request model: Kimi 2.7 if available; otherwise report MODEL_SELECTION_BLOCKED" — wrong framing for local CLI.
**Fix:** Updated to `--model kimi-k2.7` CLI flag reference + removed cloud MCP phrasing.

### FINDING-6 — DEVIN_SESSION_TEMPLATE.md was cloud session format (STALE)
**Status before:** Template had "MODEL_PREFERENCE: Kimi 2.7 (if available in workspace)", cloud session structure.
**Fix:** Fully rewritten for local CLI invocation. Added correct permission mode table.

### FINDING-7 — WATCHDOG.md had cloud session timing rules (STALE)
**Status before:** "12 minutes no event progress" and "45 minutes session timeout" — cloud session concepts.
**Fix:** Updated to "5-minute process timeout" + process kill command for local mode.

### FINDING-8 — APPROVALS.md missing pivot and commit decisions
**Status before:** Only had 3 standing decisions (port changes, .claude/settings.json, stop-unrelated).
**Fix:** Added APPROVAL-1 (3 commits), APPROVAL-2 (local IDE pivot), APPROVAL-3 (QUEUE-3C). Added 5 standing decisions including Devin Cloud not used + kimi-k2.7 as default.

---

## 4. Files Updated

| File | Change |
|------|--------|
| `PROMPT_BANK.md` | Safety header + local CLI invocation patterns + model table |
| `DEVIN_SESSION_TEMPLATE.md` | Full rewrite — local CLI format, correct permission modes |
| `WATCHDOG.md` | 5-min timeout, process kill command, invalid mode warning |
| `APPROVALS.md` | 3 approvals logged, 5 new standing decisions |
| `RUNBOOK.md` | Permission mode table corrected, long-prompt pattern, `smart` invalid warning |
| `SAFETY_GATES.md` | Permission mode policy table corrected |
| `QUEUE.md` | QUEUE-3C added as COMPLETE |
| `LOCK.md` | Acquired + released |
| `HISTORY.md` | QUEUE-3C entry |
| `STATE.md` | Phase updated |
| `SESSION_REGISTRY.md` | SESSION-QUEUE3C-001 added |
| `REPORTS/REPORT-QUEUE-3C-2026-06-22.md` | This file |

---

## 5. Before/After Git Status

- **Before:** 599 uncommitted lines (all pre-existing deferred)
- **After:** 600 lines (+1 = LOCK.md, intentional)
- **App files changed by probes:** NONE
- **Migrations changed:** NONE
- **DB touched:** NONE
- **Cloud session created:** NONE
- **Push/deploy:** NONE

---

## 6. ClaimSafety Checkpoint

| Claim | Status | Evidence |
|-------|--------|----------|
| `--permission-mode smart` is invalid | PROVEN | Runtime error output: "Invalid permission mode: smart" |
| `--prompt-file` alone fails in non-TTY | PROVEN | Exit code 1, "Scrollback error: io error" |
| `-p --prompt-file` works | PROVEN | Returned "2 files: 20241207_... and 20260623_..." correctly |
| `kimi-k2.7` is available and works | PROVEN | `devin -p "..." --model kimi-k2.7` returned correct cwd + branch |
| Full 24-model list is accurate | PROVEN | Error output from invalid model listed all available models |
| No app files changed | PROVEN | git status +1 only (LOCK.md) |
| No cloud session created | PROVEN | No `devin_session_create` MCP call |

---

## 7. Gate Tags

- [x] AUTOMATION_HARDENING_COMPLETE
- [x] KIMI_K2_7_CONFIRMED_LOCAL
- [x] PERMISSION_MODE_SMART_INVALID_DOCUMENTED
- [x] PROMPT_FILE_PATTERN_CORRECTED
- [x] MODEL_LIST_DOCUMENTED
- [x] STALE_CLOUD_REFERENCES_REMOVED
- [x] APPROVALS_LOG_UPDATED
- [x] NO_APP_CODE_CHANGES
- [x] NO_MIGRATIONS
- [x] NO_DB_TOUCHED
- [x] NO_PUSH
- [x] LOCK_ACQUIRED_AND_RELEASED
- [x] CLAIMSAFETY_PASS

---

## 8. Next: QUEUE-4 — P0B2 Export Hardening

The control tower is now hardened and accurate. QUEUE-4 will use:
- Model: `kimi-k2.7`
- Permission mode: `dangerous` (implementation task — Ashwin approval required before execution)
- Prompt delivery: `-p` inline or `-p --prompt-file` for long prompts
- See PROMPT_BANK.md Section "Implementation tasks" for exact invocation

Awaiting Ashwin approval to begin QUEUE-4.
