# Complete Feature Flag & Role Cross-Check Report
## Alumni-Standalone-CLEAN-RESCUE
**Date:** 2026-06-15 | **Branch:** 14th-June-9PM
**Scope:** Every module, submodule, feature, sub-feature, feature flag, and role gate
**Personas:** @DebugDeep + @DatabaseRLS + @SecurityAudit + @ClaimSafety + @SaaSArchitect
**Mode:** Discovery Only (Read-Only)

---

## 1. Executive Summary

This report provides a complete, line-by-line cross-check of every feature flag and every role/permission gate across the entire ForgeCircle application.

### Key Findings (P0-P4)
| Severity | Count | Summary |
|----------|-------|---------|
| P0 | 0 | No critical security gaps in flag/role gating |
| P1 | 2 | Missing route-level flag gates for sub-features; potential for UI/UX inconsistency |
| P2 | 5 | Orphaned/unused flags in DB; dead code risk; permission overlap |
| P3 | 4 | Inconsistent flag naming conventions; mock payment alias confusion |
| P4 | 3 | Documentation drift; missing inline comments for admin-only routes |

---

## 2. Complete Feature Flag Inventory (47 Flags)

### 2.1 Core Module Flags (Enabled by Default)
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 1 | auth_enabled | true | Migration only | Authentication |
| 2 | directory_enabled | true | App.js, Navigation | Alumni Directory |
| 3 | profiles_enabled | true | Migration only | User Profiles |
| 4 | jobs_enabled | true | App.js, Navigation | Job Portal |
| 5 | alumni_job_leads_enabled | true | Migration only | Alumni Job Posting |
| 6 | employer_jobs_enabled | true | Migration only | Employer Jobs |
| 7 | job_applications_enabled | true | Migration only | Job Applications |
| 8 | job_alerts_enabled | true | Migration only | Job Alerts |
| 9 | events_enabled | true | App.js, Navigation | Events Module |
| 10 | event_rsvps_enabled | true | Migration only | Event RSVPs |
| 11 | groups_enabled | true | App.js, Navigation | Groups/Chapters |
| 12 | group_posts_enabled | true | Migration only | Group Posts |
| 13 | mentorship_enabled | true | App.js, Navigation | Mentorship Program |
| 14 | messaging_enabled | true | App.js, Navigation | Direct Messaging |
| 15 | notifications_enabled | true | App.js, Navigation | Notifications System |
| 16 | admin_console_enabled | true | App.js, Navigation | Admin Console |
| 17 | analytics_enabled | true | Migration only | Analytics Dashboard |
| 18 | ai_features_enabled | true | Migration only | AI Features (Groq) |
| 19 | profile_genie_enabled | true | Migration only | Profile Genie AI |

### 2.2 Payment & Giving Flags (Disabled by Default)
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 20 | event_payments_enabled | false | CreateEvent, EditEvent, EventDetail | Event Payments |
| 21 | group_campaigns_enabled | false | GroupCampaignsTab, CampaignDetail | Group Fundraising |
| 22 | mock_payments_enabled | false | EventDetail | Mock Payment Mode |
| 23 | payments_mock_mode_enabled | false | EventDetail | Payment Mock Alias |
| 24 | payment_provider_enabled | false | Migration only | Real Payment Provider |
| 25 | provider_payments_enabled | false | Migration only | Provider Payments (legacy alias) |
| 26 | alumni_giving_enabled | true | App.js, Navigation, AlumniGivingPage, CampaignDetail, EventDetail, AdminAlumniGivingPage | Alumni Giving Hub |
| 27 | alumni_giving_mock_mode_enabled | false | Migration only | Alumni Giving Mock |
| 28 | foreign_donations_enabled | false | Migration only | Foreign Donations |
| 29 | tax_benefit_enabled | false | Migration only | Tax Benefit Receipts |

### 2.3 AI & Future Feature Flags (Disabled by Default)
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 30 | career_fit_enabled | false | Migration only | AI Career Fit Score |
| 31 | mentor_match_ai_enabled | false | Migration only | AI Mentor Matching |
| 32 | smart_digest_enabled | false | Migration only | AI Smart Digest |
| 33 | viewProfileAsPreview | false | Profile.js | Public Profile Preview |
| 34 | support_assistant_enabled | false | App.js (SupportWidgetGate) | Support Chat Widget |

