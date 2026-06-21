# Report: QUEUE-3A Hidden MCP Retry — Devin MCP Dry Run

**Date:** 2026-06-22
**Branch:** fados-role-workflow-closure-2026-06-17
**Session:** CT-2026-06-22-003
**Devin Session:** N/A — stopped at step 7 (repo not visible)

---

## 1. Executive Summary

The hidden credential setup (macOS Keychain + `~/.local/bin/devin-mcp-headers.sh`) is
confirmed working. Devin MCP is authenticated and responding correctly. The previous
`out_of_quota` error may have been resolved (session creation was not attempted this run,
so quota status is now unknown but MCP API calls are succeeding).

However, `forgeashtechnologies-wq/Alumni-Standalone` is still not in Devin's visible repo
list. Devin's GitHub App is installed but is authorized only for the `rashwincrush` personal
account — the `forgeashtechnologies-wq` org has not been granted. Per task step 7, execution
stopped here. No session was created.

**One remaining blocker: GitHub org grant (not auth, not quota, not code).**

---

## 2. Step-by-Step Results

| Step | Action | Result |
|------|--------|--------|
| 1 | Confirm repo path `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` | PASS ✓ |
| 2 | `git branch --show-current` | `fados-role-workflow-closure-2026-06-17` ✓ |
| 3 | `git status --short` | 599 deferred lines — no new local changes ✓ |
| 4 | Confirm Devin MCP connected via hidden headers | PASS — API responding, no auth error ✓ |
| 5 | `list_available_repos` | 4 repos returned (all `rashwincrush/*`) |
| 6 | Confirm `forgeashtechnologies-wq/Alumni-Standalone` visible | FAIL — NOT in list |
| 7 | Stop per task rule (repo not visible) | STOPPED ✓ |
| 8–11 | Session creation / polling / confirmation | SKIPPED — blocked at step 7 |
| 12 | Update control tower files + produce report | COMPLETE |

---

## 3. Auth Layer Status (New vs Prior)

| Check | QUEUE-3A Attempt 1 | QUEUE-3A Kimi Retry | This Run (Hidden MCP) |
|-------|--------------------|--------------------|-----------------------|
| MCP tools reachable | YES | YES | YES ✓ |
| `list_available_repos` succeeds | YES | YES | YES ✓ |
| `list_integrations` succeeds | YES | YES | YES ✓ |
| Session creation attempted | YES → 403 out_of_quota | NO (pre-flight stop) | NO (pre-flight stop) |
| Auth error (401) | NO | NO | NO ✓ |
| Quota error (403 out_of_quota) | YES | UNKNOWN | UNKNOWN — not tested |
| Hidden credential setup active | NO | NO | YES ✓ |

**Auth is no longer a concern.** The hidden credential setup is working correctly.
Quota status unknown — not retested because repo visibility stops execution first.

---

## 4. Repo Visibility — Root Cause

**Target repo:** `forgeashtechnologies-wq/Alumni-Standalone`
**Status:** NOT VISIBLE (third consecutive check — unchanged)

**Devin currently sees:**
```
rashwincrush/AMETNEW
rashwincrush/ForgeQA
rashwincrush/SchoolreviewSAAS
rashwincrush/SchoolSphere-Content-management
```

**Root cause:** Devin's GitHub App installation is scoped to the `rashwincrush` personal
account. The `forgeashtechnologies-wq` org is a separate GitHub identity. Devin has no
GitHub App grant for that org, so none of its repos appear in `list_available_repos`.

**This is a GitHub App authorization issue — not an API key issue, not a billing issue.**

---

## 5. Exact Fix Required (One Action)

Go to: **devin.ai → Settings → Integrations → GitHub → Configure**

In the GitHub App installation page, select:
- Organization: `forgeashtechnologies-wq`
- Repository access: `Alumni-Standalone` (or all repos in org)
- Click Save/Install

Then verify with `list_available_repos` — must return:
```
forgeashtechnologies-wq/Alumni-Standalone
```

Once visible, re-run QUEUE-3A. With auth working and quota likely resolved, session
creation should succeed.

---

## 6. Model Selection Note (Secondary — Not Primary Blocker)

The Devin MCP `devin_session_create` tool still exposes only `devin_mode`: `normal` / `fast`
/ `lite` / `ultra`. Kimi 2.7 is not in the schema. Per the updated model rule in this run
("record MODEL_SELECTION_BLOCKED but continue if no-op and safe"), this would not block
the dry run session if repo visibility were resolved. The dry run would proceed with
default model and MODEL_SELECTION_BLOCKED recorded as a note.

---

## 7. Safety Confirmation

| Hard Rule | Status |
|-----------|--------|
| No app code changes | CONFIRMED |
| No migration changes | CONFIRMED |
| No live DB writes | CONFIRMED |
| No Supabase MCP writes | CONFIRMED |
| No push | CONFIRMED |
| No deploy | CONFIRMED |
| No PR creation | CONFIRMED |
| No secrets exposed or printed | CONFIRMED |
| No .env files read or printed | CONFIRMED |
| P0B2 not started | CONFIRMED |

---

## 8. Gate Tags

- [x] DEVIN_MCP_AUTH_WORKING (hidden credential setup confirmed)
- [x] GITHUB_INTEGRATION_INSTALLED
- [x] COMMITS_EXECUTED (from QUEUE-2)
- [ ] REPO_VISIBLE_TO_DEVIN — BLOCKED (GitHub org grant needed)
- [ ] DEVIN_SESSION_CREATED — NOT ATTEMPTED
- [ ] QUEUE_3A_DEVIN_MCP_DRY_RUN_PASSED — NOT ACHIEVED

---

## 9. Verdict

**REPO_VISIBILITY_BLOCKED**

Single remaining action to unblock: grant Devin GitHub App access to
`forgeashtechnologies-wq` org at devin.ai → Settings → Integrations → GitHub.
