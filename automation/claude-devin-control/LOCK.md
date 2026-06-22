# LOCK FILE

**Status:** UNLOCKED
**Last Holder:** CT-2026-06-22-007 (QUEUE-5 P0C Cookie Consent UI)
**Released:** 2026-06-22
**Next Acquirer:** TBD (QUEUE-6 — P0D Privacy Rights UI)

---

## Lock Rules
- Only one active Devin session per repo at a time.
- Claude Code must acquire this lock before creating any Devin session.
- Lock entry format: `LOCKED by <session-id> for <task-id> at <timestamp>`
- Lock release format: `UNLOCKED at <timestamp> — task <task-id> complete/failed`
- If lock holder is a dead session (>45 min old with no events), Claude Code may steal lock with a WATCHDOG_STEAL entry.

## Lock History
| Timestamp | Action | Session | Task |
|-----------|--------|---------|------|
| 2026-06-22 | UNLOCKED | CT-2026-06-22-001 | QUEUE-1-SUPABASE-RESET |
| 2026-06-22 | LOCKED | CT-2026-06-22-004 | QUEUE-3B-LOCAL-IDE-DRY-RUN |
| 2026-06-22 | UNLOCKED | CT-2026-06-22-004 | QUEUE-3B-LOCAL-IDE-DRY-RUN — PASSED |
| 2026-06-22 | LOCKED | CT-2026-06-22-005 | QUEUE-3C-AUTOMATION-HARDENING |
| 2026-06-22 | UNLOCKED | CT-2026-06-22-005 | QUEUE-3C-AUTOMATION-HARDENING — PASSED |
| 2026-06-22 | LOCKED | CT-2026-06-22-006 | QUEUE-4-P0B2-EXPORT-HARDENING |
| 2026-06-22 | UNLOCKED | CT-2026-06-22-006 | QUEUE-4-P0B2-EXPORT-HARDENING — PASSED |
| 2026-06-22 | LOCKED | CT-2026-06-22-007 | QUEUE-5-P0C-COOKIE-CONSENT-UI |
| 2026-06-22 | UNLOCKED | CT-2026-06-22-007 | QUEUE-5-P0C-COOKIE-CONSENT-UI — PASSED |