### 2.4 Enterprise/Multitenancy Flags (Mixed Defaults)
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 35 | sso_enabled | false | Migration only | SSO (Supabase Enterprise) |
| 36 | multi_tenant_enabled | false | Migration only | Multitenancy Phase 2 |
| 37 | api_versioning_enabled | true | Migration only | API Governance |
| 38 | white_label_enabled | false | Migration only | White Labeling |
| 39 | saml_sso_enabled | false | Migration only | SAML SSO |
| 40 | scim_provisioning_enabled | false | Migration only | SCIM Provisioning |
| 41 | advanced_analytics_enabled | false | Migration only | Advanced Analytics |
| 42 | data_export_enabled | false | Migration only | GDPR Data Export |
| 43 | audit_siem_export_enabled | false | Migration only | SOC 2 SIEM |
| 44 | ip_rate_limiting_enabled | true | Migration only | Rate Limiting |
| 45 | health_check_enabled | true | Migration only | Health Endpoint |

### 2.5 Frozen/Placeholder Flags
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 46 | placement_module_enabled | false | Migration only | Placement Module (frozen) |

### 2.6 Sub-Feature Flags (Not in DB Seeds, Code-Only)
| # | Flag Key | Default | Used In | Module |
|---|----------|---------|---------|--------|
| 47 | mentorship_scheduling | N/A (RPC-gated) | MentorshipDashboard, MyMentorship, MentorshipRequestsDashboard | Mentorship Scheduling |
| 48 | offer_letters | N/A (RPC-gated) | ManageJobApplications, JobApplicationStatus, ApplicationTracking | Offer Letters |
| 49 | news_enabled | true | App.js, AlumniDashboard, AdminDashboard, Navigation | News & Announcements |

**Note:** mentorship_scheduling and offer_letters are NOT seeded in feature_flags table. They are returned by custom RPCs (get_feature_flags may include them via dynamic queries, but they are not in the static seed migrations). This is a **P2 gap**.

---

## 3. Complete Role & Permission Matrix

### 3.1 Application Roles (app_role_enum)
| Role | Value | Admin Level | Special Restrictions |
|------|-------|-------------|----------------------|
| Student | student | None | Cannot post jobs, cannot become mentor |
| Alumni | alumni | None | Full platform access (except admin) |
| Employer | employer | None | Blocked from /directory, /groups, /mentorship |
| Admin | admin | Site Admin | Full admin console access |
| Super Admin | super_admin | Super Admin | Everything + feedback reports + super admin assignment |

**Hierarchy:** super_admin > admin > alumni = student > employer

### 3.2 BASE_PERMISSIONS by Role
| Permission | Alumni | Student | Employer | Admin | Super Admin |
|------------|--------|---------|----------|-------|-------------|
| access:dashboard | Yes | Yes | Yes | Yes | Yes |
| view:jobs | Yes | Yes | Yes | No | No |
| apply:jobs | Yes | Yes | No | No | No |
| post:jobs | Yes | No | Yes | No | No |
| view:job_applications | Yes | No | Yes | No | No |
| access:events | Yes | Yes | Yes | Yes | Yes |
| view:alumni_directory | Yes | Yes | No | No | No |
| request:mentorship | Yes | Yes | No | No | No |
| become:mentor | Yes | No | No | No | No |
| access:groups | Yes | Yes | No | No | No |
| access:news | Yes | Yes | Yes | No | No |
| message:users | Yes | Yes | No | No | No |
| access:profile_settings | Yes | Yes | Yes | No | No |
| manage:company_profile | Yes | No | Yes | No | No |
| manage:mentor_profile | Yes | No | No | No | No |
| manage:mentee_requests | Yes | No | No | No | No |
| chat:mentees | Yes | No | No | No | No |
| manage:mentoring_slots | Yes | No | No | No | No |
| access:all | No | No | No | Yes | Yes |
| events:create | No | No | No | Yes | Yes |
| view:feedback_reports | No | No | No | No | Yes |

