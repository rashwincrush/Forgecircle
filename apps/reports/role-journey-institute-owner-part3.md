# Role Journey Map Playbook — Institute Owner Execution Report (Part 3)

**Part 3: Phase 5 (Testing Checklist Framework) + Handoff Packet**

---

## Phase 5: Testing Checklist Framework

### Testing Matrix: 14 Stages x 5 Test Types = 70 Checkboxes

The HTML journey map (`ForgeCircle Role Journey Map.html`) renders 5 testing checkboxes per stage:

| Test Type | Icon | Description |
|-----------|------|-------------|
| Eagle Commander Testing | Eagle | Full eagle-view audit of the stage's logic, permissions, and blast radius |
| Logic Flows Testing | Logic | Verify the business logic flow works end-to-end |
| Workflow Testing | Workflow | Verify the multi-step workflow completes correctly |
| Screen/Button/Tab per Role | UI | Verify the UI elements render correctly for this role |
| Founder Testing | Founder | Founder-level smoke test — does the stage work for the target user? |

### Complete Testing Checklist (70 items)

#### Stage 1: Receive Invitation
- [ ] Eagle: Verify invite-only assignment flow from platform owner
- [ ] Logic: Verify no onboarding wizard redirect occurs
- [ ] Workflow: Verify login → admin dashboard landing
- [ ] UI: Verify no approval-pending screen appears
- [ ] Founder: Verify full admin access is granted immediately

#### Stage 2: Admin Dashboard
- [ ] Eagle: Verify all 9 dashboard data sources load (summary, leadership, cohort, engagement, expired jobs)
- [ ] Logic: Verify KPI counts match database state
- [ ] Workflow: Verify pending approvals link navigates to `/admin/users?status=pending`
- [ ] UI: Verify TenantOwnerSetupBanner renders for incomplete setup
- [ ] Founder: Verify dashboard loads within 8 seconds (AbortController timeout)

#### Stage 3: User Management
- [ ] Eagle: Verify user list, invite, and activity logs are tenant-scoped
- [ ] Logic: Verify invite flow sends email with correct role selection
- [ ] Workflow: Verify edit user → deactivate user flow works
- [ ] UI: Verify AdminUsersPage renders with correct columns
- [ ] Founder: Verify activity logs show audit trail

#### Stage 4: Content Moderation
- [ ] Eagle: Verify approval inbox shows pending profiles for this tenant only
- [ ] Logic: Verify approve/reject RPC calls work (`admin_update_profile_approval`)
- [ ] Workflow: Verify mentor approval → group moderation → event moderation flow
- [ ] UI: Verify AdminWorklistPage renders pending items
- [ ] Founder: Verify moderation actions persist and notify users

#### Stage 5: Content Management
- [ ] Eagle: Verify news, campaigns, and giving reports are tenant-scoped
- [ ] Logic: Verify news article creation → publish flow
- [ ] Workflow: Verify campaign launch → review → track flow
- [ ] UI: Verify AdminNewsPage and CampaignReviewQueue render
- [ ] Founder: Verify giving reports show contribution tracking

#### Stage 6: Analytics & Insights
- [ ] Eagle: Verify analytics data is tenant-scoped (not cross-tenant)
- [ ] Logic: Verify notification analytics show delivery and open rates
- [ ] Workflow: Verify analytics dashboard → insights → trends flow
- [ ] UI: Verify Analytics and AdminNarrativeCard render
- [ ] Founder: Verify insights are actionable (not just vanity metrics)

#### Stage 7: Data Tools
- [ ] Eagle: Verify data verification checks are tenant-scoped
- [ ] Logic: Verify CSV import validates data before applying
- [ ] Workflow: Verify data verification → fix → export flow
- [ ] UI: Verify DataVerificationDashboard and CSVImportExport render
- [ ] Founder: Verify CSV export includes all tenant data

