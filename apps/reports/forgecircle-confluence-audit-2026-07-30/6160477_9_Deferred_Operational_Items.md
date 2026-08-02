---
id: "6160477"
title: "9. Deferred Operational Items"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6160477
---

# 9. Deferred Operational Items

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**18 items are explicitly deferred from this structure.** These are operational fixes, platform-level tools, and pricing decisions that were identified during the complaint box analysis but are NOT part of the confirmed structure. They will be addressed in separate phases.

## Deferred Items

| # | Item | Category | Why Deferred |
| --- | --- | --- | --- |
| 1 | Approval delegation (admin can approve within module scope) | Operational | Structure confirmed; delegation logic is an operational enhancement |
| 2 | Mentorship matching UI for admin | Operational | is_mentor/is_mentee flags are confirmed; matching UI is a feature, not structure |
| 3 | Cross-module read access for admin/placement_officer | Operational | module_scope is confirmed; cross-module read is a permission refinement |
| 4 | Dual-identity (alumni + employer on one profile) | Operational | Capabilities allow dual identities structurally; UI support is a feature |
| 5 | Viewer/auditor role for NAAC accreditation | Operational | Current structure uses scoped admin for read-only; dedicated viewer role may be added later if needed |
| 6 | module_scope picker UI (checkboxes/dropdowns) | Operational | module_scope field is confirmed; the UI component is part of Phase 3 implementation |
| 7 | "Who's my person" dashboard widget | Operational | Tenant dashboard enhancement, not a structural decision |
| 8 | Billing-for-ghosts fix (bill only approved) | Operational | Structure confirmed (only approved users are billable); implementation is Phase 5 |
| 9 | Platform-level dashboard (cross-tenant health) | Platform tooling | Identified in complaint box at 500-tenant scale; needed but not part of role structure |
| 10 | Bulk tenant operations console | Platform tooling | Needed for platform_admin at scale; not a role structure decision |
| 11 | Per-tenant rate limiting | Platform tooling | Infrastructure concern, not role structure |
| 12 | Self-service onboarding portal | Platform tooling | Needed for implementation_officer at scale; not a role structure decision |
| 13 | Per-tenant feature flags | Platform tooling | Uses existing tenant_entitlements table; implementation is a platform feature |
| 14 | Implementation-to-support handoff process | Process | Operational process definition, not role structure |
| 15 | Onboarding playbook and documentation | Content | Documentation deliverable, not role structure |
| 16 | Cross-tenant issue aggregation | Platform tooling | Support tooling for platform_admin; not a role structure decision |
| 17 | Tenant communication/broadcast system | Platform tooling | Communication tool for platform_admin; not a role structure decision |
| 18 | Pricing numbers | Pricing | Explicitly deferred to a separate pricing phase |

## Priority Classification

| Priority | Items | When to Address |
| --- | --- | --- |
| **P0 — Critical** | Platform dashboard (#9), Bulk operations (#10), Self-service onboarding (#12), Role boundary definitions | Before reaching 50 tenants |
| **P1 — High** | Per-tenant rate limiting (#11), Per-tenant feature flags (#13), Implementation-to-support handoff (#14), Onboarding playbook (#15), Billing-for-ghosts fix (#8) | Before reaching 200 tenants |
| **P2 — Medium** | Cross-tenant issue aggregation (#16), Broadcast communication (#17), Approval delegation (#1), Mentorship matching UI (#2) | After 200 tenants or when pain points emerge |
| **P3 — Low** | Cross-module read (#3), Dual-identity UI (#4), Viewer/auditor role (#5), module_scope picker UI (#6), "Who's my person" widget (#7) | As feature requests arise |
| **Separate phase** | Pricing numbers (#18) | Dedicated pricing workshop |

**These items are NOT forgotten.** They are explicitly tracked here so they can be addressed in the right phase. The structure document covers what IS confirmed. This page covers what is NOT yet confirmed but has been identified.
