# Groups/Chapters: Complete Testing Checklist
**FADOS Stage 6 & 7 — E2E Setup + Run Proof**
**Date:** 2026-06-14

---

## How to Use This Checklist
Test **every button**, **every flow**, **every role**, for **both Public and Private** groups. Each test has:
- **Prerequisites** — what must be set up first
- **Steps** — exact actions
- **Expected Result** — what should happen
- **Roles to Test** — which user types must run this
- **Code Reference** — where the logic lives

**Required Test Accounts:**
| Account | Role | Purpose |
|---------|------|---------|
| `test_alumni@example.com` | alumni (approved) | Primary group creator/joiner |
| `test_student@example.com` | student (approved) | Student restrictions |
| `test_employer@example.com` | employer | Employer blocking |
| `test_admin@example.com` | admin/super_admin | Site admin actions |
| `test_unapproved@example.com` | any (unapproved) | Approval gate testing |

---

## SECTION A: ROUTE & ACCESS CONTROL TESTS

### A1. Route Guards — All Roles
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| A1.1 | `/groups` accessible to alumni | alumni | Login → navigate to `/groups` | Page loads, groups visible |
| A1.2 | `/groups` accessible to student | student | Login → navigate to `/groups` | Page loads (students can view) |
| A1.3 | `/groups` blocked for employer | employer | Login → navigate to `/groups` | Redirect to `/events` with "EmployerRestrictedNotice" |
| A1.4 | `/groups` blocked for anonymous | anon | Navigate to `/groups` without login | Redirect to `/login` |
| A1.5 | `/groups/new` accessible to alumni | alumni | Login → navigate to `/groups/new` | Create form renders |
| A1.6 | `/groups/new` blocked for student | student | Login → navigate to `/groups/new` | Redirect to `/groups` with toast "not allowed" |
| A1.7 | `/groups/new` blocked for employer | employer | Login → navigate to `/groups/new` | Redirect to `/events` |
| A1.8 | `/admin/groups` accessible to admin | admin | Login → navigate to `/admin/groups` | Admin review queue renders |
| A1.9 | `/admin/groups` blocked for alumni | alumni | Login → navigate to `/admin/groups` | "Access Denied" page |
| A1.10 | `/groups/:id/manage` accessible to creator | alumni (creator) | Login → create group → click Manage | Group management renders |
| A1.11 | `/groups/:id/manage` accessible to site admin | admin | Login → navigate to any group's manage | Group management renders with "Site Admin" badge |
| A1.12 | `/groups/:id/manage` blocked for member | alumni (member) | Login → join group → navigate to manage | Redirect to `/groups/:id` |
| A1.13 | `/groups/:id/manage` blocked for non-member | alumni (non-member) | Login → navigate to any group's manage | Redirect to `/groups/:id` |

**Code References:** <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/App.js" lines="417-449" /> <ref_file file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/routes/RequireGroupAdmin.jsx" />

---

## SECTION B: CREATE GROUP TESTS

### B1. Public Group Creation — Alumni
| # | Test | Steps | Expected |
|---|------|-------|----------|
| B1.1 | Create public group with all fields | Fill name, desc, category, tags, public, avatar | Group created; redirected to manage page; status = pending |
| B1.2 | Verify pending state | Check group detail page | "Pending Approval" banner visible; "Public" + "Pending" badges |
| B1.3 | Verify creator is admin | Check Members tab | Creator listed as "Group Administrator" with "Admin" badge |
| B1.4 | Group not visible to others until approved | Login as other alumni → check `/groups` | Group NOT in listing |
| B1.5 | Admin approves group | Login as admin → `/admin/groups` → Approve | Status changes to "Approved"; group visible in listings |
| B1.6 | Duplicate name blocked | Try creating group with same name | Toast: "A group with this name already exists" |
| B1.7 | Empty name blocked | Submit with empty name | Toast: "Group name is required" |
| B1.8 | Rate limit (5/day) | Create 6 groups in one day | 6th creation blocked with rate limit message |

**Code References:** <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Groups/CreateGroup.js" lines="31-130" />

### B2. Private Group Creation — Alumni
| # | Test | Steps | Expected |
|---|------|-------|----------|
| B2.1 | Create private group | Toggle "Private Group" ON → create | Group created with `is_private=true` |
| B2.2 | Verify private label | Check group detail | "Private" badge shown |
| B2.3 | Privacy toggle auto-save | On manage page, toggle privacy | Toggle switches; privacy saved without extra button |

### B3. Create Group — Negative Cases
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| B3.1 | Student cannot create | student | Navigate to `/groups/new` | Redirect with "not allowed" toast |
| B3.2 | Employer cannot create | employer | Navigate to `/groups/new` | Redirect to `/events` |
| B3.3 | Unapproved cannot create | unapproved | Navigate to `/groups/new` | Redirect or blocked |

