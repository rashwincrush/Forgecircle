# WATCHDOG

Monitors Devin sessions for stuck or runaway behavior.

---

## Rules

| Condition | Action |
|-----------|--------|
| No event progress for 12 minutes | STUCK_WARNING — log and send nudge prompt |
| Same error appears twice | STUCK — stop session, summarize, open replacement |
| Session exceeds 45 minutes | SUMMARIZE_AND_REPLACE — record in SESSION_REGISTRY |
| Devin context/session limit reached | REPLACEMENT_SESSION — use PROMPT_BANK stuck fragment |
| No final gate tag in output | HUMAN_REVIEW_REQUIRED |
| 3 failed sessions on same task | ESCALATE — HUMAN_REVIEW_REQUIRED, stop all automation |

## Max Sessions Per Task: 3

## Active Watchdog Log

_(No active sessions — watchdog idle as of 2026-06-22)_

---

## Escalation History

| Date | Task | Sessions Used | Outcome |
|------|------|--------------|---------|
| (none) | — | — | — |
