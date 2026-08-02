---
id: "6062082"
title: "2. Platform Roles (5)"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6062082
---

# 2. Platform Roles (5)

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**Platform roles scale with tenant count.** The first 3 roles are needed from day one. The next 2 are added as the platform grows. This prevents over-hiring early and under-staffing later.

## The 5 Platform Roles

| # | Role | Who | Purpose | When Needed |
| --- | --- | --- | --- | --- |
| 1 | `platform_owner` | ForgeCircle founders | Strategy, fundraising, top accounts, product roadmap | Day 1 |
| 2 | `platform_admin` | ForgeCircle ops team | Operations, support, monitoring, tenant management, bulk operations | Day 1 |
| 3 | `implementation_officer` | ForgeCircle onboarding team | New tenant onboarding, data import, initial training, go-live | Day 1 |
| 4 | `customer_success_manager` | ForgeCircle CS team | Proactive tenant health, renewal management, engagement analysis, at-risk intervention, QBRs | 50+ tenants |
| 5 | `account_manager` | ForgeCircle sales team | Commercial relationships — renewals, expansion, upsell, contracting, pricing negotiation | 200+ tenants |

## Role Progression by Scale

### Stage 1 (0-50 tenants): 3 platform roles

```
platform_owner         → does renewals and expansion personally
platform_admin          → ops + support
implementation_officer  → onboarding
```

At this stage, the platform_owner handles renewals and expansion personally. No customer success or account management role is needed yet — the founder can manage 50 tenant relationships directly.

### Stage 2 (50-200 tenants): 4 platform roles

```
+ customer_success_manager → absorbs renewals + proactive health from owner
```

The customer_success_manager absorbs renewal management and proactive tenant health from the platform_owner. The owner can now focus on strategy while CS handles the day-to-day tenant relationships.

### Stage 3 (200-1000 tenants): 5 platform roles

```
+ account_manager → splits commercial (renewals, expansion) from success (health, engagement)
```

The account_manager splits the commercial work (renewals, expansion, contracting) from the success work (health, engagement, training). At 200+ tenants, the volume of renewal negotiations and expansion deals justifies a dedicated sales role.

## Detailed Role Definitions

### platform_owner

| Field | Value |
| --- | --- |
| **Who** | ForgeCircle founders (Ashwin) |
| **Purpose** | Strategy, fundraising, top account relationships, product roadmap decisions |
| **Does** | Company strategy, investor relations, board communication, top 20 tenant relationships, product direction, key hiring decisions |
| **Does NOT do** | Support tickets, tenant configuration, data imports, password resets, billing operations, operational monitoring |
| **When needed** | Day 1 |

### platform_admin

