# MENTORSHIP MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Mentorship module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | 3 tiers in UI only — zero backend enforcement for mentorship. |
| **Feature Flags** | 3 flags: `mentorship_enabled` (module gate), `mentor_match_ai_enabled` (future), `profile_genie_enabled` (AI profile). |
| **Site Roles** | 4 roles can access: student, alumni, admin, super_admin. Employer is **completely blocked**. |
| **Mentorship Roles** | Dual-role system: any approved user can be a mentee; alumni can become mentors after admin approval. |
| **Mentor Status** | `profiles.mentor_status`: pending, approved, rejected (independent of app_role). |
| **Mentee Status** | `profiles.mentee_status`: pending, approved, rejected (independent of app_role). |
| **Sub-modules** | 5 major sub-modules with 25+ distinct features. |
| **Legacy Tables** | `mentorship_messages` is deprecated; mentorship chat now uses `conversations` + `messages` tables. |

---

## 1. TIERS & PRICING (UI-ONLY)

Same finding as all modules: tiers are marketing-only with zero enforcement. See `GROUPS_RESEARCH_COMPLETE.md` Section 1 for full evidence.

---

## 2. FEATURE FLAGS

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `mentorship_enabled` | `true` | Entire `/mentorship/*` route + nav | `App.js:373`, `Navigation.js:53` |
| `mentor_match_ai_enabled` | `false` | AI mentor matching feature | Migration `20260610_add_module_feature_flags.sql` |
| `profile_genie_enabled` | `true` | AI profile completion | Migration |

---

## 3. ROLES & PERMISSIONS

### 3.1 Site Role Access

| Role | Can Access Mentorship? | Can Become Mentor? | Can Become Mentee? |
|------|----------------------|-------------------|-------------------|
| `student` | Yes | No | Yes |
| `alumni` | Yes | Yes (after admin approval) | Yes |
| `employer` | **NO — redirected to /jobs** | No | No |
| `admin` | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes |

### 3.2 Route-Level Blocking

Employers hitting ANY `/mentorship` route get `EmployerRestrictedNotice` redirecting to `/jobs`.
**Source:** `App.js` lines 379-410 (11 separate route definitions, all with employer guard)

### 3.3 Mentorship Statuses (on `profiles` table)

| Status | Column | Values | Meaning |
|--------|--------|--------|---------|
| Mentor status | `profiles.mentor_status` | `pending`, `approved`, `rejected` | Tracks mentor application approval |
| Mentee status | `profiles.mentee_status` | `pending`, `approved`, `rejected` | Tracks mentee registration approval |
| Is mentor flag | `profiles.is_mentor` | `true`/`false` | Boolean flag set when mentor profile exists |

**Source:** `schema.sql` lines 1571-1576, 1687-1688

### 3.4 Dual-Role Logic

A user can be BOTH a mentee and a mentor (dual-role):
- `isDualRole = isMenteeApproved && hasMentorProfile && mentorStatus === 'approved'`
- Dual-role users see ALL tabs: Find Mentors, My Mentors, My Mentees, Requests, Settings
- Single-role mentee sees: Find Mentors, My Mentors, Requests (sent), Settings
- Single-role mentor sees: My Mentees, Requests (received), Settings

**Source:** `frontend/src/components/Mentorship/MentorshipTabs.jsx` lines 20-81, `MentorshipHub.jsx` lines 60-167

---

## 4. MODULE -> SUB-MODULE -> FEATURE TREE

