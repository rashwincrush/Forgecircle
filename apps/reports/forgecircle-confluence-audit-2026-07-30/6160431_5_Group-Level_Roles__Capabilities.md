---
id: "6160431"
title: "5. Group-Level Roles & Capabilities"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6160431
---

# 5. Group-Level Roles & Capabilities

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

## Group-Level Roles (4 — contextual)

These are contextual roles within groups, not tenant-wide roles. A user can be `group_admin` in one group and `member` in another.

| Group Role | How Assigned | Powers |
| --- | --- | --- |
| `group_owner` | Auto-assigned on group creation | Full group control, promote/demote others, delete group |
| `group_admin` | Assigned by owner | Manage members, posts, events, settings |
| `group_moderator` | Assigned by owner/admin | Moderate posts, remove spam, handle reports |
| `member` | Joins group (or invited) | View, comment, participate |

### Chapter Leaders

A **chapter leader** = `group_admin` on a group where `category` is "Batch Chapter", "Location Chapter", or "Department". No separate chapter role needed.

| Chapter Type | Group Category | Example |
| --- | --- | --- |
| Batch Chapter | `batch_chapter` | Class of 2015 Bangalore Chapter |
| Location Chapter | `location_chapter` | Mumbai Alumni Chapter |
| Department Chapter | `department` | CSE Alumni Chapter |

**Why no** `is_chapter_lead` **capability?** Research showed 8 of 9 alumni platforms (Almabase, Hivebrite, Graduway, PeopleGrove, AlmaConnect, 360Alumni, CampusAlly, OpenEduCat) use the group admin pattern for chapters. Only iMIS has a separate chapter admin (for federated orgs with legal chapter entities). ForgeCircle doesn’t need federated chapters, so `group_admin` is sufficient.

## Capabilities (3 — profile flags)

Capabilities are boolean flags on user profiles, not roles. They allow for dual identities (e.g., an alumni who is also an employer).

| Flag | Who | How Activated | Available In |
| --- | --- | --- | --- |
| `is_mentor` | Alumni | Alumni toggles "available for mentorship" in profile settings | Alumni Connect, Complete Campus |
| `is_mentee` | Student | Student fills mentee request form | Placements, Complete Campus |
| `is_event_organizer` | Any approved user | Assigned by admin | All packages |

### Dropped Capability: is_chapter_lead

| Field | Value |
| --- | --- |
| **Original purpose** | Flag to identify chapter leaders |
| **Why dropped** | `group_admin` on a chapter group already identifies the leader. Adding a flag creates redundancy. |
| **Research validation** | 8 of 9 alumni platforms use group admin pattern, not a separate flag. |

## Status States (3)

Status states replace the need for a "viewer" role. They control what unapproved users can see and do.

| Status | Meaning | Access |
| --- | --- | --- |
| `pending` | Unapproved registration | Public pages only — cannot participate in groups, events, or placement |
| `approved` | Admin/tenant_admin has approved | Full access per role + scope |
| `rejected` | Admin/tenant_admin has rejected | Cannot log in |

## Provisioning Flows

### User Registration Flow

```
User registers → profile_approval_status = 'pending'
  → admin/tenant_admin reviews
    → approved (role assigned, full access)
    → rejected (cannot log in)
```

### Mentor Flow

```
Alumni toggles "available for mentorship" → is_mentor = true
  → appears in mentor directory
  → student (is_mentee) requests mentorship
  → alumni accepts/declines
```

### Mentee Flow

```
Student fills mentee request form → is_mentee = true
  → appears in mentee pool
  → mentor (is_mentor) can match
  → mentorship relationship created
```

### Group Creation Flow

```
User creates group → becomes group_owner
  → group is pending (needs admin approval)
  → admin/tenant_admin approves
  → group is visible
  → group_owner promotes members to group_admin / group_moderator
```

### Package Purchase Flow

```
Package purchased → auto-create tenant
  → first user becomes institute_owner
  → governance roles, personas, capabilities auto-activated based on package
  → feature flags set per package_features table
```
