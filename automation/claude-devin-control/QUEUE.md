# TASK QUEUE — Claude Code Local IDE Control Tower

**Updated:** 2026-06-22
**Mode:** LOCAL IDE — no Devin Cloud
**Format:** `[STATUS] QUEUE-N — Description`
**Statuses:** PENDING | IN_PROGRESS | BLOCKED | COMPLETE | SKIPPED | HUMAN_REVIEW_REQUIRED

---

## Completed

- [COMPLETE] QUEUE-1 — Resolve local Supabase reset blocker using temporary port changes
  - Method: Temporary ports 55421-55424, 55427
  - Outcome: supabase db reset PASSED; config.toml restored
  - Evidence: DB verification matrix in STATE.md

- [COMPLETE] QUEUE-2 — Commit-safe review of migration-chain + control tower changes
  - Result: 3 commits executed (5c275f3, 7ee96a6, 8bb4e6f)
  - Gate: ClaimSafety PASS. Build PASS. Lint PASS.
  - Evidence: REPORTS/REPORT-QUEUE-2-2026-06-22.md

- [SKIPPED] QUEUE-3A — Devin Cloud Dry Run (3 attempts)
  - Closed by strategy decision: Devin Cloud not used for this project.
  - Cloud blockers (quota, repo visibility, Kimi 2.7) are irrelevant in LOCAL IDE MODE.
  - Evidence: REPORTS/REPORT-QUEUE-3A-*.md (archived)

- [COMPLETE] QUEUE-3B — Local IDE / Local Devin CLI Dry Run
  - Result: PASSED ✓
  - Worker: `/Applications/Devin.app/Contents/Resources/app/extensions/windsurf/devin/bin/devin`
  - Version: 2026.7.23 (3bd47f77)
  - Mode: `-p` (non-interactive, local, no cloud)
  - Confirmed: cwd + branch visible, no files changed, no cloud session, no DB touch
  - Evidence: REPORTS/REPORT-LOCAL-IDE-MODE-PIVOT-2026-06-22.md

- [COMPLETE] QUEUE-3C — Automation Hardening
  - Result: PASSED ✓
  - Findings: 6 stale/incorrect control tower issues fixed; `kimi-k2.7` confirmed locally available; `--permission-mode smart` confirmed INVALID; `--prompt-file` confirmed requires `-p` flag; valid modes are `auto`/`normal` and `dangerous`
  - Files updated: PROMPT_BANK.md, DEVIN_SESSION_TEMPLATE.md, WATCHDOG.md, APPROVALS.md, RUNBOOK.md, SAFETY_GATES.md, QUEUE.md
  - Evidence: REPORTS/REPORT-QUEUE-3C-2026-06-22.md

---

## Queue

- [PENDING] QUEUE-4 — P0B2 Export Hardening
  - Scope: Backend hardening of export controls
    * Audit trail for all export requests (who, when, what)
    * Non-super-admin deny + structured log entry
    * Rate limiting (max N exports per user per day)
    * execute_approved_export RPC: ensure EXPORT_EXECUTION_DEFERRED for non-super-admin
    * export_audit_logs RLS: super_admin-only select confirmed
  - Worker: Local Devin CLI (`devin -p --permission-mode smart`)
  - Gate: Ashwin approval before worker start; E2E proof required; ClaimSafety checkpoint
  - Requires: LOCK acquired, no push, no prod DB write

- [PENDING] QUEUE-5 — P0C Cookie Consent UI
  - Scope: Frontend cookie consent banner wired to cookie_consent_enabled feature flag
  - Worker: Local Devin CLI
  - Gate: Feature flag must default false; UI must not activate without flag

- [PENDING] QUEUE-6 — P0D Privacy Rights UI
  - Scope: User-facing data subject request UI (GDPR/DPDP rights flow)
  - Worker: Local Devin CLI
  - Gate: Wired to gdpr_rights_enabled feature flag; not live by default

- [PENDING] QUEUE-7 — P0E Legal/Privacy Pages
  - Scope: Privacy policy, cookie policy, data retention page stubs
  - Worker: Local Devin CLI
  - Gate: Pages must be static stubs only (no live data processing)

- [PENDING] QUEUE-8 — Placement Officer Role
  - Scope: Role definition, RLS policies, UI access gates for placement officer
  - Worker: Local Devin CLI
  - Gate: DB migration required; Ashwin approval before migration run

- [PENDING] QUEUE-9 — Sandbox Demo Mode
  - Scope: Demo-safe data fixture, demo flag, demo routing
  - Worker: Local Devin CLI
  - Gate: Demo mode must not touch production data

- [PENDING] QUEUE-10 — Integration Placeholders
  - Scope: WhatsApp, payment, SSO/SAML stubs behind feature flags (NOT live)
  - Gate: HUMAN_REVIEW_REQUIRED before any live integration activation

- [PENDING] QUEUE-11 — Leadership Dashboard
  - Scope: Analytics/summary dashboard for super_admin role
  - Worker: Local Devin CLI

- [PENDING] QUEUE-12 — Security Health Report
  - Scope: Automated security scan, RLS audit, dependency audit report
  - Worker: Local Devin CLI (read-only audit only)

- [PENDING] QUEUE-13 — Final Demo Readiness Review
  - Gate: HUMAN_REVIEW_REQUIRED before marking complete

- [PENDING] QUEUE-14 — Final Production Readiness Review
  - Gate: HUMAN_REVIEW_REQUIRED before any production action