---

## SECTION C: JOIN GROUP TESTS

### C1. Public Group — Auto Join
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| C1.1 | Alumni joins public group | alumni | Find approved public group → click "Join" | Becomes member immediately; badge = "Joined" |
| C1.2 | Student joins public group | student | Find approved public group → click "Join" | Becomes member (if not alumni-only) |
| C1.3 | Student blocked from alumni-only | student | Find alumni-only public group → click "Join" | "This group is for alumni only" message |
| C1.4 | Employer blocked | employer | Navigate to `/groups` | Already blocked at route level |
| C1.5 | Unapproved blocked | unapproved | Try to join | "Approval required" or blocked |
| C1.6 | Already member shows "Joined" | member | Click Join again | Button shows "Joined" (disabled) |

### C2. Private Group — Request to Join
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| C2.1 | Alumni requests to join | alumni | Find approved private group → click "Request to Join" | Status = "Request pending" (disabled) |
| C2.2 | Admin approves request | admin (group admin) | Go to manage → Pending Join Requests → Approve | User becomes member; pending count decreases |
| C2.3 | Admin rejects request | admin (group admin) | Go to manage → Pending → Reject | User NOT member; toast confirmation |
| C2.4 | Duplicate request blocked | alumni | Request again after pending | Still shows "Request pending" |
| C2.5 | Private group content hidden | non-member | Navigate to private group detail | Cannot see posts/content (members-only) |

### C3. Join — Negative Cases
| # | Test | Steps | Expected |
|---|------|-------|----------|
| C3.1 | Cannot join archived group | Try to join archived group | "This group is archived" message |
| C3.2 | Cannot join rejected group | Try to join rejected group | "This group has been rejected" message |
| C3.3 | Cannot join pending group | Try to join unapproved group | "This group is pending approval" message |
| C3.4 | Rate limit (5/day) | Join 6 groups in one day | 6th join blocked with rate limit message |

**Code References:** <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Groups/GroupsList.js" lines="44-95" /> <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/utils/acl.js" lines="41-54" />

---

## SECTION D: GROUP MANAGEMENT TESTS

### D1. Settings — Basic Information
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D1.1 | Edit group name | GA/SA | Change name → Save Changes | Name updated; reflected on detail page |
| D1.2 | Edit description | GA/SA | Change description → Save | Description updated |
| D1.3 | Edit tags | GA/SA | Change tags → Save | Tags updated |
| D1.4 | Name max length (100) | GA/SA | Type 101 chars | Counter shows amber at >90; may truncate or error |
| D1.5 | Description max length (2000) | GA/SA | Type 2001 chars | Counter shows amber at >1800 |
| D1.6 | Empty name blocked | GA/SA | Clear name → Save | "Save Changes" button disabled |

### D2. Privacy Toggle
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D2.1 | Toggle to Private | GA/SA | Click privacy toggle ON | Label changes; `is_private=true` saved |
| D2.2 | Toggle to Public | GA/SA | Click privacy toggle OFF | Label changes; `is_private=false` saved |
| D2.3 | Existing members unaffected | GA/SA | Toggle privacy | All existing members remain active |

### D3. Members — Invite by Email
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D3.1 | Invite valid user | GA/SA | Enter email → Send Invite | "Invitation sent!" toast |
| D3.2 | Invite invalid email | GA/SA | Enter "not-an-email" | "Please enter a valid email address" error |
| D3.3 | Invite existing member | GA/SA | Enter existing member email | "This user is already a member" error |
| D3.4 | Invite to archived group | GA/SA | Archive group → try invite | "Cannot invite to an archived group" |
| D3.5 | Invite to unapproved group | GA/SA | Try invite on pending group | "Cannot invite to a group that is not yet approved" |
| D3.6 | Rate limit invites | GA/SA | Send 6 invites in one day | Rate limit error |
| D3.7 | Invite employer | GA/SA | Try invite employer email | "Employers cannot be invited" error |
| D3.8 | Private group invite bypasses approval | GA/SA | Invite to private group | User becomes member directly (no pending) |

### D4. Members — Promote/Demote
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D4.1 | Promote member to admin | GA/SA | Click "Promote" on member card | Member becomes admin; "Promoted" toast |
| D4.2 | Demote admin to member | GA/SA | Click "Demote" on admin card | Admin becomes member; "Demoted" toast |
| D4.3 | Promote non-member blocked | GA/SA | Try via API (not UI) | RLS/policy blocks |

### D5. Members — Remove
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D5.1 | Remove member | GA/SA | Click trash icon → confirm | Member removed; toast confirmation |
| D5.2 | Remove last admin blocked | GA/SA | Try to remove sole admin | UI: "Cannot leave as only admin"; RPC blocks |
| D5.3 | Removed user loses access | removed user | Try to view group | Group no longer accessible |

