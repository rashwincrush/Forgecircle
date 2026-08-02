# Part 4: Role Audit — 7 Tenant Roles

**Schema:** `public` (V2 canonical)

---

## ROLE 1: Student

### Story
A current student discovering jobs, applying for placements, finding mentors, joining events and groups, building their profile.

### DB Permissions (8)
```
directory.alumni.view, events.access, groups.access, jobs.apply,
jobs.view, messaging.send, news.access, profile.settings.access
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Directory, Opportunities (5 tabs), Mentorship, Communities (Events, Groups, Contributions) | Student needs discovery + application tools |
| **Header** | Profile, Security, Notification Settings, Help, Contact, Logout, Messages, Notifications | Standard cross-cutting |
| **Quick Action** | "Find Jobs" (hidden by default) | Secondary action |
| **Routes** | /student-dashboard, /directory, /jobs/*, /mentorship/*, /events/*, /groups/*, /profile/*, /messages/* | All student-facing routes |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | All tenant-scoped items visible, admin/platform items hidden |
| Header | ✅ Clean | Standard items only, no admin quick action |
| Routes | ✅ Clean | ProtectedRoute blocks admin routes (no admin.console.access) |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

---

## ROLE 2: Alumni

### Story
A graduate staying connected, giving back via contributions, mentoring students, referring jobs, attending events.

### DB Permissions (9)
```
directory.alumni.view, events.access, groups.access, jobs.apply,
jobs.view, mentorship.request, messaging.send, news.access,
profile.settings.access
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Directory, Opportunities (5 tabs), Mentorship, Communities (Events, Groups, Contributions) | Same as student + mentorship request + contributions |
| **Header** | Same as student + "Mentor" quick action (hidden) | Standard |
| **Routes** | /alumni-dashboard, /directory, /jobs/*, /mentorship/*, /events/*, /groups/*, /alumni-giving/*, /profile/*, /messages/* | All alumni-facing routes |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Same as student, plus alumni-giving is visible (isAlumni or isAdminLike check passes) |
| Header | ✅ Clean | Standard items |
| Routes | ✅ Clean | All alumni routes accessible |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

---

## ROLE 3: Employer

### Story
A company representative posting jobs, managing applicants, building company profile, hiring.

### DB Permissions (11)
```
company.profile.manage, events.access, events.create, groups.access,
job_applications.view, jobs.manage, jobs.post, jobs.view, messaging.send,
news.access, profile.settings.access
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Opportunities (My Job Postings), Company | Employer needs job management + company profile |
| **Header** | Profile, Security, Notifications, Help, Contact, Logout, Messages, Notifications + "Post Job" quick action + Company link in dropdown | Employer-specific |
| **Routes** | /employer-dashboard, /jobs/manage/*, /jobs/post/*, /company/*, /profile/*, /messages/* | Employer routes only |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Directory hidden (employerHidden), Mentorship hidden (employerHidden), Groups hidden (employerHidden), Admin hidden (no admin.console.access) |
| Header | ✅ Clean | "Post Job" visible, Company link visible |
| Routes | ✅ Clean | ProtectedRoute blocks admin routes |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

**Note:** Employer has `events.access` and `groups.access` permissions in the DB but the sidebar hides these via `employerHidden` flag. This is a **UX decision** (employer doesn't need events/groups in sidebar) but the routes are still accessible. **Flagged as minor inconsistency** — should the employer see events/groups or not?

---

## ROLE 4: Placement Officer

### Story
A placement officer managing placement drives, companies, outcomes, tracking student placement status.

### DB Permissions (10)
```
company.crm.manage, events.access, groups.access, jobs.post,
messaging.send, news.access, placement_drives.manage,
placement_reports.view, profile.settings.access, tenant.placement.manage
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Directory, Placement (5 items: Companies, Drives, Outcomes, Referrals, Audit), Communities (Events, Contributions) | Placement management + limited community access |
| **Header** | Standard + "New Drive" quick action | Placement-specific |
| **Routes** | /placement-dashboard, /admin/companies/*, /admin/placement-drives/*, /admin/outcomes/*, /admin/placement-referrals/*, /admin/placement-audit-trail/*, /events/*, /alumni-giving/*, /directory/* | Placement routes + limited community |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Role-exclusive sidebar (line 116-124) only allows PLACEMENT_ALLOWED_GROUPS |
| Header | ✅ Clean | "New Drive" visible |
| Routes | ✅ Clean | ProtectedRoute blocks admin routes (no admin.console.access) |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

---

## ROLE 5: Admin (Program Admin)

### Story
A program administrator managing users, approving content, running analytics, configuring tenant settings.

### DB Permissions (18)
```
admin.console.access, alumni_giving.access, company.crm.manage,
directory.alumni.view, events.access, events.create, groups.access,
jobs.post, jobs.view, mentorship.manage, messaging.send, news.access,
notifications.access, placement_drives.manage, placement_reports.view,
profile.settings.access, tenant.content.moderate, tenant.placement.manage
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home, Directory, Opportunities, Mentorship, Communities, People (3), Content & Approvals (7), Analytics (3), Data Tools (3), Platform Settings (2), Security & Support (3) | Admin needs all tenant management tools + preview of student experience |
| **Header** | Standard + "Invite" quick action | Admin-specific |
| **Routes** | /admin-dashboard, /admin/* (most), /directory/*, /jobs/*, /mentorship/*, /events/*, /groups/*, /profile/*, /messages/* | Admin + student routes |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Admin groups visible (adminOnly: true, isAdmin: true → correct), platform groups hidden (platformOnly: true, isPlatformLevel: false → correct) |
| Header | ✅ Clean | "Invite" visible |
| Routes | ✅ Clean | Admin routes accessible (has admin.console.access + tenant.* permissions) |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

**Note:** Admin sees student modules (Directory, Opportunities, Mentorship, Communities) in sidebar. This is intentional — admin can preview the student experience. **Product decision: keep or hide?**

---

## ROLE 6: Tenant Admin (Institute Admin)

### Story
An institute administrator with full tenant management capabilities including settings and member management.

### DB Permissions (22)
```
admin.console.access, admin.console.manage_settings, alumni_giving.access,
company.crm.manage, directory.alumni.view, events.access, events.create,
groups.access, jobs.post, jobs.view, mentorship.manage, messaging.send,
news.access, notifications.access, placement_drives.manage,
placement_reports.view, profile.settings.access, tenant.content.moderate,
tenant.members.assign_admin, tenant.members.manage, tenant.placement.manage,
tenant.settings.manage
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Same as Admin + Settings management + Member assignment | Full tenant admin |
| **Header** | Standard + "Invite" quick action | Admin-specific |
| **Routes** | /admin-dashboard, /admin/* (all), + all student routes | Full tenant admin + preview |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ✅ Clean | Same as admin, plus settings routes work (has tenant.settings.manage) |
| Header | ✅ Clean | "Invite" visible |
| Routes | ✅ Clean | All admin routes accessible |

### Leaks: 0
### Missing: 0
### UX Coherence: ✅ Clean
### Verdict: **PASS**

---

## ROLE 7: Institute Owner

### Story
The owner of the institute with full tenant authority including ownership transfer.

### DB Permissions (9)
```
admin.console.access, tenant.content.moderate, tenant.members.assign_admin,
tenant.members.assign_tenant_admin, tenant.members.manage,
tenant.owner.assign, tenant.owner.transfer, tenant.placement.manage,
tenant.settings.manage
```

### What He SHOULD See

| Layer | Items | Rationale |
|-------|-------|-----------|
| **Sidebar** | Home → /admin-dashboard, Admin console (6 hubs, 24 items) | Owner needs all tenant admin tools |
| **Header** | Standard + "Invite" quick action | Admin-specific |
| **Routes** | /admin-dashboard, /admin/* (most) | Tenant admin routes |

### What He ACTUALLY Sees

| Layer | Status | Details |
|-------|--------|---------|
| Sidebar | ⚠️ Issue | Admin groups visible (correct), but `isSuperAdmin = true` (LEAK from roleIdentity.js) |
| Header | ⚠️ Issue | Home dashboard is `/super-admin-dashboard` (WRONG — should be `/admin-dashboard`) |
| Routes | ⚠️ Issue | `/founder-cockpit` route requires `platform.tenants.manage` → BLOCKED (correct). But `isSuperAdmin = true` could leak superAdminOnly items. |

### Issues Found

| # | Issue | Root Cause | Severity |
|---|-------|-----------|----------|
| 1 | Home dashboard is `/super-admin-dashboard` | `roleRouting.js` line 89: `case 'institute_owner': return '/super-admin-dashboard'` | P1 |
| 2 | `isSuperAdmin()` returns true | `roleIdentity.js` line 113: `institute_owner` hardcoded in isSuperAdmin | P1 |
| 3 | Missing student module permissions | DB only grants 9 permissions (admin has 18, tenant_admin has 22). Institute owner can't see Directory, Opportunities, Mentorship, Communities in sidebar because he lacks `directory.alumni.view`, `jobs.view`, etc. | P2 |

### Leaks: 0 (no platform items leak into sidebar)
### Missing: Student module permissions (Directory, Jobs, Mentorship, Communities) — institute_owner has fewer permissions than tenant_admin
### UX Coherence: ⚠️ Wrong dashboard + identity confusion
### Verdict: **FAIL** — Institute owner has LESS permissions than tenant_admin but is treated as MORE privileged. This is backwards.

### The Institute Owner Paradox

```
institute_owner (P70) has 9 permissions
tenant_admin (P60) has 22 permissions
admin (P50) has 18 permissions

But:
institute_owner → isSuperAdmin = true
tenant_admin → isSuperAdmin = false
admin → isSuperAdmin = false

And:
institute_owner → home = /super-admin-dashboard (platform dashboard)
tenant_admin → home = /admin-dashboard (tenant dashboard)
admin → home = /admin-dashboard (tenant dashboard)
```

**The institute_owner has the highest priority but the fewest permissions. He's treated as a platform owner in the UI but only has tenant-level DB permissions. This is a fundamental design contradiction.**
