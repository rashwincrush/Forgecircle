# LOCK FILE

**Status:** UNLOCKED
**Last Holder:** CT-2026-06-22-001 (Supabase Reset Unblock)
**Released:** 2026-06-22
**Next Acquirer:** TBD (Queue Item 6 — commit-safe review)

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
