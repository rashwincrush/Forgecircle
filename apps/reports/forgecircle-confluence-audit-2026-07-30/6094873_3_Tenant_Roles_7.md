---
id: "6094873"
title: "3. Tenant Roles (7)"
parent_id: "6094851"
space: "FO"
status: "current"
version: 1
url: https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094873
---

# 3. Tenant Roles (7)

**Parent:** [ForgeCircle — Confirmed Structure (29 July 2026)](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/6094851)

## Table of Contents

**Tenant roles were simplified from 13 to 7.** This prevents role explosion — a common RBAC anti-pattern. Job-title variation is handled via `module_scope`, not new roles.

## The 7 Tenant Roles

| # | Role | Who | Purpose | Billable | Typical Count |
| --- | --- | --- | --- | --- | --- |
| 1 | `institute_owner` | Principal / Director | Owns the tenant, billing accountability, top-level settings | No | 1 per tenant |
| 2 | `tenant_admin` | Institute admin | Cross-module admin, member management, approvals, escalation point | No | 1-2 |
| 3 | `admin` | Module-scoped operators | Manage specific modules (alumni, placement, or both) via `module_scope` | No | 1-3 |
| 4 | `placement_officer` | TPO team | Placement operations, department/drive scoped via `module_scope` | No | 3-5 |
| 5 | `alumni` | Former students | Directory, groups, events, mentorship, job referrals | **Yes** | billable per seat |
| 6 | `student` | Current students | Placement portal, batch eligibility, mentorship (as mentee) | **Yes** | billable per seat |
| 7 | `employer` | Company representatives | Post jobs, view applicants, manage hiring | No | free, unlimited |

## Detailed Role Definitions

### institute_owner

| Field | Value |
| --- | --- |
| **Who** | Principal, Director, or Vice Chancellor of the institute |
| **Purpose** | Owns the tenant account. Billing accountability. Top-level settings only. |
| **Permissions** | View all modules, approve package upgrades, manage billing, assign tenant_admin role |
| **Does NOT do** | Day-to-day operations, member approvals, content moderation, placement operations |
| **Count** | 1 per tenant (enforced) |
| **Billable** | No |

### tenant_admin

| Field | Value |
| --- | --- |
| **Who** | Institute administrative staff — Registrar, Admin Officer, IT Admin |
| **Purpose** | Cross-module administration. Member management. Approvals. Escalation point for group-level issues. |
| **Permissions** | Approve/reject user registrations, manage all modules, assign admin and placement_officer roles, override group_admin decisions, view analytics across modules |
| **Does NOT do** | Module-specific operations (that's admin/placement_officer), group moderation (that's group_admin/group_moderator) |
| **Count** | 1-2 per tenant |
| **Billable** | No |

### admin (module-scoped)

| Field | Value |
| --- | --- |
| **Who** | Module-specific operators — Alumni Coordinator, Content Manager |
| **Purpose** | Manage specific modules via `module_scope` JSONB field. Can be scoped to alumni, placements, or both. |
| **Permissions** | Within scope: manage content, approve groups, manage events, view module analytics. Outside scope: no access. |
| **module_scope examples** | `["alumni"]`, `["placements"]`, `["alumni","placements"]`, `["alumni","content"]` |
| **Count** | 1-3 per tenant |
| **Billable** | No |

### placement_officer (department/drive scoped)

| Field | Value |
| --- | --- |
| **Who** | TPO team members — Training & Placement Officers |
| **Purpose** | Placement operations. Department and drive scoped via `module_scope`. |
| **Permissions** | Within scope: create/manage placement drives, manage companies, shortlist students, generate reports. Outside scope: no access. |
| **module_scope examples** | `["placements"]`, `["placements","dept:CSE"]`, `["placements","dept:MECH"]` |
| **Count** | 3-5 per tenant |
| **Billable** | No |

### alumni

| Field | Value |
| --- | --- |
| **Who** | Former students of the institute |
| **Purpose** | Alumni directory, groups/chapters, events, mentorship, job referrals |
| **Permissions** | View directory, join groups, register for events, post in groups, toggle is_mentor, refer jobs (in referral mode) |
| **Billable** | **Yes — per seat, only when approved** |

### student

| Field | Value |
| --- | --- |
| **Who** | Current students (all years) |
| **Purpose** | Placement portal access, batch eligibility, mentorship as mentee |
| **Permissions** | View placement drives (if eligible), apply to jobs, register for events, request mentorship (is_mentee) |
| **Final-year eligibility** | `placement_eligibility_rules.eligible_batches` (e.g., `["2026"]`) determines who can apply to drives. 3rd-year students can log in but see "not eligible" for drives. |
| **Billable** | **Yes — per seat, only when approved** |

### employer

| Field | Value |
| --- | --- |
| **Who** | Company representatives — HR managers, recruiters |
| **Purpose** | Post jobs, view applicants, manage hiring drives |
| **Permissions** | Post jobs, view applicant profiles (per tenant's sharing rules), schedule interviews, manage hiring status |
| **Recruiters** | Recruiters are users within an employer company account, linked via `employer_tenant_links.company_id`. No separate recruiter role. |
| **Billable** | No — free, unlimited |

## Scope Replaces Job Titles

The same 7 roles handle all job-title variation via `module_scope`. The buyer sees familiar job titles in the UI; the backend stays at 7 roles.

| Familiar Job Title | Actual Role | module_scope |
| --- | --- | --- |
| Alumni Content Manager | `admin` | `["alumni","content"]` |
| CSE Placement Coordinator | `placement_officer` | `["placements","dept:CSE"]` |
| TPO Assistant | `placement_officer` | `["placements"]` |
| Department Faculty Lead | `placement_officer` | `["placements","dept:MECH"]` |
| Mixed-scope Admin | `admin` | `["alumni","placements"]` |

## Final-Year Student Eligibility

| Rule | Detail |
| --- | --- |
| Single role | `student` is the single role for ALL students (all years) |
| Eligibility check | `placement_eligibility_rules.eligible_batches` (e.g., `["2026"]`) determines who can apply to drives |
| Field checked | Student's `expected_graduation_year` / `graduation_year` is checked against eligible batches |
| 3rd-year students | Can log in but can't apply to drives — they see "not eligible" |
| Only final-year | Only final-year students are eligible for placement drives |