#### Stage 8: Institution Settings
- [ ] Eagle: Verify settings are tenant-scoped (not platform-level)
- [ ] Logic: Verify email template customization → preview → save
- [ ] Workflow: Verify settings change → save → effect flow
- [ ] UI: Verify AdminSettings renders with correct sections
- [ ] Founder: Verify payments management works end-to-end

#### Stage 9: Company CRM
- [ ] Eagle: Verify company list is tenant-scoped
- [ ] Logic: Verify owner assignment updates company record
- [ ] Workflow: Verify add company → assign owner → track relationship flow
- [ ] UI: Verify AdminCompanyDetailPage renders with relationship details
- [ ] Founder: Verify company CRM integrates with placement drives

#### Stage 10: Placement Drives
- [ ] Eagle: Verify drive creation, applicant tracking, reports, referrals, audit trail, outcome evidence
- [ ] Logic: Verify drive eligibility rules work correctly
- [ ] Workflow: Verify create drive → link jobs → set eligibility → publish → track applicants
- [ ] UI: Verify AdminPlacementDriveDetailPage renders all tabs
- [ ] Founder: Verify placement reports show end-to-end placement tracking

#### Stage 11: Jobs & Opportunities
- [ ] Eagle: Verify job posting is tenant-scoped and visible to students
- [ ] Logic: Verify job post → manage → track applicants flow
- [ ] Workflow: Verify campus placements and referrals management
- [ ] UI: Verify job listings render with correct filters
- [ ] Founder: Verify saved jobs and job alerts work

#### Stage 12: Alumni Directory & Mentorship
- [ ] Eagle: Verify directory is tenant-scoped (not cross-tenant)
- [ ] Logic: Verify mentorship management oversees mentors and mentees
- [ ] Workflow: Verify browse directory → manage mentorship programs flow
- [ ] UI: Verify AlumniDirectory renders with search and filters
- [ ] Founder: Verify mentorship program management works

#### Stage 13: Events & Groups
- [ ] Eagle: Verify event creation is tenant-scoped
- [ ] Logic: Verify event create → host → manage registrations flow
- [ ] Workflow: Verify group management oversees all group activity
- [ ] UI: Verify Events and Groups pages render for admin
- [ ] Founder: Verify event hosting shows analytics

#### Stage 14: Messaging, Notifications, Settings & Help
- [ ] Eagle: Verify messaging, notifications, settings, and help are all accessible
- [ ] Logic: Verify CANNOT access platform operations (blocked by permission)
- [ ] Workflow: Verify message → notification → settings → support ticket flow
- [ ] UI: Verify Security & Support hub (Payments, Content Reports, Breach Report) renders
- [ ] Founder: Verify CANNOT impersonate users or assign platform owner

### Progress Tracking

The HTML file persists testing checkbox state via `localStorage` key `forge-test-state`. Each checkbox has a unique key: `{roleId}-s{stageNum}-{testId}` (e.g., `institute_owner-s1-eagle`).

**To run the testing checklist:**
1. Open `apps/web/public/ForgeCircle Role Journey Map.html` in a browser
2. Click the "Institute Owner" tab
3. Check each box as testing is completed
4. Progress bar at top shows completion percentage
5. State persists across page reloads

---

## Handoff Packet

### Executive Summary

The Role Journey Map Playbook was executed for the `institute_owner` role across all 5 phases. The institute_owner is a Tenant Admin tier role (priority 70) with invite-only access, 28 permissions, and a 14-stage journey covering the full institute management lifecycle.

**Key findings:**
- **14/14 journey stages verified** against the codebase — the existing journey map is accurate
- **3 gaps/bugs found** (1 bug, 2 gaps) across 11 audit dimensions and 10 cross-functional bridges
- **70 testing checkboxes** defined across 14 stages x 5 test types
- **0 stages require updating** in the journey map

### Gaps and Bugs Found