```
MODULE: Mentorship
|
|- SUB-MODULE 1: Mentor Discovery
|  |- FEATURE 1.1: Browse Mentors
|  |  |- SUB: Search by expertise, industry, experience
|  |  |- SUB: Filter by availability
|  |  |- SUB: Mentor cards (avatar, bio, expertise, rating)
|  |  |- SUB: Public mentor profile view
|  |- FEATURE 1.2: Send Mentorship Request
|     |- SUB: Request form with message
|     |- SUB: Status tracking (pending/accepted/rejected)
|     |- SUB: Cancel pending request
|
|- SUB-MODULE 2: Mentee Experience
|  |- FEATURE 2.1: My Mentors
|  |  |- SUB: Active mentorship relationships
|  |  |- SUB: Relationship status (active/completed/terminated)
|  |  |- SUB: Schedule sessions
|  |- FEATURE 2.2: Mentee Settings
|     |- SUB: Career goals
|     |- SUB: Areas seeking mentorship
|     |- SUB: Specific skills to develop
|
|- SUB-MODULE 3: Mentor Experience
|  |- FEATURE 3.1: My Mentees
|  |  |- SUB: Active mentee list
|  |  |- SUB: Mentee progress tracking
|  |- FEATURE 3.2: Mentor Profile Management
|  |  |- SUB: Expertise areas
|  |  |- SUB: Mentoring statement
|  |  |- SUB: Max mentees cap (1-50, default 2)
|  |  |- SUB: Availability slots
|  |- FEATURE 3.3: Requests Received
|  |  |- SUB: Accept/reject incoming requests
|  |  |- SUB: View request message
|  |- FEATURE 3.4: Mentor Settings
|     |- SUB: Update profile
|     |- SUB: Toggle availability
|
|- SUB-MODULE 4: Sessions & Communication
|  |- FEATURE 4.1: Session Scheduling
|  |  |- SUB: Book from availability slots
|  |  |- SUB: Meeting URL (auto-populated from mentor default)
|  |- FEATURE 4.2: Mentorship Chat
|  |  |- SUB: DM thread per mentorship pair
|  |  |- SUB: Real-time messaging
|  |- FEATURE 4.3: Session Notes
|  |- FEATURE 4.4: Feedback
|     |- SUB: Rate mentor/mentee
|     |- SUB: Submit comments
|
|- SUB-MODULE 5: Admin Oversight
   |- FEATURE 5.1: Mentor Approvals
   |  |- SUB: Pending mentor applications list
   |  |- SUB: Approve mentor
   |  |- SUB: Reject mentor (with reason)
   |- FEATURE 5.2: Mentorship Analytics
      |- SUB: Active relationships count
      |- SUB: Mentor pool stats
```

---

## 5. DATABASE TABLES

| Table | Purpose | Status |
|-------|---------|--------|
| `mentors` | Mentor profiles + expertise | Active |
| `mentees` | Mentee profiles + preferences | Active |
| `mentor_profiles` | Extended mentor profile data | Active |
| `mentee_profiles` | Extended mentee profile data | Active |
| `mentor_availability` | Mentor availability slots | Active |
| `mentorship_requests` | Mentee -> mentor requests | Active |
| `mentorship_relationships` | Active/past mentorships | Active |
| `mentorship_sessions` | Scheduled sessions | Active |
| `mentorship_appointments` | Booked appointments | Active |
| `mentorship_feedback` | Ratings + comments | Active |
| `mentorship_messages` | **DEPRECATED** — uses `conversations` now | Legacy |
| `mentorship_programs` | Structured programs | Active |

---

## 6. ROUTE ACCESS MATRIX

| Route | Path | Site Roles | Permission | Feature Flag |
|-------|------|-----------|------------|-------------|
| Mentorship Hub | `/mentorship` | student, alumni, admin, super_admin | `request:mentorship` | `mentorship_enabled` |
| Mentorship Info | `/mentorship/info` | student, alumni, admin, super_admin | `request:mentorship` | `mentorship_enabled` |
| Mentor Profile | `/mentorship/mentor/:id` | student, alumni, admin, super_admin | `view:alumni_directory` | `mentorship_enabled` |
| Become Mentor | `/mentorship/become-mentor` | alumni, admin, super_admin | — | `mentorship_enabled` |
| Become Mentee | `/mentorship/become-mentee` | student, alumni, admin, super_admin | — | `mentorship_enabled` |
| Admin Approvals | `/admin/mentor-approvals` | admin, super_admin | `access:all` | `admin_console_enabled` |

