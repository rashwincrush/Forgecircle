# SESSION REGISTRY

Tracks all Devin sessions created by this control tower.

**Format:**
```
## SESSION-<id>
- Task: QUEUE-N — <description>
- Created: <timestamp>
- Status: ACTIVE | COMPLETED | STUCK | REPLACED | FAILED
- Devin Session ID: <id>
- Final Gate Tag: <tag or MISSING>
- Outcome: <summary>
```

---

## History

## SESSION-QUEUE3A-001
- Task: QUEUE-3A — Devin MCP Dry Run (no-code connectivity test)
- Created: 2026-06-22
- Status: FAILED — 403 out_of_quota (session never started)
- Devin Session ID: N/A (creation rejected)
- Final Gate Tag: QUEUE_3A_DEVIN_MCP_DRY_RUN_BLOCKED
- Outcome: Devin API returned `403 Forbidden — out_of_quota`. Organization billing quota exceeded. No session was created. No code changed. No repo access attempted.

---

## Watchdog Counters

| Task | Sessions Used | Max Allowed | Status |
|------|--------------|-------------|--------|
| QUEUE-3A (dry run) | 0 | 1 | BLOCKED — quota exceeded |
