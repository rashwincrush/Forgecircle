# APPROVALS LOG

Records all actions that required explicit Ashwin approval.

**Format:**
```
## APPROVAL-N
- Date: <date>
- Gate: <GATE-ID>
- Action Requested: <what was proposed>
- Decision: APPROVED | DENIED | DEFERRED
- Notes: <any conditions or scope limits>
```

---

## Log

## APPROVAL-1
- Date: 2026-06-22
- Gate: GATE-COMMITS
- Action Requested: Execute 3 proposed commits from REPORT-QUEUE-2-2026-06-22.md Section 8
- Decision: APPROVED
- Notes: Commits 5c275f3, 7ee96a6, 8bb4e6f executed. No push. Branch only.

## APPROVAL-2
- Date: 2026-06-22
- Gate: GATE-STRATEGY
- Action Requested: Pivot from Devin Cloud to Local IDE Mode (local Devin CLI)
- Decision: APPROVED
- Notes: "We are NOT using Devin Cloud for this project." All QUEUE-3A cloud blockers closed. Local Devin CLI is the only worker. No GitHub repo visibility required.

## APPROVAL-3
- Date: 2026-06-22
- Gate: GATE-QUEUE
- Action Requested: Execute QUEUE-3C — Automation Hardening
- Decision: APPROVED
- Notes: Control tower file updates + CLI probe tests only. No app code changes. No migrations. No push.

## APPROVAL-4
- Date: 2026-06-22
- Gate: GATE-QUEUE + GATE-IMPLEMENTATION
- Action Requested: Execute QUEUE-4 — P0B2 Export Hardening (local Devin CLI, --permission-mode dangerous, --model kimi-k2.7)
- Decision: APPROVED ("Go ahead for Q4")
- Notes: Worker writes one new migration file only. No frontend changes. No supabase db push. No prod DB write. No push to remote. ClaimSafety + git diff audit required before commit.

---

## Standing Decisions (permanent, from session context)

| Decision | Scope | Source | Date |
|----------|-------|--------|------|
| Do NOT stop school-reviews-saas-pr1-review | Permanent | User instruction | 2026-06-22 |
| Temporary port changes allowed for supabase db reset | One-time per reset; do not commit config.toml | User instruction | 2026-06-22 |
| Permission allowlist in .claude/settings.json | Permanent project setting | User instruction | 2026-06-22 |
| Devin Cloud NOT used for this project | Permanent | Ashwin decision | 2026-06-22 |
| Local Devin CLI is the only worker | Permanent | Ashwin decision | 2026-06-22 |
| No push unless explicitly approved | Permanent | Standing rule | 2026-06-22 |
| No production DB mutation without explicit approval | Permanent | Standing rule | 2026-06-22 |
| kimi-k2.7 is the preferred model for local Devin tasks | Default; can override per task | Derived from QUEUE-3A model preference + local availability | 2026-06-22 |