### D6. Danger Zone
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| D6.1 | Archive group | GA/SA | Click "Archive Group" | Group archived; hidden from listings; redirected to `/groups` |
| D6.2 | Leave group as non-admin | member (not admin) | Click "Leave Group" → confirm | User leaves; no longer member |
| D6.3 | Leave group as only admin blocked | GA (sole admin) | Try to leave | Button disabled; "You cannot leave as the only admin" |
| D6.4 | Site admin can archive any group | SA | Go to any group's manage → Archive | Group archived |

**Code References:** <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/pages/GroupManage.jsx" lines="298-324" /> <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/pages/GroupManage.jsx" lines="1470-1510" />

---

## SECTION E: POSTS & COMMENTS TESTS

### E1. Post Creation
| # | Test | Role | Group Type | Steps | Expected |
|---|------|------|------------|-------|----------|
| E1.1 | Member creates post | member | Public | Fill composer → Post | Post appears in feed |
| E1.2 | Member creates post | member | Private | Fill composer → Post | Post appears in feed |
| E1.3 | Admin-only-posts: member blocked | member | Public (admin-only) | Try to post | Composer hidden or disabled |
| E1.4 | Admin-only-posts: admin can post | admin | Public (admin-only) | Fill composer → Post | Post appears |
| E1.5 | Non-member cannot post | non-member | Public | Try to access composer | Composer not visible |
| E1.6 | Archived group: no posting | member | Archived | Try to post | "Group is archived" or composer hidden |
| E1.7 | Post with image | member | Public | Add image → Post | Image renders in post |

### E2. Post Actions
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| E2.1 | Edit own post | author | Click Edit → change text → Save | Post updated; "edited" indicator |
| E2.2 | Delete own post | author | Click Delete → confirm | Post removed from feed |
| E2.3 | Admin edits any post | admin | Click Edit on another's post | Post updated |
| E2.4 | Admin deletes any post | admin | Click Delete on another's post | Post removed |
| E2.5 | Non-author cannot edit | other member | Try to edit | No edit button visible |
| E2.6 | Report post | any member | Click Report → select reason | Report submitted |

### E3. Comments
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| E3.1 | Member comments | member | Fill comment box → Comment | Comment appears under post |
| E3.2 | Realtime comment update | member | Have another user comment simultaneously | Comment appears without refresh |
| E3.3 | Edit own comment | author | Click Edit → change → Save | Comment updated |
| E3.4 | Delete own comment | author | Click Delete | Comment removed |
| E3.5 | Non-member cannot comment | non-member | Try to comment | "Join the group to comment" message |
| E3.6 | Employer cannot comment | employer | If somehow on page | "Employers cannot comment" message |
| E3.7 | Archived group: read-only | member | Try to comment | "Group is archived. Comments are read-only" |

**Code References:** <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/components/Groups/CommentsThread.jsx" lines="18-35" /> <ref_snippet file="/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/frontend/src/utils/acl.js" lines="28-34" />

---

## SECTION F: POLLS TESTS

### F1. Poll Creation & Voting
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| F1.1 | Admin creates poll | admin | Click "New Poll" → fill → submit | Poll appears in list |
| F1.2 | Member votes | member | Click option → Vote | Vote recorded; results show |
| F1.3 | Cannot vote twice | member | Try to vote again | "You already voted" error |
| F1.4 | Close poll | admin (or creator) | Click Close icon | Poll shows "Closed" |
| F1.5 | Delete poll | admin (or creator) | Click Delete → confirm | Poll removed |
| F1.6 | Non-admin cannot create | member | Try to create poll | No "New Poll" button |

---

## SECTION G: RESOURCES TESTS

### G1. Resource Management
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| G1.1 | Admin adds resource | admin | Click "Add Resource" → fill → submit | Resource appears in list |
| G1.2 | Member downloads resource | member | Click download icon | File opens/downloads |
| G1.3 | Pin resource | admin | Click Pin | Resource moves to top; "Pinned" badge |
| G1.4 | Unpin resource | admin | Click Unpin | "Pinned" badge removed |
| G1.5 | Delete resource | admin (or uploader) | Click Delete → confirm | Resource removed |
| G1.6 | Non-admin cannot add | member | Try to add resource | No "Add Resource" button |

---

## SECTION H: ANNOUNCEMENTS TESTS

### H1. Announcement CRUD
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| H1.1 | Admin creates announcement | admin | Fill title, content → Publish | Announcement appears in tab |
| H1.2 | Featured announcement sticky | admin | Mark as Featured → Publish | Appears in featured section |
| H1.3 | Edit announcement | admin (or author) | Click Edit → change → Save | Updated |
| H1.4 | Delete announcement | admin (or author) | Click Delete → confirm | Removed |
| H1.5 | Image upload | admin | Add image → Publish | Image renders |
| H1.6 | Member views announcements | member | Open Announcements tab | Announcements visible |