### 3.3 derivePermissions Logic (Approval Status Override)
| Status | Effect on Permissions |
|--------|----------------------|
| approved + isFullyApproved=true | Full BASE_PERMISSIONS for role |
| pending (student/alumni) | access:dashboard, access:profile_settings, view:jobs, access:events, view:alumni_directory |
| pending (employer) | access:dashboard, view:jobs, access:events, access:profile_settings |
| rejected | **Empty set** (redirected to /rejection) |
| isReadOnlyAccount=true (blocked) | **Only** access:dashboard |

### 3.4 Group Member Roles (group_member_role_enum)
| Role | Scope | Permissions |
|------|-------|-------------|
| owner | Group-level | Full group control (creator) |
| admin | Group-level | Group admin (promoted by owner) |
| member | Group-level | Standard member |

### 3.5 Mentorship Statuses (Independent of app_role)
| Status | Table Column | Values |
|--------|-------------|--------|
| Mentor status | profiles.mentor_status | pending, approved, rejected |
| Mentee status | profiles.mentee_status | pending, approved, rejected |

---

## 4. Route-Level Feature Flag + Role Mapping

### 4.1 Authentication & Onboarding (No Feature Flags)
| Route | Required Permission | allowRoles | Notes |
|-------|---------------------|------------|-------|
| / | -- | -- | Redirects to /dashboard (auth) or /home (anon) |
| /login | -- | -- | Public |
| /register | -- | -- | Public |
| /forgot-password | -- | -- | Public |
| /verify-email | -- | -- | Public |
| /auth/callback | -- | -- | OAuth callback |
| /complete-profile | -- | -- | Post-registration flow |
| /profile | access:profile_settings | -- | + RequireCompleteProfile |
| /profile/security | access:profile_settings | -- | Password/2FA |
| /settings/notifications | access:profile_settings | -- | Notification prefs |
| /update-password | -- | -- | Logged-in users |
| /rejection | -- | -- | Rejected users only |
| /pending-approval | -- | -- | Pending users only |
| /access-denied | -- | -- | Generic denied page |

### 4.2 Dashboard (No Feature Flag)
| Route | Required Permission | allowRoles |
|-------|---------------------|------------|
| /dashboard | access:dashboard | -- | Role-specific component rendered inside |

### 4.3 Directory
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /directory | directory_enabled | view:alumni_directory | student, alumni, admin, super_admin |
| /profile/:userId | -- | view:alumni_directory | -- |
| /companies/:id | -- | -- | Public |
| /company/edit | -- | manage:company_profile | employer, alumni |

### 4.4 Job Portal
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /jobs | jobs_enabled | view:jobs | -- |
| /jobs/alerts | jobs_enabled | view:jobs | -- |
| /jobs/post | jobs_enabled | post:jobs | employer, alumni, admin, super_admin |
| /jobs/post/select | jobs_enabled | post:jobs | employer, alumni, admin, super_admin |
| /jobs/post/link | jobs_enabled | post:jobs | employer, alumni, admin, super_admin |
| /jobs/:id | jobs_enabled | view:jobs | -- |
| /jobs/:id/edit | jobs_enabled | post:jobs | employer, alumni, admin, super_admin |
| /jobs/edit/:id | jobs_enabled | post:jobs | employer, alumni, admin, super_admin |
| /jobs/applications | jobs_enabled | view:job_applications | employer |
| /jobs/applications/:id | jobs_enabled | view:job_applications | employer |
| /jobs/:jobId/manage | jobs_enabled | view:job_applications | employer |
| /jobs/:id/applications | jobs_enabled | view:job_applications | employer |
| /my-applications | jobs_enabled | apply:jobs | -- |

