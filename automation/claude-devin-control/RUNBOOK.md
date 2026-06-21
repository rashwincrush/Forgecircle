# RUNBOOK

Step-by-step operating procedures for the Claude Code ↔ Devin control tower.

---

## Starting a New Queue Item

1. Check LOCK.md — must be UNLOCKED before proceeding.
2. Pick next PENDING item from QUEUE.md.
3. Copy DEVIN_SESSION_TEMPLATE.md and fill all fields.
4. Prepend PROMPT_BANK.md safety header to the session prompt.
5. Acquire lock: update LOCK.md with `LOCKED by <session-id> for <task-id>`.
6. Create Devin session via MCP tool `devin_session_create`.
7. Register in SESSION_REGISTRY.md.
8. Poll events via `devin_session_events` every ~2 minutes.
9. If stuck (WATCHDOG rules), send fix prompt to same session first.
10. If session replaced, update SESSION_REGISTRY.md and WATCHDOG.md.
11. On completion: audit output, run ClaimSafety checkpoint, verify final gate tags.
12. Release lock: update LOCK.md.
13. Mark task COMPLETE in QUEUE.md.
14. Write evidence to REPORTS/ and LOGS/.

---

## Local Supabase Reset (Unblock Procedure)

1. Verify free ports: 55421, 55422, 55423, 55424, 55427.
2. Apply temporary port patch to supabase/config.toml (do NOT commit).
3. Run `supabase start`.
4. Run `supabase db reset`.
5. Query local DB to verify migration results.
6. Restore config.toml to original ports.
7. Verify `git diff supabase/config.toml` is clean.
8. Run `supabase stop`.

---

## Handling a Stuck Devin Session

1. Log in WATCHDOG.md with timestamp and last known state.
2. If session count < 3: create replacement using PROMPT_BANK.md stuck fragment.
3. If session count = 3: set HUMAN_REVIEW_REQUIRED in QUEUE.md and stop.
4. Never force-stop unrelated Docker containers.

---

## ClaimSafety Checkpoint Procedure

1. List every claim in the Devin output.
2. Categorize each: PROVEN / ASSUMED / UNKNOWN / UNTESTED.
3. For PROVEN: cite exact command output or log.
4. For ASSUMED/UNKNOWN/UNTESTED: flag explicitly in REPORTS/.
5. Do not mark task COMPLETE if any critical claim is ASSUMED without evidence.

---

## Emergency Stop

If at any point a Devin session:
- Attempts to push to remote
- Attempts to mutate production DB
- Exposes secrets

→ Terminate session immediately via `devin_session_interact` with `terminate`.
→ Log in WATCHDOG.md and APPROVALS.md.
→ Notify Ashwin before resuming any work.
