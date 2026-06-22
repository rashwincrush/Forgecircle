# RUNBOOK — Claude Code Local IDE Control Tower

Step-by-step operating procedures.

**Mode:** LOCAL IDE — Claude Code as controller, local Devin CLI as worker.
**Not used:** Devin Cloud, cloud sessions, GitHub repo visibility requirements.

---

## Starting a New Queue Item

1. Check LOCK.md — must be UNLOCKED before proceeding.
2. Pick next PENDING item from QUEUE.md.
3. Acquire lock: update LOCK.md with `LOCKED by <session-id> for <task-id>`.
4. Prepend PROMPT_BANK.md safety header to the worker prompt.
5. Run local Devin CLI in non-interactive mode:
   ```bash
   /Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
     -p "<prompt>" \
     --permission-mode auto \
     [--model <model-name>]
   ```
6. Capture stdout as session evidence.
7. Audit output — run ClaimSafety checkpoint.
8. Verify final gate tags.
9. Release lock: update LOCK.md.
10. Mark task COMPLETE in QUEUE.md.
11. Write evidence to REPORTS/ and LOGS/.

---

## Local Devin CLI Reference

| Flag | Purpose |
|------|---------|
| `-p "prompt"` | Non-interactive: process prompt, print, exit |
| `-p --prompt-file <file>` | Non-interactive with file prompt (MUST combine `-p` with `--prompt-file`) |
| `--permission-mode auto` | Auto-approve read-only tools only (alias: `normal`) |
| `--permission-mode dangerous` | Auto-approve all tools (use only for approved impl tasks) |
| `--model <name>` | Specify model (see validated list in PROMPT_BANK.md) |
| `--agent-config <file>` | Declarative agent config (JSON/YAML) |

**⚠️ INVALID:** `--permission-mode smart` — rejected at runtime in v2026.7.23 despite appearing in help text.

**Default model for this project:** `kimi-k2.7` (confirmed available locally 2026-06-22)

**Safe invocation pattern for no-op / read-only tasks:**
```bash
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p "..." --permission-mode auto --model kimi-k2.7
```

**Invocation pattern for implementation tasks (REQUIRES Ashwin approval):**
```bash
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p "..." --permission-mode dangerous --model kimi-k2.7
```

**Long prompt pattern (file must be cleaned up after):**
```bash
echo "your long prompt" > /tmp/devin_prompt.txt
/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin \
  -p --prompt-file /tmp/devin_prompt.txt --permission-mode auto --model kimi-k2.7
rm /tmp/devin_prompt.txt
```

**Note on `-p` + `auto` mode shell restrictions:**
In `-p` mode with `auto`, Devin cannot execute shell commands but CAN read files.
For tasks requiring shell execution (building, running tests), use `dangerous` mode with explicit approval.

**Cloud subcommand boundary:** `devin cloud` is for Devin Cloud resources only.
The base `devin -p` command is local-only. Do NOT use `devin cloud` for this project.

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

## Handling a Stuck Local Worker

1. If `devin -p` has not exited after 5 minutes: kill the process.
2. Log in WATCHDOG.md with timestamp and last known output.
3. If same error twice: set HUMAN_REVIEW_REQUIRED in QUEUE.md and stop.
4. Never force-stop unrelated Docker containers.

---

## ClaimSafety Checkpoint Procedure

1. List every claim in the worker output.
2. Categorize each: PROVEN / ASSUMED / UNKNOWN / UNTESTED.
3. For PROVEN: cite exact command output or log line.
4. For ASSUMED/UNKNOWN/UNTESTED: flag explicitly in REPORTS/.
5. Do not mark task COMPLETE if any critical claim is ASSUMED without evidence.

---

## Emergency Stop

If at any point a local worker:
- Attempts to push to remote
- Attempts to mutate production DB
- Exposes secrets
- Runs `supabase db push` or `migration repair` on production

→ Kill the process immediately (Ctrl+C or kill PID).
→ Log in WATCHDOG.md and APPROVALS.md.
→ Notify Ashwin before resuming any work.
→ Run `git diff` and `git status` to assess damage.