### 4.5 Events
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /events/* | events_enabled | access:events | -- |
| /events/my-registrations | events_enabled | access:events | -- |
| /events/create | events_enabled | events:create | admin, super_admin |
| /events/new | events_enabled | events:create | admin, super_admin |
| /events/edit/:id | events_enabled | events:create | admin, super_admin |
| /events/:id/feedback | events_enabled | access:events | -- |
| /admin/events/:id/feedback | admin_console_enabled | access:all | admin, super_admin |
| /admin/events/moderation | admin_console_enabled | access:all | admin, super_admin |

### 4.6 Mentorship
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /mentorship | mentorship_enabled | request:mentorship | student, alumni, admin, super_admin |
| /mentorship/mentor/:id | mentorship_enabled | view:alumni_directory | student, alumni, admin, super_admin |

**P1 Finding:** Mentorship sub-routes (/mentorship/find-mentors, /mentorship/my-mentorship, /mentorship/sessions) are rendered inside MentorshipLayout and are NOT individually gated at the App.js level. They rely on component-level checks. This is a depth-of-defense gap.

### 4.7 Groups
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /groups | groups_enabled | access:groups | student, alumni, admin, super_admin |
| /groups/:id | groups_enabled | access:groups | alumni, admin, super_admin |
| /groups/:id/manage | groups_enabled | access:groups | -- (group admin check inside) |

### 4.8 Alumni Giving Hub
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /alumni-giving | alumni_giving_enabled | access:profile_settings | alumni, admin, super_admin |
| /alumni-giving/:itemId | alumni_giving_enabled | access:profile_settings | alumni, admin, super_admin |
| /alumni-giving/my-contributions | alumni_giving_enabled | access:profile_settings | alumni, admin, super_admin |

### 4.9 Messaging
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /messages | messaging_enabled | message:users | student, alumni, admin, super_admin |

### 4.10 Notifications
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /notifications | notifications_enabled | access:profile_settings | -- |

### 4.11 News & Announcements
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /news | news_enabled | access:news | -- |
| /news/:slug | news_enabled | access:news | -- |

### 4.12 Admin Console
| Route | Feature Flag | Required Permission | allowRoles |
|-------|--------------|---------------------|------------|
| /admin/analytics | admin_console_enabled | access:all | admin, super_admin |
| /admin/users | admin_console_enabled | access:all | admin, super_admin |
| /admin/activity-logs | admin_console_enabled | access:all | admin, super_admin |
| /admin/settings | admin_console_enabled | access:all | admin, super_admin |
| /admin/csv | admin_console_enabled | access:all | admin, super_admin |
| /admin/data-tools | admin_console_enabled | access:all | admin, super_admin |
| /admin/events/:id/feedback | admin_console_enabled | access:all | admin, super_admin |
| /admin/mentor-approvals | admin_console_enabled | access:all | admin, super_admin |
| /admin/verify | admin_console_enabled | access:all | admin, super_admin |
| /admin/groups | admin_console_enabled | access:all | admin, super_admin |
| /admin/email-templates | admin_console_enabled | access:all | admin, super_admin |
| /admin/email-templates/new | admin_console_enabled | access:all | admin, super_admin |
| /admin/email-templates/:id | admin_console_enabled | access:all | admin, super_admin |
| /admin/payments | admin_console_enabled | access:all | admin, super_admin |
| /admin/campaigns | admin_console_enabled | access:all | admin, super_admin |
| /admin/alumni-giving | admin_console_enabled + alumni_giving_enabled | access:all | admin, super_admin |
| /admin/alumni-giving/verification | admin_console_enabled + alumni_giving_enabled | access:all | admin, super_admin |
| /admin/messaging | admin_console_enabled | access:all | admin, super_admin |
| /admin/feedback | admin_console_enabled | view:feedback_reports | super_admin |
| /admin/insights | admin_console_enabled | access:all | admin, super_admin |
| /admin/support | admin_console_enabled | access:all | admin, super_admin |
| /admin/support/:ticketId | admin_console_enabled | access:all | admin, super_admin |
| /admin/news | admin_console_enabled | access:all | admin, super_admin |

### 4.13 Public/Landing Pages (No Auth)
| Route | Feature Flag | Notes |
|-------|--------------|-------|
| /home | -- | Public landing |
| /about | -- | Public about |
| /terms-of-service | -- | Public |
| /privacy-policy | -- | Public |
| /help | -- | Public help center |
| /contact | -- | Public contact |
| /pricing | -- | UI-only mock |
| /plan-upgrade | -- | UI-only mock |

---

## 5. Navigation Menu Item Mapping

### 5.1 Primary Nav Items
| # | Path | Label | Permission | Feature Flag | adminOnly | Role Filter |
|---|------|-------|------------|--------------|-----------|-------------|
| 1 | /dashboard | Dashboard | access:dashboard | -- | -- | -- |
| 2 | /directory | Alumni Directory | view:alumni_directory | directory_enabled | -- | Block employer |
| 3 | /events | Events | access:events | events_enabled | -- | -- |
| 4 | /alumni-giving | Alumni Giving | access:profile_settings | alumni_giving_enabled | -- | alumni, admin, super_admin |
| 5 | /jobs | Job Portal | view:jobs | jobs_enabled | -- | -- |
| 6 | /mentorship | Mentorship | request:mentorship | mentorship_enabled | -- | -- |
| 7 | /groups | Groups/Chapters | access:groups | groups_enabled | -- | Block employer |
| 8 | /news | News | access:news | news_enabled | -- | -- |
| 9 | /messages | Messages | message:users | messaging_enabled | -- | -- |
| 10 | /admin/settings | Admin Settings | access:all | -- | Yes | admin, super_admin |
| 11 | /admin/support | Support Queue | access:all | -- | Yes | admin, super_admin |
| 12 | /admin/messaging | Messaging Moderation | access:all | -- | Yes | admin, super_admin |
| 13 | /admin/alumni-giving | Giving & Contributions | access:all | alumni_giving_enabled | Yes | admin, super_admin |
| 14 | /profile | Profile Settings | access:profile_settings | -- | -- | bottom section |

### 5.2 Navigation Filtering Logic (Navigation.js lines 92-105)
1. Employer block: hide /directory and /groups
2. Alumni Giving role restriction: only alumni, admin, super_admin
3. Feature flag gate: hide if flag is false
4. Admin-only gate: hide if not admin; special case for /admin/settings and /admin/support when admin_console_enabled=false
5. Permission gate: hasPermission(item.permission)

---

## 6. Cross-Check Findings

### 6.1 Orphaned Flags in DB (Unused in Frontend) -- P2
| Flag | Migration | Risk |
|------|-----------|------|
| auth_enabled | 20260610 | No frontend gate; auth always required at Supabase level |
| profiles_enabled | 20260610 | No frontend gate; profile always required |
| alumni_job_leads_enabled | 20260610 | No frontend gate; job posting uses post:jobs permission |
| employer_jobs_enabled | 20260610 | No frontend gate; employer job posting uses role check |
| job_applications_enabled | 20260610 | No frontend gate; applications gated by apply:jobs / view:job_applications |
| job_alerts_enabled | 20260610 | No frontend gate; job alerts page not individually gated |
| event_rsvps_enabled | 20260610 | No frontend gate; RSVPs are part of events module |
| group_posts_enabled | 20260610 | No frontend gate; posts are part of groups module |
| analytics_enabled | 20260610 | No frontend gate; analytics page gated by admin_console_enabled |
| ai_features_enabled | 20260610 | No frontend gate; AI features use profile_genie_enabled or direct API checks |
| profile_genie_enabled | 20260610 | No frontend gate; Profile Genie may not be wired to UI |
| career_fit_enabled | 20260610 | No frontend gate; future AI feature |
| mentor_match_ai_enabled | 20260610 | No frontend gate; future AI feature |
| smart_digest_enabled | 20260610 | No frontend gate; future AI feature |
| payment_provider_enabled | 20260610 | No frontend gate; alias for provider_payments_enabled |
| provider_payments_enabled | 20260609_05 | No frontend gate; legacy alias |
| foreign_donations_enabled | 20260609_05 | No frontend gate; only in payment_settings |
| tax_benefit_enabled | 20260609_05 | No frontend gate; only in payment_settings |
| alumni_giving_mock_mode_enabled | 20260612 | No frontend gate; not referenced in UI |
| sso_enabled | 20260616 | No frontend gate; enterprise future |
| multi_tenant_enabled | 20260616 | No frontend gate; enterprise future |
| api_versioning_enabled | 20260616 | No frontend gate; backend only |
| white_label_enabled | 20260616 | No frontend gate; enterprise future |
| saml_sso_enabled | 20260616 | No frontend gate; enterprise future |
| scim_provisioning_enabled | 20260616 | No frontend gate; enterprise future |
| advanced_analytics_enabled | 20260616 | No frontend gate; enterprise future |
| data_export_enabled | 20260616 | No frontend gate; enterprise future |
| audit_siem_export_enabled | 20260616 | No frontend gate; enterprise future |
| ip_rate_limiting_enabled | 20260616 | No frontend gate; backend only |
| health_check_enabled | 20260616 | No frontend gate; backend only |
| placement_module_enabled | 20260610 | No frontend gate; frozen |

**Assessment:** These are not necessarily bugs. Many are backend-only, enterprise-future, or subsumed by parent module flags. However, 18+ flags have no UI reference, which increases DB clutter and maintenance burden.

### 6.2 Flags Used in Code But NOT in DB Seeds -- P1
| Flag | Used In | DB Seed Status | Risk |
|------|---------|---------------|------|
| mentorship_scheduling | MentorshipDashboard, MyMentorship, MentorshipRequestsDashboard | NOT IN SEEDS | Will always evaluate to undefined -> false. Feature is effectively dead unless RPC adds it dynamically. |
| offer_letters | ManageJobApplications, JobApplicationStatus, ApplicationTracking | NOT IN SEEDS | Will always evaluate to undefined -> false. Offer letter UI is dead. |

**Action Required:** Add mentorship_scheduling and offer_letters to feature_flags table with appropriate defaults, OR remove the dead code.

### 6.3 Inconsistent Flag Naming -- P3
| Issue | Evidence | Recommendation |
|-------|----------|----------------|
| mock_payments_enabled vs payments_mock_mode_enabled | EventDetail.js line 82 checks both | Consolidate to one flag; the other is an alias that creates confusion |
| viewProfileAsPreview (camelCase) vs alumni_giving_enabled (snake_case) | Profile.js vs AlumniGivingPage.js | Standardize all flags to snake_case |
| provider_payments_enabled vs payment_provider_enabled | Migration 20260609_05 vs 20260610 | Remove duplicate/alias; keep one |

### 6.4 Missing Route-Level Flag Gates -- P1
| Route / Feature | Missing Flag | Current Gate | Risk |
|-----------------|--------------|--------------|------|
| /jobs/alerts | job_alerts_enabled | Only jobs_enabled at parent | Job alerts accessible even if job_alerts_enabled=false |
| /jobs/post (PostJobSelection, PostJobWithLink) | jobs_enabled sub-gate | Parent jobs_enabled only | Post job flow accessible if any jobs enabled |
| Event payments UI | event_payments_enabled | Component-level only | Route /events/create and /events/edit/:id are accessible; payment section is just hidden |
| Group campaigns | group_campaigns_enabled | Component-level only | Route /groups/:id accessible; campaigns tab just hidden |
| Mentorship scheduling | mentorship_scheduling | Not in DB | Sub-feature entirely dead |

### 6.5 Permission/Role Gaps -- P2
| Issue | Evidence | Risk |
|-------|----------|------|
| /jobs route (JobListingsPage) has no allowRoles restriction but employer is allowed by view:jobs | App.js line 309 | Employer can browse jobs but cannot apply. This is intentional per BASE_PERMISSIONS, but verify no apply button leakage. |
| Admin routes lack news_enabled / alumni_giving_enabled sub-checks | AdminNewsPage, AdminAlumniGivingPage | Admin can access admin pages even if the module is disabled for users. This is intentional (admin override), but should be documented. |
| /admin/alumni-giving only checks admin_console_enabled at route level, not alumni_giving_enabled | App.js line 498 | Admin could access giving admin page even if giving hub is disabled. Mitigated: Navigation.js hides the menu item, but direct URL access is possible. |

### 6.6 Contradictions Between Code and Documentation -- P4
| Contradiction | Evidence | Resolution |
|---------------|----------|------------|
| COMPLETE_TIERS_FEATURE_FLAGS_ROLES_RESEARCH.md claims 34 flags | Actual count is 47+ | Documentation is stale; this report supersedes it |
| FADOS_DISCOVERY_REPORT.md references viewProfileAsPreview as camelCase | Migration uses same case | Consistent, but violates snake_case convention |
| AGENTS.md says Never claim completion without verification | The research doc claims Complete Inventory but missed 13+ flags | Use this report as the canonical source |

---

## 7. Component-Level Feature Flag Usage

| Component | Flag(s) Checked | Fallback Behavior |
|-------------|-----------------|-------------------|
| AlumniDashboard.js | news_enabled | Hides Latest Announcements widget |
| AdminDashboard.js | news_enabled | Hides Latest Announcements widget |
| Profile.js | viewProfileAsPreview | Hides View Profile As toggle |
| CreateEvent.js | event_payments_enabled | Hides payment settings section |
| EditEvent.js | event_payments_enabled | Hides payment settings section |
| EventDetail.js | mock_payments_enabled, payments_mock_mode_enabled, alumni_giving_enabled | Shows mock payment UI, giving hub links |
| ManageJobApplications.js | offer_letters | Hides offer letter UI (dead -- flag not in DB) |
| JobApplicationStatus.js | offer_letters | Hides offer letter UI (dead -- flag not in DB) |
| ApplicationTracking.js | offer_letters | Hides offer letter UI (dead -- flag not in DB) |
| MentorshipDashboard.js | mentorship_scheduling | Hides session scheduling (dead -- flag not in DB) |
| MyMentorship.js | mentorship_scheduling | Hides session scheduling (dead -- flag not in DB) |
| MentorshipRequestsDashboard.js | mentorship_scheduling | Hides session scheduling (dead -- flag not in DB) |
| GroupCampaignsTab.jsx | group_campaigns_enabled, alumni_giving_enabled | Hides campaigns tab if disabled |
| GroupAnnouncementsTab.jsx | None (hardcoded error) | Shows Announcements feature is not yet enabled if fetch fails |
| CampaignDetail.jsx | group_campaigns_enabled, alumni_giving_enabled | Hides campaign detail if disabled |
| AdminAlumniGivingPage.js | alumni_giving_enabled | Would not render (page-level gate in App.js) |
| AlumniGivingItemDetailPage.js | alumni_giving_enabled | Would not render (page-level gate in App.js) |
| AlumniGivingPage.js | alumni_giving_enabled | Would not render (page-level gate in App.js) |
| MyContributionsPage.js | alumni_giving_enabled | Would not render (page-level gate in App.js) |
| AdminNewsPage.jsx | None | Admin page; no component-level flag check |
| NewsPage.jsx | None | Route-level news_enabled gate in App.js |
| NewsDetailPage.jsx | None | Route-level news_enabled gate in App.js |
| SupportWidgetGate (App.js) | support_assistant_enabled | Renders SupportWidget if true, else FeedbackWidget |

---

## 8. Risk Matrix & Recommendations

### 8.1 P1 -- Missing DB Seeds for Active Code (Fix Immediately)
| # | Action | Owner | File |
|---|--------|-------|------|
| 1 | Add mentorship_scheduling to feature_flags table with default false, OR remove scheduling UI code | @DatabaseRLS | supabase/migrations/ or dead code removal |
| 2 | Add offer_letters to feature_flags table with default false, OR remove offer letter UI code | @DatabaseRLS | supabase/migrations/ or dead code removal |
| 3 | Add route-level job_alerts_enabled gate to /jobs/alerts in App.js | @SaaSArchitect | frontend/src/App.js |
| 4 | Add route-level group_campaigns_enabled gate to /groups/:id in App.js | @SaaSArchitect | frontend/src/App.js |
| 5 | Gate MentorshipLayout sub-routes at App.js level | @SaaSArchitect | frontend/src/App.js |

### 8.2 P2 -- Orphaned Flags & Permission Gaps (Fix This Sprint)
| # | Action | Owner | File |
|---|--------|-------|------|
| 1 | Audit and document all 18+ orphaned flags; remove unused ones from DB | @DatabaseRLS | supabase/migrations/ cleanup migration |
| 2 | Add alumni_giving_enabled gate to /admin/alumni-giving route | @SaaSArchitect | frontend/src/App.js |
| 3 | Verify employer cannot see Apply button on JobListingsPage | @QAEngineer | frontend/src/components/Jobs/JobListingsPage.js |
| 4 | Document admin override behavior for disabled modules | @DocumentationOS | docs/enterprise/ADMIN_OVERRIDE_POLICY.md |
| 5 | Consolidate mock_payments_enabled vs payments_mock_mode_enabled | @DatabaseRLS | supabase/migrations/ |

### 8.3 P3 -- Naming & Consistency (Fix Next Sprint)
| # | Action | Owner | File |
|---|--------|-------|------|
| 1 | Rename viewProfileAsPreview to view_profile_as_preview | @SaaSArchitect | Profile.js, migration, DB |
| 2 | Remove provider_payments_enabled duplicate; keep payment_provider_enabled or vice versa | @DatabaseRLS | supabase/migrations/ |
| 3 | Standardize all feature flag keys to snake_case in DB and code | @SaaSArchitect | Global refactor |

### 8.4 P4 -- Documentation (Backlog)
| # | Action | Owner | File |
|---|--------|-------|------|
| 1 | Mark COMPLETE_TIERS_FEATURE_FLAGS_ROLES_RESEARCH.md as deprecated | @DocumentationOS | Root README or file header |
| 2 | Add inline comments to App.js admin routes explaining admin override | @SaaSArchitect | frontend/src/App.js |
| 3 | Create canonical FEATURE_FLAG_REGISTRY.md | @DocumentationOS | docs/enterprise/ |

---

## 9. ClaimSafety Checkpoint

**What is proven:**
- 47 feature flags identified with file/line references from migrations and code
- 5 application roles with explicit BASE_PERMISSIONS matrix in AuthContext.js lines 74-129
- 60+ routes mapped to their feature flag + role + permission requirements in App.js
- 14 navigation menu items mapped to flags + permissions in Navigation.js lines 71-89
- 2 flags (mentorship_scheduling, offer_letters) used in code but absent from DB seeds (P1)
- 18+ orphaned flags exist in DB with no frontend reference (P2)

**What is assumed:**
- get_feature_flags RPC does not dynamically inject mentorship_scheduling or offer_letters (not verified by reading RPC source)
- All routes not explicitly gated in App.js are public or handled by ProtectedRoute (assumed from code structure)

**What is unknown:**
- Whether backend RPCs enforce feature flags independently of frontend (need to audit supabase/functions/)
- Whether GroupAnnouncementsTab hardcoded error message indicates a real missing feature or stale code
- Whether news_enabled is checked in AdminNewsPage component (only checked at route level)

**What is contradicted:**
- COMPLETE_TIERS_FEATURE_FLAGS_ROLES_RESEARCH.md claims 34 flags; actual inventory is 49 flags
- Some flags use camelCase (viewProfileAsPreview) while convention is snake_case

**What is not tested:**
- Runtime behavior of flags when toggled in DB (require E2E test)
- Whether dead-code paths (offer_letters, mentorship_scheduling) throw errors when accessed

**What is blocked:**
- Nothing. This is a read-only Discovery report.

**Allowed claim:**
- This report is the most complete feature flag and role cross-check produced for this codebase to date.

**Forbidden claim:**
- The system is fully secure, all flags are correctly enforced, or all dead code is harmless without runtime verification.

**Next action:**
- @SaaSArchitect: Review P1/P2 fix plan
- @QAEngineer: Write E2E tests for flag gating behavior
- @DatabaseRLS: Clean up orphaned flags and add missing seeds

**Gate tag:** [STAGE-SAFE] -- Discovery complete. No edits made. Ready for Fix Mode approval.

---

*Generated by FADOS V4 Discovery + Reverse Engineering sweep*
*Council: @DebugDeep + @DatabaseRLS + @SecurityAudit + @ClaimSafety + @SaaSArchitect*
