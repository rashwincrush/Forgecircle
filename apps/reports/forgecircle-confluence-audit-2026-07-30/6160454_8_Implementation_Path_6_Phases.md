---
id: "6160454"
title: "8. Implementation Path (6 Phases)"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6160454
---

# 8. Implementation Path (6 Phases)

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**6-phase rollout** — from hiding deprecated roles in the UI to full deprecation cleanup. Each phase is small, reversible, and independently deployable.

## Phase Overview

| Phase | What | Schema Change? | Risk |
| --- | --- | --- | --- |
| **Phase 1** | Hide 6 deprecated roles from UI | No | Low — UI only |
| **Phase 2** | Wire permissions for 7 active roles | No (data only) | Medium — permission logic |
| **Phase 3** | Enforce `module_scope` in RLS + build scope-picker UI | No (config + frontend) | Medium — RLS policies |
| **Phase 4** | Package activation logic in `package_features` | No (data only) | Low — data seeding |
| **Phase 5** | Billing integration (count approved only) | No (logic only) | Medium — billing logic |
| **Phase 6** | Deprecation cleanup — remove enum values after migration | **Yes** (later) | High — schema change |

## Detailed Phase Breakdown

### Phase 1: Hide Deprecated Roles from UI

| Item | Detail |
| --- | --- |
| **Goal** | Hide the 6 deprecated roles (moderator, staff, faculty, recruiter, mentor, viewer) from all user-facing UI — role pickers, invite flows, registration forms, admin panels |
| **Schema change** | None — UI only |
| **Backend** | Keep enum values in database for backward compatibility. Existing users with deprecated roles continue to work. |
| **Verification** | Deprecated roles do not appear in any UI dropdown, picker, or form |
| **Rollback** | Revert UI changes — no data impact |

### Phase 2: Wire Permissions for 7 Active Roles

| Item | Detail |
| --- | --- |
| **Goal** | Ensure all permission checks use the 7 active roles. Wire permissions for moderator/staff/faculty/recruiter into admin and placement_officer where needed. |
| **Schema change** | None — data only (update permission tables, RLS policy conditions) |
| **Key tasks** | Map moderator permissions to group_admin/group_moderator. Map staff permissions to admin + module_scope. Map faculty permissions to placement_officer + dept scope. Map recruiter permissions to employer persona. |
| **Verification** | All permission checks pass for the 7 active roles. No user loses access they should have. |
| **Rollback** | Revert permission data changes |

### Phase 3: Enforce module_scope in RLS + Build Scope Picker UI

| Item | Detail |
| --- | --- |
| **Goal** | Enforce `module_scope` in RLS policies so admin and placement_officer only see data within their scope. Build a scope-picker UI (checkboxes/dropdowns) for tenant_admin to assign scopes. |
| **Schema change** | No (config + frontend) — `module_scope` JSONB field already exists |
| **Key tasks** | Update RLS policies to check `module_scope`. Build scope-picker component. Test with all scope combinations. |
| **Verification** | admin with `["alumni"]` scope cannot see placement data. placement_officer with `["placements","dept:CSE"]` cannot see MECH data. |
| **Rollback** | Revert RLS policies and remove scope-picker UI |

### Phase 4: Package Activation Logic

| Item | Detail |
| --- | --- |
| **Goal** | Seed `package_features` table with the 16-feature matrix. Implement auto-activation of roles, capabilities, and feature flags when a package is purchased. |
| **Schema change** | No — data only (seed `package_features` and `feature_catalog`) |
| **Key tasks** | Seed feature_catalog with 16 features. Seed package_features with the feature matrix. Implement package purchase → auto-activation flow. |
| **Verification** | Alumni Connect tenant cannot access placement features. Placements tenant cannot access alumni directory. Complete Campus tenant can access everything. |
| **Rollback** | Revert seeded data |

### Phase 5: Billing Integration

| Item | Detail |
| --- | --- |
| **Goal** | Implement billing logic that counts only approved users as billable seats. Integrate with billing provider (Stripe). |
| **Schema change** | No — logic only |
| **Key tasks** | Implement seat count query (count where `profile_approval_status = 'approved'` AND role IN ('alumni','student')). Integrate with Stripe for per-seat billing. Handle seat add/remove on approval/rejection. |
| **Verification** | Pending users are not billed. Rejected users are not billed. Only approved alumni and students are billed. Governance roles and employers are free. |
| **Rollback** | Disable billing integration — revert to manual billing |

### Phase 6: Deprecation Cleanup

| Item | Detail |
| --- | --- |
| **Goal** | Remove deprecated enum values from `tenant_role_enum` after all users have been migrated to the 7 active roles. |
| **Schema change** | **Yes** — alter enum type |
| **Precondition** | All users with deprecated roles have been migrated. Zero users have moderator, staff, faculty, recruiter, mentor, or viewer as their tenant_role. |
| **Key tasks** | Migrate remaining users. Alter enum to remove deprecated values. Update code that references deprecated values. Run full test suite. |
| **Verification** | Enum contains only 7 tenant roles + 5 platform roles. All tests pass. No code references deprecated role names. |
| **Rollback** | Difficult — enum alteration is not easily reversible. Ensure all migrations are tested before applying. |

**Phase 6 is the only phase with a schema change.** It should be done last, only after all users are migrated, and with a full backup. The enum alteration is not easily reversible.