| # | ID | Dimension/Bridge | Description | Severity | Recommended Fix |
|---|-----|-----------------|-------------|----------|-----------------|
| 1 | IO-GAP-01 | Sidebar (Dim 3) + Placement Bridge (#5) | Placement hub hidden from sidebar despite institute_owner having `placement_drives.manage`, `company.crm.manage`, `placement_reports.view` permissions. `placementOnly: true` flag blocks visibility. | P2-MEDIUM | Add institute_owner to the placement hub visibility check, OR remove `placementOnly: true` and use permission-based gating instead |
| 2 | IO-BUG-01 | Help & Support (Dim 10) + Help Bridge (#10) | HelpCenter.jsx `linksByRole` map has no `institute_owner` key. Falls through to `linksByRole.alumni` default, showing alumni help links instead of admin help links. | P2-BUG | Add `institute_owner` key to `linksByRole` map in HelpCenter.jsx with admin help links (same as `admin` key) |
| 3 | IO-GAP-02 | Notifications (Dim 8) + Notifications Bridge (#4) | `NotificationBell.js` is deprecated (uses direct table access, deprecated RPCs). May still be rendered instead of `Bell.tsx`. | P3-LOW | Verify which notification component is rendered in the header. If deprecated, migrate to `Bell.tsx` |

### Files Audited

| File | Dimensions Covered |
|------|-------------------|
| `src/utils/authUtils.js` | Permissions (Dim 1) |
| `src/utils/acl.ts` | Permissions, Role checks (Dim 1, 11) |
| `src/utils/roleRouting.js` | Routes, Home path (Dim 2) |
| `src/routes/AdminRoutes.jsx` | Routes (Dim 2) |
| `src/routes/DashboardRoutes.jsx` | Dashboard route guard (Dim 2, 4) |
| `src/navigation/sidebarNav.js` | Sidebar/Navigation (Dim 3) |
| `src/components/Dashboard/AdminDashboard-V3.jsx` | Dashboard (Dim 4) |
| `src/components/Auth/ProtectedRoute.js` | Onboarding, Approval (Dim 5, 6) |
| `src/components/Messages/MessagingSystem.js` | Messaging (Dim 7) |
| `src/components/Notifications/NotificationBell.js` | Notifications (Dim 8) |
| `src/components/Notifications/Bell.tsx` | Notifications (Dim 8) |
| `src/components/Admin/AdminSettings.js` | Settings (Dim 9) |
| `src/components/common/HelpCenter.jsx` | Help & Support (Dim 10) |
| `src/contexts/AuthContext.js` | Permission helpers, admin-like flags |
| `src/hooks/usePermissions.js` | Permission hook |
| `apps/web/public/role-data-tenant.js` | Journey map data (Phase 3) |
| `apps/web/public/role-data-bridges.js` | Cross-functional bridges (Phase 4) |
| `apps/web/public/ForgeCircle Role Journey Map.html` | HTML visualization (Phase 5) |

### Rollback Notes

This was a **Discovery Mode only** execution — no files were modified. The 3 gaps/bugs are documented for Fix Mode. No rollback is needed.

### Next Steps (Fix Mode — requires Ashwin approval)

1. **IO-BUG-01 (P2-BUG):** Add `institute_owner` to HelpCenter.jsx `linksByRole` map
2. **IO-GAP-01 (P2-MEDIUM):** Fix placement hub sidebar visibility for institute_owner
3. **IO-GAP-02 (P3-LOW):** Verify and migrate deprecated NotificationBell.js to Bell.tsx

### Report Files

| File | Content |
|------|---------|
| `apps/reports/role-journey-institute-owner-part1.md` | Phase 1 (Role Discovery) + Phase 2 (11-Dimension Audit) |
| `apps/reports/role-journey-institute-owner-part2.md` | Phase 3 (Journey Verification) + Phase 4 (Cross-Functional Bridges) |
| `apps/reports/role-journey-institute-owner-part3.md` | Phase 5 (Testing Checklist) + Handoff Packet (this file) |

---

**Playbook:** Role Journey Map Playbook (Confluence page 8914371)
**Role:** institute_owner
**Status:** Discovery Mode complete — 3 gaps/bugs documented for Fix Mode
**Date:** 2026-08-04
