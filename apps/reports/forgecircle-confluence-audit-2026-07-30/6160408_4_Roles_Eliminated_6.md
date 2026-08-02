---
id: "6160408"
title: "4. Roles Eliminated (6)"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6160408
---

# 4. Roles Eliminated (6)

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**6 roles were eliminated as tenant-level roles.** Each was replaced by a more appropriate mechanism — group-level roles, capabilities, profile flags, or scope within existing roles. This prevents role explosion.

## Summary Table

| Dropped Role | Why | Replaced By |
| --- | --- | --- |
| `moderator` | Group moderation is group-level, not tenant-level | `group_admin` / `group_moderator` within each group |
| `staff` | Staff work is done by scoped admin or placement_officer | `admin` or `placement_officer` + `module_scope` |
| `faculty` | Faculty coordinators are placement_officers with dept scope | `placement_officer` + `module_scope = ["placements","dept:CSE"]` |
| `recruiter` | Recruiter is a user within an employer company | `employer` persona + `employer_tenant_links` |
| `mentor` | Mentorship is a capability, not a role | `is_mentor` flag on alumni profile |
| `viewer` | Unapproved users are pending, not a role | `profile_approval_status = 'pending'` |

## Detailed Rationale

### moderator → group-level

| Field | Value |
| --- | --- |
| **Original purpose** | Moderate content across the tenant |
| **Why dropped** | Group moderation is contextual to each group, not a tenant-wide function. A moderator in one group may be a regular member in another. Slack has only 3 roles (Owner, Admin, Member) with no moderator — group-level permissions handle it. |
| **Replacement** | `group_admin` and `group_moderator` roles within each group. `tenant_admin` serves as escalation for cross-group issues. |
| **Research validation** | Slack, Discord, Facebook Groups, LinkedIn Groups all use group-level moderation, not tenant-level moderator roles. |

### staff → admin/placement_officer + scope

| Field | Value |
| --- | --- |
| **Original purpose** | General staff with limited permissions |
| **Why dropped** | "Staff" is too vague. The actual work is either alumni management or placement operations, both of which are covered by `admin` or `placement_officer` with appropriate `module_scope`. |
| **Replacement** | `admin` with `module_scope = ["alumni"]` or `placement_officer` with `module_scope = ["placements"]` |
| **Research validation** | Slack, GitHub, Notion don't have a generic "staff" role. Work is scoped by project/workspace permissions. |

### faculty → placement_officer + dept scope

| Field | Value |
| --- | --- |
| **Original purpose** | Faculty coordinators for department-specific placement |
| **Why dropped** | Faculty coordinators do placement work scoped to their department. This is exactly what `placement_officer` with `module_scope = ["placements","dept:CSE"]` does. |
| **Replacement** | `placement_officer` + `module_scope = ["placements","dept:DEPT"]` |
| **Research validation** | PlacementPilot, Hiree365, TPO Bridge don't have separate faculty roles. Faculty are placement officers with department scope. |

### recruiter → employer persona

| Field | Value |
| --- | --- |
| **Original purpose** | Recruiters from companies posting jobs |
| **Why dropped** | A recruiter is a user within an employer company, not a separate tenant-level role. The employer company is linked to the tenant via `employer_tenant_links`, and individual recruiters are users within that employer account. |
| **Replacement** | `employer` persona + `employer_tenant_links.company_id` |
| **Research validation** | Handshake, LinkedIn, Naukri Campus treat recruiter as a role within the employer account, not a tenant-level role. |

### mentor → is_mentor flag

| Field | Value |
| --- | --- |
| **Original purpose** | Alumni who mentor students or other alumni |
| **Why dropped** | Mentorship is temporary and episodic, not a permanent identity. An alumni may mentor in one semester and not the next. Making it a role requires role changes every semester. A capability flag (`is_mentor`) allows the alumni to toggle it themselves. |
| **Replacement** | `is_mentor` boolean flag on the alumni profile. Alumni toggles "available for mentorship" in their settings. |
| **Research validation** | PeopleGrove, Graduway, Moodle, Almabase all treat mentorship as a capability/flag, not a role. The codebase already has `_deprecated_mentor` indicating this was always the direction. |

### viewer → pending status

| Field | Value |
| --- | --- |
| **Original purpose** | Unapproved users who can view but not participate |
| **Why dropped** | Unapproved users are not a role — they are a state. The `profile_approval_status = 'pending'` field handles this. Pending users can view public pages but cannot participate until approved. |
| **Replacement** | `profile_approval_status = 'pending'` → `'approved'` or `'rejected'` |
| **Research validation** | Most platforms use approval status, not a viewer role, for unapproved users. |

**Note on viewer for auditors:** The complaint box analysis identified a potential need for a `viewer` role for NAAC/NBA accreditation committees and auditors who need read-only access. This is deferred as an operational item — if needed, it can be added as a scoped `admin` with read-only permissions or as a future role. The current structure does not include it.