| Field | Value |
| --- | --- |
| **Who** | ForgeCircle operations team |
| **Purpose** | Reactive operations, support, monitoring, tenant management |
| **Does** | Support ticket triage and response, tenant configuration, monitoring alerts, bulk tenant operations, tenant deprovisioning, broadcast communications, content creation (help docs) |
| **Does NOT do** | Strategy, fundraising, new tenant onboarding (that's implementation_officer), proactive tenant health (that's customer_success_manager), technical troubleshooting (that's engineering) |
| **When needed** | Day 1 |
| **Count at 500 tenants** | 3-5 |

### implementation_officer

| Field | Value |
| --- | --- |
| **Who** | ForgeCircle onboarding team |
| **Purpose** | One-time new tenant onboarding — from contract to go-live |
| **Does** | Data collection, CSV import, data cleaning, user creation, initial training, configuration, go-live support, platform migrations |
| **Does NOT do** | Post-onboarding support (that's platform_admin), proactive health monitoring (that's customer_success_manager), renewals (that's account_manager), ongoing training (self-service) |
| **When needed** | Day 1 |
| **Count at 500 tenants** | 2-3 (each handling 20 new tenants/month) |

### customer_success_manager

| Field | Value |
| --- | --- |
| **Who** | ForgeCircle customer success team |
| **Purpose** | Proactive tenant relationship management — keep tenants healthy, engaged, and renewing |
| **Does** | Tenant health monitoring, quarterly check-ins, renewal management (at Stage 2), expansion identification, QBR preparation, engagement analysis, at-risk tenant intervention |
| **Does NOT do** | Reactive support (that's platform_admin), new tenant onboarding (that's implementation_officer), technical troubleshooting (that's engineering), pricing negotiation (that's account_manager at Stage 3) |
| **When needed** | 50+ tenants |
| **Count at 500 tenants** | 2-3 (each managing 150-250 tenants) |

**Why this can't be absorbed by existing roles:** platform_admin is REACTIVE (tickets come in, they respond). Customer success is PROACTIVE (reach out before there's a problem). implementation_officer is ONE-TIME (onboard, then move on). Customer success is ONGOING (relationship for the tenant's lifetime). These are fundamentally different work modes.

### account_manager

| Field | Value |
| --- | --- |
| **Who** | ForgeCircle sales/account team |
| **Purpose** | Commercial relationship management — renewals, expansion, upsell, contracting |
| **Does** | Renewal negotiation, expansion scoping (add-ons, package upgrades), contract management, pricing negotiation, cross-sell identification |
| **Does NOT do** | Technical onboarding (that's implementation_officer), support (that's platform_admin), tenant health monitoring (that's customer_success_manager) |
| **When needed** | 200+ tenants |
| **Count at 500 tenants** | 1-2 (each managing 250-500 tenant accounts) |

**Alternative at smaller scale:** At < 200 tenants, customer_success_manager and account_manager can be ONE role — a "Customer Success & Account Manager" who handles both health monitoring and renewals. Split into two roles only when the workload exceeds one person's capacity.

## What is NOT a Platform Role

These pieces of work were identified as gaps during the complaint box analysis, but they do NOT need dedicated platform roles. They are handled by automation, tooling, engineering, or as functions within existing roles.

| Work | Solution | Why not a role |
| --- | --- | --- |
| Billing operations (dunning, invoicing, payment failures) | Automated billing engine (Stripe) | This is a system, not a person |
| Content creation (docs, videos, release notes) | Assigned to platform_admin or contractor | This is a function any team member can do, not a dedicated role |
| Technical troubleshooting (DB, API, infrastructure) | Engineering team | This is engineering work, not a platform operations role |
| Custom integrations (SSO, ERP sync) | Engineering team or billable professional service | This is technical delivery, not operations |
| Security incident response | Incident response playbook + engineering team | This is a process triggered when needed, not a standing role |
| Ongoing training (post-onboarding) | Self-service videos and help docs | This is content, not a person |
| Tenant approval (new tenant go-live sign-off) | Delegate to platform_admin | Simple permission delegation |
| Add-on activation for existing tenants | Self-service or platform-admin tool | Configuration task, not a role |
| Platform migration projects | implementation_officer with better tooling, or billable service | This is onboarding-adjacent work, not a new role |

## Platform-Level Infrastructure Needed (Not Roles)

The complaint box analysis at 500-tenant scale identified that the 3 original platform roles are structurally correct but operationally naked. These platform-level tools are needed regardless of role count:

| # | Tool | Priority | Phase |
| --- | --- | --- | --- |
| 1 | Cross-tenant dashboard (health, engagement, churn risk, revenue) | P0 | Platform Phase 1 |
| 2 | Tenant management console with bulk actions | P0 | Platform Phase 1 |
| 3 | Self-service onboarding wizard (CSV mapping, user creation, checklist) | P0 | Platform Phase 1 |
| 4 | Per-tenant rate limiting at API layer | P1 | Platform Phase 2 |
| 5 | Per-tenant feature flags via tenant_entitlements | P1 | Platform Phase 2 |
| 6 | Implementation-to-support handoff process | P1 | Platform Phase 2 |
| 7 | Onboarding playbook and documentation | P1 | Platform Phase 2 |
| 8 | Cross-tenant issue aggregation (ticket → bug linking) | P2 | Platform Phase 3 |
| 9 | Broadcast communication tool with segmentation | P2 | Platform Phase 3 |
| 10 | Role boundary definitions + escalation paths | P0 | Org Phase 1 |