---

## SECTION I: ADMIN REVIEW QUEUE TESTS (`/admin/groups`)

### I1. Review Actions
| # | Test | Role | Steps | Expected |
|---|------|------|-------|----------|
| I1.1 | View pending groups | admin | Navigate to `/admin/groups` | Pending groups listed with yellow badge |
| I1.2 | Approve group | admin | Click Approve on pending group | Status changes to "Approved"; green badge |
| I1.3 | Reject group | admin | Click Reject → enter reason | Status changes to "Rejected"; red badge |
| I1.4 | Archive group | admin | Click Archive → confirm | Group archived; grey badge |
| I1.5 | Delete group | admin | Click Delete → confirm | Group permanently deleted |
| I1.6 | Filter by status | admin | Select "Pending" from dropdown | Only pending groups shown |
| I1.7 | Search groups | admin | Type in search box | Matching groups shown |
| I1.8 | View member count | admin | Check group card | Member count displayed |

---

## SECTION J: SECURITY & RLS PENETRATION TESTS

### J1. Frontend Security
| # | Test | Steps | Expected |
|---|------|-------|----------|
| J1.1 | Employer route block | As employer, try `/groups` | Redirect to `/events` |
| J1.2 | Student create block | As student, try `/groups/new` | Redirect to `/groups` |
| J1.3 | Non-admin manage block | As member, try `/groups/:id/manage` | Redirect to group detail |

### J2. API Security (Direct Supabase Calls)
| # | Test | Steps | Expected |
|---|------|-------|----------|
| J2.1 | Anonymous cannot read groups | Call `supabase.from('groups').select('*')` without auth | Empty results or 401 |
| J2.2 | Employer cannot join group | As employer, call `joinGroupRpc()` | RLS/RPC error |
| J2.3 | Non-member cannot post | As non-member, INSERT into `group_posts` | RLS blocks (42501) |
| J2.4 | Non-admin cannot approve member | As member, call `approveGroupMember()` | RLS/RPC error |
| J2.5 | Student cannot create group | As student, call `create_group_and_add_admin` RPC | RPC error (42501) |
| J2.6 | Unapproved cannot create | As unapproved, call `create_group_and_add_admin` | RPC error (42501) |

### J3. Rate Limiting
| # | Test | Steps | Expected |
|---|------|-------|----------|
| J3.1 | Group creation rate limit | Create 6 groups in rapid succession | 6th fails with 42901 |
| J3.2 | Join rate limit | Join 6 groups in rapid succession | 6th fails with 42901 |
| J3.3 | Invite rate limit | Send 6 invites in rapid succession | 6th fails with 42901 |

---

## SECTION K: PERFORMANCE & EDGE CASE TESTS

### K1. Scale
| # | Test | Steps | Expected |
|---|------|-------|----------|
| K1.1 | Many members | Group with 50+ members | Member list loads; "Load More" works |
| K1.2 | Many posts | Group with 100+ posts | Posts load; no performance degradation |

### K2. Data Integrity
| # | Test | Steps | Expected |
|---|------|-------|----------|
| K2.1 | Orphan group protection | Try to remove last admin | Blocked at UI and RPC |
| K2.2 | Cascade delete | Delete group with posts, comments, members | All related data cleaned up |

---

## SECTION L: PUBLIC vs PRIVATE COMPARISON MATRIX

Test each flow below for BOTH Public and Private groups:

| Flow | Public Result | Private Result |
|------|--------------|----------------|
| Join → immediate membership | ✅ Yes | ❌ Pending |
| Content visible to non-member | ✅ Posts visible | ❌ Hidden |
| Comment without membership | ❌ Blocked | ❌ Blocked |
| Invite bypasses approval | N/A | ✅ Yes |
| Admin approval required | ❌ No | ✅ Yes |

---

## Test Execution Tracker

Use this to track progress. Total tests: ~90

| Section | Tests | Passed | Failed | Skipped |
|---------|-------|--------|--------|---------|
| A. Route Guards | 13 | | | |
| B. Create Group | 12 | | | |
| C. Join Group | 10 | | | |
| D. Group Management | 18 | | | |
| E. Posts & Comments | 13 | | | |
| F. Polls | 6 | | | |
| G. Resources | 6 | | | |
| H. Announcements | 6 | | | |
| I. Admin Review | 8 | | | |
| J. Security/RLS | 9 | | | |
| K. Performance/Edge | 2 | | | |
| **TOTAL** | **~103** | | | |

---

*Use this checklist during Fix Mode validation and before production readiness claims.*
