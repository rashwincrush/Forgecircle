# Role Journey Map Playbook — Institute Owner Execution Report (Part 2)

**Part 2: Phase 3 (Journey Visualization) + Phase 4 (Cross-Functional Bridges)**

---

## Phase 3: Journey Visualization

### Verification: 14-Stage Journey Map vs Codebase

The existing journey map in `role-data-tenant.js` (lines 470-746) defines 14 stages for `institute_owner`. Each stage is verified against the codebase below.

| Stage | Title | Journey Map Claims | Codebase Verification | Match? |
|-------|-------|-------------------|----------------------|--------|
| 1 | Receive Invitation | Invite-only, no onboarding, no approval gate, lands on admin dashboard | ProtectedRoute.js: `isAdminLikeUser` bypasses onboarding + approval. roleRouting.js: home = `/admin-dashboard` | YES |
| 2 | Admin Dashboard | Total Users, Pending Approvals, Open Jobs, Admin Worklist, Setup banner, Leadership Summary, Cohort Tracking, Alumni Engagement, Expired Jobs | AdminDashboard-V3.jsx: All 9 elements confirmed (stat cards, worklist, TenantOwnerSetupBanner, leadership, engagement, expired jobs, cohort tracking) | YES |
| 3 | User Management | Users list, Invite Users, Activity Logs | AdminRoutes.jsx: `/admin/users` (AdminUsersPage), `/admin/invites` (InviteUsersPage), `/admin/activity-logs` (ActivityLogs) — all gated by permissions institute_owner has | YES |
| 4 | Content Moderation | Approval Inbox, Mentor Approvals, Group Moderation, Event Moderation | AdminRoutes.jsx: `/admin/worklist`, `/admin/mentor-approvals`, `/admin/groups`, `/admin/events/moderation` — all gated by `tenant.content.moderate` (granted) | YES |
| 5 | Content Management | News, Campaigns, Giving Reports | AdminRoutes.jsx: `/admin/news` (AdminNewsPage), `/admin/campaigns` (CampaignReviewQueue), `/admin/alumni-giving` (AdminAlumniGivingPage) — all accessible | YES |
| 6 | Analytics & Insights | Analytics dashboard, Notification Analytics, Insights | AdminRoutes.jsx: `/admin/analytics`, `/admin/notifications`, `/admin/insights` — all gated by `admin.console.access` (granted) | YES |
| 7 | Data Tools | Data Verification, Data Tools, CSV Import/Export | AdminRoutes.jsx: `/admin/verify`, `/admin/data-tools`, `/admin/csv` — all gated by `admin.console.access` (granted) | YES |
| 8 | Institution Settings | Institution settings, Email Templates, Payments | AdminRoutes.jsx: `/admin/settings` (AdminSettings), `/admin/email-templates`, `/admin/payments` — all accessible | YES |
| 9 | Company CRM | Company list, Owner assignment, Relationship details | PlacementRoutes: `/placement-staff/companies` — gated by `manage:company_crm` (institute_owner has `company.crm.manage`) | YES |
| 10 | Placement Drives | Drives list, Drive creation, Applicant tracking, Placement Reports, Referral Impact, Audit Trail, Outcome Evidence | PlacementRoutes: `/placement-staff/drives`, `/placement-staff/outcomes`, `/placement-staff/referrals`, `/placement-staff/audit-trail` — all accessible | YES |
| 11 | Jobs & Opportunities | Browse, post, manage jobs, Campus placements, Referrals, Saved jobs, Job alerts | authUtils.js: `jobs.view` + `jobs.post` granted. JobsRoutes serves institute_owner with browse + post capabilities | YES |
| 12 | Alumni Directory & Mentorship | Full alumni directory, Mentorship management | sidebarNav.js: Directory group (has `directory.alumni.view`), Mentorship group (has `mentorship.manage`) | YES |
| 13 | Events & Groups | Create, host, browse, register events; Full group management | authUtils.js: `events:create`, `events.access`, `groups.access` granted. EventsRoutes + GroupsRoutes accessible | YES |
| 14 | Messaging, Notifications, Settings & Help | Messaging, Bell icon, Notification settings, Profile/security settings, Privacy Center, Support tickets, Security & Support hub (Payments, Content Reports, Breach Report), CANNOT access platform ops, CANNOT swap roles, CANNOT access platform routes, CANNOT impersonate | All confirmed: `messaging.send`, `notifications.access`, `profile.settings.access` granted. Admin routes for payments/reports/breach accessible. Platform routes blocked (no `platform.tenants.manage`) | YES |

### Phase 3 Result

**All 14 stages verified against codebase. 14/14 match.** The journey map accurately reflects the institute_owner's actual capabilities.