---

## 7. BACKEND ENFORCEMENT

### 7.1 Key RPCs

| RPC | Auth Check | Rate Limit |
|-----|-----------|-----------|
| `create_or_update_mentor_profile` | Authenticated + not employer | None |
| `create_relationship_on_accept` trigger | On request status=accepted | Automatic |
| `admin_update_mentor_status` | Admin/super_admin only | None |
| `admin_update_mentee_status` | Admin/super_admin only | None |
| `apply_default_link_to_upcoming_sessions` | Mentor only | None |

### 7.2 Triggers

| Trigger | Table | Action |
|---------|-------|--------|
| `create_relationship_on_accept` | `mentorship_requests` | Creates `mentorship_relationships` row on accept |
| Auto-conversation | `mentorship_relationships` | Creates DM thread for mentor/mentee pair |

### 7.3 RLS Policies

Mentorship tables have RLS with policies checking:
- `mentorship_requests`: mentor or mentee can view their own; admin can view all
- `mentorship_relationships`: mentor or mentee can view their own; admin can view all
- `mentorship_feedback`: mentor or mentee can view their own; admin can view all

---

## 8. KNOWN BUGS & DRIFT

### 8.1 P2 — Legacy `mentorship_messages` Table

**Evidence:** `schema.sql:26143` — Comment on table: "LEGACY – mentorship chat now uses conversations + messages + mentorship_relationship_id. Do not use from FE."

The `mentorship_messages` table still exists but is not used by the frontend. Chat now goes through the generic messaging system (`conversations`, `messages` tables) with `mentorship_relationship_id` linking.

### 8.2 P2 — `mentors` vs `mentor_profiles` Dual Tables

Two tables store mentor data:
- `mentors` (older): `user_id`, `status`, `expertise`, `mentoring_experience_years`
- `mentor_profiles` (newer): `user_id`, `mentoring_capacity_hours`, `areas_of_expertise`, `mentoring_preferences`

Potential drift if updates go to one but not the other.

### 8.3 P3 — `max_mentees` Unenforced Frontend

`profiles.max_mentees` has CHECK constraint `> 0 AND <= 50`, but frontend may not prevent mentors from accepting beyond their cap.

---

## 9. CLAIMSAFETY CHECKPOINT

```
Status:         proven (4 accessible site roles, employer blocked)
                proven (mentor/mentee statuses are profile-level, independent of app_role)
                proven (dual-role supported: user can be both mentor and mentee)
                proven (mentorship_messages is deprecated)
                assumed (mentors vs mentor_profiles may have drift)
                unknown (whether max_mentees cap is enforced at request-accept time)

Allowed claim:  The Mentorship module supports dual roles, blocks employers entirely,
                uses profile-level mentor/mentee statuses, and has admin approval workflow.

Forbidden claim: The module has a working tier/subscription system.
                The mentorship_messages table is the current chat system.

Next action:    1. Verify max_mentees enforcement at request acceptance
                2. Consolidate mentors + mentor_profiles tables
                3. Clean up legacy mentorship_messages references
```

---

## 10. KEY SOURCE FILES

- `frontend/src/App.js:372-415` — Route definitions
- `frontend/src/components/Mentorship/MentorshipTabs.jsx` — Role-aware tab navigation
- `frontend/src/components/Mentorship/MentorshipHub.jsx` — Central hub + tab guard
- `frontend/src/components/Mentorship/MentorProfile.js` — Public mentor profile
- `frontend/src/components/Mentorship/AdminMentorApprovals.js` — Admin approval queue
- `schema.sql:269-288` — Status enums
- `schema.sql:1571-1576` — Profile mentor/mentee columns
- `schema.sql:10328-26183` — All mentorship tables
