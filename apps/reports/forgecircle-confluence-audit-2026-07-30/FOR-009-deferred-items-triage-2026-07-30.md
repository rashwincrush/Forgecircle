# FOR-009 — Deferred Operational Items: Triage & Schedule

**Date:** 2026-07-30
**Source:** Confluence page `6160477` — *9. Deferred Operational Items*
**Jira:** 18 tasks created under `EPIC-DEFERRED` (CIRCLE-965) and linked to `FOR-009` (CIRCLE-974)

## Summary

The 18 deferred operational items have been triaged into Jira tasks with the same P0–P3 + Separate-phase classification used in Confluence. Each item is now a trackable task under the **Deferred Operational Backlog** epic and related to the `FOR-009` triage story.

## Priority Map

| Priority | Items | Jira Range | When to Address |
| --- | --- | --- | --- |
| **P0 — Critical** | Platform-level dashboard, Bulk tenant operations, Self-service onboarding portal | CIRCLE-1047, CIRCLE-1048, CIRCLE-1050 | Before 50 tenants |
| **P1 — High** | Billing-for-ghosts fix, Per-tenant rate limiting, Per-tenant feature flags, Implementation-to-support handoff, Onboarding playbook | CIRCLE-1046, CIRCLE-1049, CIRCLE-1051, CIRCLE-1052, CIRCLE-1053 | Before 200 tenants |
| **P2 — Medium** | Cross-tenant issue aggregation, Tenant broadcast, Approval delegation, Mentorship matching UI | CIRCLE-1054, CIRCLE-1055, CIRCLE-1039, CIRCLE-1040 | After 200 tenants or when pain points emerge |
| **P3 — Low** | Cross-module read, Dual-identity UI, Viewer/auditor role, module_scope picker, "Who's my person" widget | CIRCLE-1041, CIRCLE-1042, CIRCLE-1043, CIRCLE-1044, CIRCLE-1045 | As feature requests arise |
| **Separate phase** | Pricing numbers | CIRCLE-1056 | Dedicated pricing workshop |

## Notes

- Billing-for-ghosts (DEF-008) has already been implemented in FOR-007 (`compute_tenant_billable_seats` counts only approved alumni/student). The Jira task is kept open for any remaining Stripe/billing integration work.
- `module_scope` JSONB and `assign_tenant_role` overload were implemented in FOR-008, but the scope-picker UI (DEF-006) remains a low-priority UX follow-up.
- All 18 tasks are linked as *relates to* `FOR-009` for traceability.