**Discrepancies found:** 0
**Stages requiring update:** 0

---

## Phase 4: Cross-Functional Bridges

### Institute Owner's Position in Each Bridge

The 10 cross-functional bridges from `role-data-bridges.js` show where institute_owner connects with other roles.

| # | Bridge | Institute Owner's Role | Connected Roles | Gaps Affecting IO |
|---|--------|----------------------|-----------------|-------------------|
| 1 | Onboarding Wizard | BYPASSED (invite-only) | Student, Alumni, Employer, PO (go through wizard); 6 platform roles (also bypassed) | None — IO correctly bypasses |
| 2 | Profile Approval Gate | BYPASSED (invite-only) | Student, Alumni, Employer (go through approval); 10 invite-only roles (bypassed) | None — IO correctly bypasses |
| 3 | Messaging System | HAS messaging (9 roles with access) | Employer, Student, Alumni, PO, Tenant Admin, Admin, Platform Owner, Platform Admin | None — IO can message all users |
| 4 | Notifications System | HAS notifications (9 roles with access) | Same 9 roles as messaging | P3-LOW: Deprecated NotificationBell.js may still be rendered |
| 5 | Placement Cycle | OVERSEES placement (has `placement_drives.manage`) | PO (creates drives), Employer (posts jobs), Student (applies) | P2-MEDIUM: No sidebar nav to placement routes (placementOnly flag) |
| 6 | Jobs Infrastructure | CAN post AND manage jobs | Employer (post + manage), Alumni (referrals only), Student (browse only), PO (link to drives) | None — IO has full jobs access |
| 7 | Events Infrastructure | CAN create + host events | Employer (create + host), Student/Alumni (attend only), PO (attend only — gap) | None — IO has `events:create` |
| 8 | Alumni Directory | CAN browse + manage directory | Student, Alumni (browse), Admin (browse + manage) | None — IO has `directory.alumni.view` |
| 9 | Settings, Profile & Privacy | HAS full settings access | Same 9 roles as messaging | None — IO has `profile.settings.access` |
| 10 | Help & Support (3 Levels) | LEVEL 2 — Create support tickets | Platform Owner/Admin/Support (Level 1), IO/Tenant Admin/Admin/PO/Employer/Student/Alumni (Level 2), IO/CSM/AM (Level 3) | P2-BUG: HelpCenter shows alumni help links instead of admin help links for `institute_owner` role |

### Bridge Interaction Map for Institute Owner

```
                    ┌─────────────────────────────────────────┐
                    │         INSTITUTE OWNER (Priority 70)    │
                    │         Tenant Admin Tier                │
                    └──────────────┬──────────────────────────┘
                                   │
          ┌────────────────────────┼────────────────────────┐
          │                        │                        │
     ┌────▼────┐            ┌─────▼─────┐           ┌──────▼──────┐
     │ PLACEMENT│            │  CONTENT  │           │  ANALYTICS  │
     │ (oversees)│           │ (moderates)│          │  (views)    │
     └────┬────┘            └─────┬─────┘           └──────┬──────┘
          │                        │                        │
     ┌────▼────────┐         ┌─────▼─────┐          ┌───────▼───────┐
     │ PO creates  │         │ Approves/ │          │ Dashboard     │
     │ drives      │         │ Rejects   │          │ KPIs +        │
     │ Employer    │         │ profiles  │          │ Insights      │
     │ posts jobs  │         │ Mentor    │          │ Cohort track  │
     │ Student     │         │ approvals │          │ Engagement    │
     │ applies     │         │ Group/    │          │ Expired jobs  │
     └─────────────┘         │ Event mod │          └───────────────┘
                             └───────────┘

     MESSAGING ──── can message all users (9 roles share this)
     NOTIFICATIONS ──── bell icon + 8 categories (9 roles share this)
     SETTINGS ──── profile, security, privacy, GDPR (9 roles share this)
     HELP ──── Level 2: create tickets + bug reports (7 roles share this)

     BLOCKED FROM:
     ├── Platform operations (no platform.tenants.manage)
     ├── User impersonation (no platform.impersonation.start)
     ├── Support console (no platform.support.access)
     └── Placement sidebar hub (placementOnly flag — GAP)
```

### Phase 4 Gap Summary

| # | Bridge | Gap | Severity |
|---|--------|-----|----------|
| 4 | Notifications | Deprecated NotificationBell.js may still be rendered | P3-LOW |
| 5 | Placement Cycle | No sidebar navigation to placement routes | P2-MEDIUM |
| 10 | Help & Support | HelpCenter shows alumni help links instead of admin help links | P2-BUG |
