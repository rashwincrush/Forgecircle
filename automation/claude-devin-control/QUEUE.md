# TASK QUEUE

**Updated:** 2026-06-22
**Format:** `[STATUS] QUEUE-N — Description`
**Statuses:** PENDING | IN_PROGRESS | BLOCKED | COMPLETE | SKIPPED | HUMAN_REVIEW_REQUIRED

---

## Completed

- [COMPLETE] QUEUE-1 — Resolve local Supabase reset blocker using temporary port changes
  - Method: Temporary ports 55421-55424, 55427
  - Outcome: supabase db reset PASSED; config.toml restored
  - Evidence: DB verification matrix in STATE.md

---

## Queue

- [COMPLETE] QUEUE-2 — Commit-safe review of migration-chain changes
  - Result: ACCEPTED — 3-commit split plan produced
  - Gate: ClaimSafety PASS. Build PASS. Lint PASS.
  - BLOCKING: Ashwin must approve and execute 3 proposed commits before QUEUE-3 starts
  - Evidence: REPORTS/REPORT-QUEUE-2-2026-06-22.md

- [PENDING] QUEUE-3 — P0B2 export hardening
  - Scope: Backend hardening of export controls (audit trail, non-super-admin deny + log, rate limits)
  - Devin eligible: YES (after QUEUE-2 commit)
  - Gate: E2E proof required

- [PENDING] QUEUE-4 — P0C cookie consent UI
  - Scope: Frontend cookie consent banner wired to cookie_consent_enabled feature flag
  - Devin eligible: YES
  - Gate: feature flag defaults false; UI must not activate without flag

- [PENDING] QUEUE-5 — P0D privacy rights portal
  - Scope: User-facing data subject request UI (GDPR/DPDP rights flow)
  - Devin eligible: YES
  - Gate: Wired to gdpr_rights_enabled feature flag; not live by default

- [PENDING] QUEUE-6 — P0E legal/privacy pages
  - Scope: Privacy policy, cookie policy, data retention page stubs
  - Devin eligible: YES

- [PENDING] QUEUE-7 — Placement Officer role
  - Scope: Role definition, RLS policies, UI access gates
  - Devin eligible: YES

- [PENDING] QUEUE-8 — Sandbox demo mode
  - Scope: Demo-safe data fixture, demo flag, demo routing
  - Devin eligible: YES

- [PENDING] QUEUE-9 — Integration placeholders
  - Scope: WhatsApp, payment, SSO/SAML stubs behind feature flags (NOT live)
  - Gate: Human approval required before any live integration activation

- [PENDING] QUEUE-10 — Leadership dashboard
  - Scope: Analytics/summary dashboard for super_admin role
  - Devin eligible: YES

- [PENDING] QUEUE-11 — Security health report
  - Scope: Automated security scan, RLS audit, dependency audit report
  - Devin eligible: YES (read-only audit only)

- [PENDING] QUEUE-12 — Final demo readiness review
  - Gate: HUMAN_REVIEW_REQUIRED before marking complete

- [PENDING] QUEUE-13 — Final production readiness review
  - Gate: HUMAN_REVIEW_REQUIRED before any production action
