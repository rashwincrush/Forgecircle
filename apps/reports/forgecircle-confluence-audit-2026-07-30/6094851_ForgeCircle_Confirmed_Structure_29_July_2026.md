---
id: "6094851"
title: "ForgeCircle — Confirmed Structure (29 July 2026)"
parent_id: "426094"
space: "FO"
status: "current"
version: 3
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851
---

# ForgeCircle — Confirmed Structure

**Status:** APPROVED   **Date confirmed:** 7/29/2026   **Scope:** Package structure + role model (5 platform roles + 7 tenant roles). Pricing is separate.

 

**This is the single source of truth for the ForgeCircle packaging and role structure as of 29 July 2026.** All product, engineering, sales, and onboarding work must conform to this structure. Changes require explicit re-confirmation.

## Table of Contents

## Child Pages

This page is the parent for the following child pages, each covering one section in detail:

* **1. Packages & Add-ons** — 3 packages, 3 add-ons, upgrade paths, sales motion
* **2. Platform Roles (5)** — scale-based role progression, what is NOT a role
* **3. Tenant Roles (7)** — role definitions, scope, billability
* **4. Roles Eliminated (6)** — what was dropped and why, with replacements
* **5. Group-Level Roles & Capabilities** — contextual roles, profile flags, status states
* **6. Feature Matrix by Package** — 16 features mapped across 3 packages
* **7. Billing Rules & Staffing** — who is billable, staffing counts, scope-to-job-title mapping
* **8. Implementation Path (6 Phases)** — phased rollout from UI hide to deprecation cleanup
* **9. Deferred Operational Items** — 18 items explicitly deferred from this structure

## One-Number Summary

| Category | Count |
| --- | --- |
| Packages | 3 |
| Add-ons | 3 |
| Platform roles | 5 (scale-based: 3 at launch, 4 at 50+ tenants, 5 at 200+) |
| Tenant roles | 7 (down from 13) |
| Roles eliminated | 6 |
| Group-level roles | 4 (contextual) |
| Capabilities | 3 (profile flags) |
| Status states | 3 |
| Features mapped to packages | 16 |
| Implementation phases | 6 |
| Deferred operational items | 18 |

## Quick Reference — All Roles

### Platform Roles (5 — ForgeCircle staff)

| # | Role | Purpose | When Needed |
| --- | --- | --- | --- |
| 1 | `platform_owner` | Strategy, fundraising, top accounts, product roadmap | Day 1 |
| 2 | `platform_admin` | Operations, support, monitoring, tenant management | Day 1 |
| 3 | `implementation_officer` | New tenant onboarding, data import, initial training | Day 1 |
| 4 | `customer_success_manager` | Proactive tenant health, renewals, QBRs | 50+ tenants |
| 5 | `account_manager` | Expansion, contracting, pricing negotiation | 200+ tenants |

### Tenant Roles (7)

| # | Role | Who | Billable |
| --- | --- | --- | --- |
| 1 | `institute_owner` | Principal / Director | No |
| 2 | `tenant_admin` | Institute admin | No |
| 3 | `admin` | Module-scoped operators | No |
| 4 | `placement_officer` | TPO team | No |
| 5 | `alumni` | Former students | **Yes** |
| 6 | `student` | Current students | **Yes** |
| 7 | `employer` | Company representatives | No (unlimited) |

### Group-Level Roles (4 — contextual)

| Group Role | How Assigned |
| --- | --- |
| `group_owner` | Auto on group creation |
| `group_admin` | Assigned by owner |
| `group_moderator` | Assigned by owner/admin |
| `member` | Joins group |

### Capabilities (3 — profile flags)

| Flag | Who |
| --- | --- |
| `is_mentor` | Alumni who toggles "available for mentorship" |
| `is_mentee` | Student who fills mentee request form |
| `is_event_organizer` | Assigned by admin |

### Status States (3)

| Status | Meaning |
| --- | --- |
| `pending` | Unapproved — public pages only |
| `approved` | Full access per role + scope |
| `rejected` | Cannot log in |

## Decision History

| Date | Decision |
| --- | --- |
| 7/29/2026 | Final v4 structure approved — 3 packages, 5 platform roles, 7 tenant roles, 6 roles eliminated |
| 7/29/2026 | Platform roles expanded from 3 to 5 (added customer_success_manager at 50+ tenants, account_manager at 200+ tenants) |
| 7/29/2026 | Tenant roles simplified from 13 to 7 — moderator, staff, faculty, recruiter, mentor, viewer eliminated |
| 7/29/2026 | is_chapter_lead capability dropped — group_admin on chapter group handles it |
| 7/29/2026 | Career Services Suite package discarded — niche use case |
| 7/29/2026 | Pricing numbers deferred to separate phase |

**Source document:** `apps/reports/b2f-structure-final-v4-2026-07-29.md` in the ForgeCircle repository.

## 10. Industry Templates & Discipline Experience

**Approved:** 7/30/2026 — these child pages contain the approved deep discovery, proposal, and council verdict for the industry-template system.

* [**Industry Templates — Deep Discovery & Audit**](/spaces/FO/pages/6062170) — Role-by-role experience, P0–P4 risk register, and live DB evidence
* [**Industry Templates — Experience Proposal**](/spaces/FO/pages/6062193) — Approved 5-phase architecture, UX, and implementation plan
* [**Industry Templates — Council Verdict & Handoff**](/spaces/FO/pages/6062215) — Trust, claim-safety, and execution-sequence review with handoff packet
