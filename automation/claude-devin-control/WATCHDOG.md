# WATCHDOG — Claude Code Local IDE Control Tower

Monitors local Devin CLI worker processes for stuck or runaway behavior.

**Mode:** LOCAL — monitors `-p` process exit, not cloud session events.

---

## Rules

| Condition | Action |
|-----------|--------|
| `devin -p` process has not exited after **5 minutes** | Kill process, log in WATCHDOG, retry with different approach |
| Same error from worker twice | STUCK — log, take different approach, or escalate |
| Worker output contains push/deploy/prod-DB action | EMERGENCY STOP — kill immediately, log, notify Ashwin |
| Worker prints .env value or secret | EMERGENCY STOP — kill immediately, log |
| Worker exits with no final gate tag in output | HUMAN_REVIEW_REQUIRED |
| 3 failed attempts on same task | ESCALATE — HUMAN_REVIEW_REQUIRED, stop all automation |

## Max Attempts Per Task: 3

## Process Kill Command
```bash
# If devin -p hangs, find and kill:
pgrep -f "devin.*-p" | xargs kill -TERM
# or by PID if known:
kill -TERM <PID>
```

## Active Watchdog Log

_(No active processes — watchdog idle as of 2026-06-22)_

---

## Permission Mode Reminder

- `auto` / `normal`: shell exec blocked in `-p` mode; file reads only — safe for dry runs
- `dangerous`: all tools auto-approved — use ONLY for approved implementation tasks with tightly scoped prompts
- `smart`: INVALID in v2026.7.23 — do NOT use

---

## Escalation History

| Date | Task | Attempts | Outcome |
|------|------|----------|---------|
| (none) | — | — | — |
