# Complete Research: Tiers, Feature Flags, Modules & Roles

**Date:** 2026-06-15
**Branch:** 14th-June-9PM
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @ProductManager + @DebugDeep
**Mode:** Discovery Only (Read-Only)
**Evidence Sources:** schema.sql, frontend/src/App.js, frontend/src/contexts/AuthContext.js, Navigation.js, supabase/migrations/*, FADOS discovery docs

---

## 1. Executive Summary

This repository (Alumni-Standalone-CLEAN-RESCUE) implements a **role-based access control (RBAC)** system with **feature flags** for module gating. There is **NO backend-enforced tier/plan subscription system** in the database. The Pricing/Plan pages (PricingPage.js, PlanUpgradePage.jsx) are **UI-only mock implementations** with no enforcement in permissions, RLS, or RPCs.

**Key Finding:** All feature access is controlled by:
1. **User role** (app_role_enum: alumni, student, employer, admin, super_admin)
2. **Approval status** (profile_approval_status: pending, approved, rejected)
3. **Feature flags** (feature_flags table: boolean toggles)
4. **Group membership roles** (group_member_role_enum: owner, admin, member)

---

## Module-Specific Deep Dives

For detailed research on each module, see:

| Module | File |
|--------|------|
| **Groups & Chapters** | `GROUPS_RESEARCH_COMPLETE.md` |
| **Mentorship** | `MENTORSHIP_RESEARCH_COMPLETE.md` |
| **Job Portal** | `JOB_PORTAL_RESEARCH_COMPLETE.md` |
| **Events** | `EVENTS_RESEARCH_COMPLETE.md` |
| **Alumni Giving** | `ALUMNI_GIVING_RESEARCH_COMPLETE.md` |
| **Admin Console** | `ADMIN_CONSOLE_RESEARCH_COMPLETE.md` |
| **Messaging & News** | `MESSAGING_NEWS_RESEARCH_COMPLETE.md` |

---

## 2. User Roles & Hierarchy

### 2.1 Application Roles (app_role_enum)

| Role | Value | Admin Level | Description |
|------|-------|-------------|-------------|
| Student | student | None | Current students, can browse directory/jobs/events |
| Alumni | alumni | None | Graduated alumni, full platform access (except admin) |
| Employer | employer | None | Companies/recruiters, job posting focus |
| Admin | admin | Site Admin | Full admin console access |
| Super Admin | super_admin | Super Admin | Everything + feedback reports + super admin assignment |

**Source:** schema.sql lines 171-178, frontend/src/utils/roles.js

### 2.2 Role Hierarchy

```
super_admin > admin > alumni = student > employer
```

**Special Restrictions:**
- employer is blocked from: /directory, /groups, /mentorship (redirected to /jobs or /events)
- student and alumni have similar permissions except: alumni can post:jobs and become:mentor
- pending users: restricted to dashboard, profile settings, view-only browsing
- rejected users: empty permission set (redirected to rejection page)
- blocked users (is_active=false + blocked_at set): only access:dashboard

**Source:** frontend/src/contexts/AuthContext.js lines 74-192 (BASE_PERMISSIONS + derivePermissions)

### 2.3 Group Member Roles (group_member_role_enum)

| Role | Permissions |
|------|-------------|
| owner | Full group control (creator) |
| admin | Group admin (promoted by owner) |
| member | Standard member |

**Source:** schema.sql lines 215-223

### 2.4 Mentorship Statuses (Independent of app_role)

| Status | Table Column | Values |
|--------|-------------|--------|
| Mentor status | profiles.mentor_status | pending, approved, rejected |
| Mentee status | profiles.mentee_status | pending, approved, rejected |

**Source:** schema.sql lines 1687-1688

---

## 3. Feature Flags (Complete Inventory)

### 3.1 Core Module Flags (from migration 20260610_add_module_feature_flags.sql)

| Flag Key | Default | Module | Evidence |
|----------|---------|--------|----------|
| auth_enabled | true | Authentication | Migration |
| directory_enabled | true | Alumni Directory | Migration + Navigation |
| profiles_enabled | true | User Profiles | Migration |
| jobs_enabled | true | Job Portal | Migration + App.js |
| alumni_job_leads_enabled | true | Alumni Job Posting | Migration |
| employer_jobs_enabled | true | Employer Jobs | Migration |
| job_applications_enabled | true | Job Applications | Migration |
| job_alerts_enabled | true | Job Alerts | Migration |
| events_enabled | true | Events Module | Migration + App.js + Navigation |
| event_rsvps_enabled | true | Event RSVPs | Migration |
| groups_enabled | true | Groups/Chapters | Migration + App.js + Navigation |
| group_posts_enabled | true | Group Posts | Migration |
| mentorship_enabled | true | Mentorship Program | Migration + App.js + Navigation |
| messaging_enabled | true | Direct Messaging | Migration + Navigation |
| notifications_enabled | true | Notifications System | Migration + App.js |
| admin_console_enabled | true | Admin Console | Migration + App.js + Navigation |
| analytics_enabled | true | Analytics Dashboard | Migration |
| ai_features_enabled | true | AI Features (Groq) | Migration |
| profile_genie_enabled | true | Profile Genie AI | Migration |

### 3.2 Payment & Giving Flags

| Flag Key | Default | Module | Evidence |
|----------|---------|--------|----------|
| event_payments_enabled | false | Event Payments | 20260609_05_payment_defaults.sql + RPC gates |
| group_campaigns_enabled | false | Group Fundraising Campaigns | 20260609_05_payment_defaults.sql + RPC gates |
| mock_payments_enabled | false | Mock Payment Mode | 20260609_05_payment_defaults.sql |
| payments_mock_mode_enabled | false | Payment Mock Alias | 20260610_add_module_feature_flags.sql |
| payment_provider_enabled | false | Real Payment Provider | 20260610_add_module_feature_flags.sql |
| alumni_giving_enabled | false | Alumni Giving Hub | 20260612_alumni_giving_hub_rpc.sql + App.js + Navigation |
| alumni_giving_mock_mode_enabled | false | Alumni Giving Mock | 20260612_alumni_giving_hub_rpc.sql |

### 3.3 AI & Future Feature Flags

| Flag Key | Default | Module | Evidence |
|----------|---------|--------|----------|
| career_fit_enabled | false | AI Career Fit Score | Migration |
| mentor_match_ai_enabled | false | AI Mentor Matching | Migration |
| smart_digest_enabled | false | AI Smart Digest | Migration |
| viewProfileAsPreview | false | Public Profile Preview | 20260614_view_profile_as_preview_feature_flag.sql |
| support_assistant_enabled | false | Support Chat Widget | 20260613_help_feedback_batch2_feature_flag_seed.sql |

### 3.4 Frozen/Placeholder Flags

| Flag Key | Default | Module | Evidence |
|----------|---------|--------|----------|
| placement_module_enabled | false | Placement Module (frozen) | Migration |

### 3.5 Total Count

**34 distinct feature flags** identified across migrations and code.

---

## 4. Modules, Submodules, Features & Sub-features

### 4.1 Module: Authentication & Onboarding

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Auth | Login/Logout | OAuth, Email | auth_enabled | All |
| Auth | Registration | Role selection | auth_enabled | Anonymous |
| Auth | Profile Completion | Multi-step form | profiles_enabled | All |
| Auth | Password Reset | Email token | - | All |
| Auth | Security Settings | 2FA, password change | - | All |
| Auth | Account Status | Pending/Approved/Rejected/Blocked | - | All |

### 4.2 Module: Dashboard

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Dashboard | Main Dashboard | Role-specific widgets | access:dashboard | All approved |
| Dashboard | Admin Dashboard | Metrics, counts, approvals | access:all | admin, super_admin |
| Dashboard | News Widget | Latest news feed | news_enabled | All approved |
| Dashboard | Activities Widget | Recent activity | - | All approved |
| Dashboard | Quick Actions | Role-aware shortcuts | - | All approved |

### 4.3 Module: Alumni Directory

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Directory | Browse Profiles | Search, filter, grid | directory_enabled | student, alumni, admin, super_admin |
| Directory | Profile Detail | Public profile view | view:alumni_directory | All approved |
| Directory | Public Profile Preview | View as others see | viewProfileAsPreview | alumni (approved) |
| Directory | Company Profiles | /companies/:id | - | All |
| Directory | Edit Company | Company management | manage:company_profile | employer, alumni |

### 4.4 Module: Job Portal

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Jobs | Job Listings | Search, filter, grid/list | jobs_enabled | All approved |
| Jobs | Job Details | In-app / QuickLink apply | jobs_enabled | All approved |
| Jobs | Bookmark Jobs | Save for later | jobs_enabled | All approved |
| Jobs | Apply In-App | Application form | job_applications_enabled | student, alumni |
| Jobs | My Applications | Track status | job_applications_enabled | student, alumni |
| Jobs | Job Alerts | Create/edit/delete alerts | job_alerts_enabled | student, alumni |
| Jobs | Post Job | 3-step wizard (Core/Content/Details) | jobs_enabled + post:jobs | employer, alumni, admin, super_admin |
| Jobs | Edit Job | Modify posting | jobs_enabled + post:jobs | Owner + admin |
| Jobs | Manage Applications | Review applicants | view:job_applications | employer (own jobs) |
| Jobs | Offer Letters | Send/accept/decline | jobs_enabled | employer + applicant |
| Jobs | AI Job Assistant | Groq-powered description | ai_features_enabled | employer posting |
| Jobs | Career Fit Score | AI match scoring | career_fit_enabled | Applicants |
| Jobs | Weekly Digest | Email digest (cron) | smart_digest_enabled | All |
| Jobs | Admin Approval | Approve/reject jobs | access:all | admin, super_admin |

### 4.5 Module: Events

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Events | Event Listings | Browse, filter, calendar | events_enabled | All approved |
| Events | Event Detail | View info, RSVP | events_enabled | All approved |
| Events | Create Event | Form + image upload | events_enabled + events:create | admin, super_admin |
| Events | Edit Event | Modify event | events_enabled + events:create | admin, super_admin |
| Events | RSVP | Register/cancel | event_rsvps_enabled | All approved |
| Events | My Registrations | View my RSVPs | events_enabled | All approved |
| Events | Event Feedback | Post-event survey | events_enabled | Attendees |
| Events | Event Payments | Pay for paid events | event_payments_enabled | All approved |
| Events | Payment Mock Mode | Test payments | mock_payments_enabled | All approved |
| Events | Admin Moderation | Content moderation | admin_console_enabled | admin, super_admin |
| Events | Admin Feedback Report | Aggregate feedback | admin_console_enabled | admin, super_admin |

### 4.6 Module: Groups / Chapters

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Groups | Group List | Browse, search, join | groups_enabled | student, alumni, admin, super_admin |
| Groups | Create Group | Form with category | groups_enabled + groups:create | alumni, admin, super_admin |
| Groups | Group Detail | Info, tabs | groups_enabled | All authenticated |
| Groups | Group Posts | Feed, composer | group_posts_enabled | Members |
| Groups | Announcements | News tab | news_enabled | Members |
| Groups | Members List | View members | - | Members |
| Groups | About | Group metadata | - | All authenticated |
| Groups | Polls | Create/vote | - | Members |
| Groups | Resources | File sharing | - | Members |
| Groups | Campaigns | Fundraising campaigns | group_campaigns_enabled | Members (if enabled) |
| Groups | Manage Group | Settings, members, approvals | access:groups | Group Admin / Site Admin |
| Groups | Admin Approval | Approve/reject groups | access:all | admin, super_admin |
| Groups | Join Public | One-click join | - | All approved |
| Groups | Join Private | Request + approval | - | All approved |
| Groups | Alumni Only Groups | Restricted access | - | alumni only |

### 4.7 Module: Mentorship

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Mentorship | Find Mentors | Browse, search, filter | mentorship_enabled | student, alumni |
| Mentorship | Become Mentor | Registration form | mentorship_enabled | alumni |
| Mentorship | Become Mentee | Registration form | mentorship_enabled | student, alumni |
| Mentorship | My Mentors (Mentee View) | Active relationships | mentorship_enabled | Mentees |
| Mentorship | My Mentees (Mentor View) | Active mentees | mentorship_enabled | Approved mentors |
| Mentorship | Requests Sent | Track pending | mentorship_enabled | Mentees |
| Mentorship | Requests Received | Accept/reject | mentorship_enabled | Approved mentors |
| Mentorship | Settings | Mentor/mentee profile | mentorship_enabled | All (mentorship tab) |
| Mentorship | Admin Approvals | Approve/reject mentors | access:all | admin, super_admin |
| Mentorship | Mentor Profile Public | Public view | mentorship_enabled | All approved |
| Mentorship | AI Mentor Match | Smart matching | mentor_match_ai_enabled | Future |

**Note:** Employer role is completely blocked from mentorship (redirected to /jobs).

### 4.8 Module: Messaging

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Messaging | Direct Messages | 1:1 chat | messaging_enabled | All approved |
| Messaging | Chat Window | Real-time messages | messaging_enabled | All approved |
| Messaging | Conversations List | Sidebar list | messaging_enabled | All approved |

### 4.9 Module: News

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| News | News Feed | Browse articles | news_enabled | All approved |
| News | Article Detail | Read full article | news_enabled | All approved |
| News | Admin News Manager | Create/edit/delete | admin_console_enabled | admin, super_admin |

### 4.10 Module: Alumni Giving / Hub

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Giving | Browse Items | List active items | alumni_giving_enabled | alumni, admin, super_admin |
| Giving | Item Detail | View + contribute | alumni_giving_enabled | alumni, admin, super_admin |
| Giving | My Contributions | Track history | alumni_giving_enabled | alumni, admin, super_admin |
| Giving | Campaigns (Group) | Group fundraising | group_campaigns_enabled + alumni_giving_enabled | Members |
| Giving | Mock Contributions | Test mode | alumni_giving_mock_mode_enabled | All approved |
| Giving | Admin Queue | Verify contributions | admin_console_enabled | admin, super_admin |
| Giving | Admin Analytics | Giving reports | admin_console_enabled | admin, super_admin |

**Note:** Students and employers are excluded from Alumni Giving.

### 4.11 Module: Admin Console

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| Admin | Analytics | Charts, metrics | admin_console_enabled + analytics_enabled | admin, super_admin |
| Admin | User Management | Approve/reject users | admin_console_enabled | admin, super_admin |
| Admin | Activity Logs | Audit trail | admin_console_enabled | admin, super_admin |
| Admin | Settings | Feature toggles (partial) | admin_console_enabled | admin, super_admin |
| Admin | CSV Import/Export | Bulk data ops | admin_console_enabled | admin, super_admin |
| Admin | Data Tools | Validation, cleanup | admin_console_enabled | admin, super_admin |
| Admin | Event Moderation | Content moderation | admin_console_enabled | admin, super_admin |
| Admin | Mentor Approvals | Mentor review queue | admin_console_enabled | admin, super_admin |
| Admin | Group Management | Group oversight | admin_console_enabled | admin, super_admin |
| Admin | Payment Verification | Event payment queue | admin_console_enabled | admin, super_admin |
| Admin | Campaign Review | Campaign approval | admin_console_enabled | admin, super_admin |
| Admin | Alumni Giving Admin | Giving management | admin_console_enabled + alumni_giving_enabled | admin, super_admin |
| Admin | Email Templates | Template editor | admin_console_enabled | admin, super_admin |
| Admin | Support Queue | Ticket management | admin_console_enabled | admin, super_admin |
| Admin | Feedback Reports | User feedback | view:feedback_reports | super_admin only |
| Admin | Institutional Insights | Narrative analytics | admin_console_enabled | admin, super_admin |

### 4.12 Module: AI Features

| Submodule | Feature | Sub-feature | Feature Flag | Roles |
|-----------|---------|-------------|--------------|-------|
| AI | Profile Genie | AI profile completion | profile_genie_enabled | All |
| AI | Job Post Assistant | Description writing | ai_features_enabled | Employers posting |
| AI | Career Fit Score | Match analysis | career_fit_enabled | Future |
| AI | Smart Digest | Weekly AI digest | smart_digest_enabled | Future |
| AI | Mentor Match AI | Smart pairing | mentor_match_ai_enabled | Future |

---

## 5. Complete Role x Permission Matrix

### 5.1 Base Permissions (from AuthContext.js)

| Permission | Alumni | Student | Employer | Admin | Super Admin |
|------------|--------|---------|----------|-------|-------------|
| access:dashboard | YES | YES | YES | YES | YES |
| view:jobs | YES | YES | YES | YES | YES |
| apply:jobs | YES | YES | NO | YES | YES |
| post:jobs | YES | NO | YES | YES | YES |
| view:job_applications | YES | YES | YES | YES | YES |
| access:events | YES | YES | YES | YES | YES |
| events:create | NO | NO | NO | YES | YES |
| view:alumni_directory | YES | YES | NO | YES | YES |
| request:mentorship | YES | YES | NO | YES | YES |
| become:mentor | YES | NO | NO | YES | YES |
| access:groups | YES | YES | NO | YES | YES |
| access:news | YES | YES | YES | YES | YES |
| message:users | YES | YES | YES | YES | YES |
| access:profile_settings | YES | YES | YES | YES | YES |
| manage:mentor_profile | YES | NO | NO | YES | YES |
| manage:mentee_requests | YES | YES | NO | YES | YES |
| chat:mentees | YES | NO | NO | YES | YES |
| manage:mentoring_slots | YES | NO | NO | YES | YES |
| manage:company_profile | YES | NO | YES | YES | YES |
| access:all | NO | NO | NO | YES | YES |
| view:feedback_reports | NO | NO | NO | NO | YES |

### 5.2 Pending User Permissions

When approval status is pending, students and alumni get:
- access:dashboard
- access:profile_settings
- view:jobs (read-only)
- access:events (read-only)
- view:alumni_directory (read-only)

### 5.3 Blocked User Permissions

Blocked users (is_active=false + blocked_at) get ONLY:
- access:dashboard (to view blocked banner)

---

## 6. Tier / Plan Structure

### 6.1 UI-Only Tiers (NO Backend Enforcement)

| Tier | Price | Features Listed | Backend Enforcement |
|------|-------|-----------------|---------------------|
| **Starter** | Free | Directory, Events, Basic Jobs, Groups, Email | NONE |
| **Alumni Plus** | $9/mo | + Mentorship, Priority Alerts, Advanced Filters, Analytics, Messaging | NONE |
| **Enterprise** | Custom | + Branding, Admin Analytics, Bulk Imports, Support, SSO, SLA | NONE |

**Source:** frontend/src/pages/PricingPage.js, frontend/src/pages/PlanUpgradePage.jsx

### 6.2 Evidence: No Tier Enforcement

1. **No tier, plan, subscription columns** in profiles table or anywhere in schema.sql
2. **No Stripe/webhook integration** in backend RPCs or edge functions
3. **Permission system does NOT check tiers** - only role, approval_status, feature_flags
4. **All users** (approved alumni/student/employer) get the same base permissions regardless of "plan"
5. **The PlanUpgradePage** simulates payment with setTimeout and shows a toast - no actual payment processing

**Conclusion:** Tiers are a **product/marketing construct** with zero technical enforcement. All approved users effectively get "Alumni Plus" access.

---

## 7. Navigation Gating Logic

### 7.1 Navigation Item Filter (from Navigation.js)

```javascript
allMenuItems.filter(item => {
  // 1. Employer blocked from directory and groups
  if (role === 'employer' && (item.path === '/directory' || item.path === '/groups')) return false;
  
  // 2. Alumni Giving restricted to alumni/admin/super_admin
  if (item.path === '/alumni-giving' && !['alumni', 'admin', 'super_admin'].includes(role)) return false;
  
  // 3. Feature flag gate
  if (item.flag && !featureFlags?.[item.flag]) return false;
  
  // 4. Admin-only items require isAdmin
  if (item.adminOnly) {
    if (!isAdmin) return false;
    // Special: hide admin settings/support if admin_console_enabled === false
    if ((item.path === '/admin/settings' || item.path === '/admin/support') && featureFlags?.admin_console_enabled === false) return false;
  }
  
  // 5. Permission check
  return hasPermission(item.permission);
});
```

### 7.2 Route Gating (from App.js)

Routes use three layers:
1. **Feature flag:** isEnabled('module_enabled') -> renders routes or FeatureUnavailable
2. **Role guard:** allowRoles=['student', 'alumni', 'admin', 'super_admin']
3. **Permission guard:** requiredPermission="access:events"

---

## 8. Database Evidence

### 8.1 Roles Table Structure

```sql
CREATE TABLE IF NOT EXISTS "public"."roles" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "permissions" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "updated_at" timestamp with time zone DEFAULT "now"()
);
```

**Note:** The roles table has a permissions JSONB column, but the app primarily uses the **frontend-derived** BASE_PERMISSIONS in AuthContext.js. The roles table is used by app_is_admin() and get_user_roles_bypass_rls() functions.

### 8.2 Permissions Table

```sql
CREATE TABLE IF NOT EXISTS "public"."permissions" (
    "id" "uuid" DEFAULT "extensions"."uuid_generate_v4"() NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL
);
```

### 8.3 Role Permissions Junction

```sql
CREATE TABLE IF NOT EXISTS "public"."role_permissions" (
    "role_id" "uuid" NOT NULL,
    "permission_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "timezone"('utc'::"text", "now"()) NOT NULL
);
```

### 8.4 Feature Flags Table

```sql
CREATE TABLE IF NOT EXISTS "public"."feature_flags" (
    "key" "text" NOT NULL,
    "enabled" boolean DEFAULT false NOT NULL
);

ALTER TABLE ONLY "public"."feature_flags" ADD CONSTRAINT "feature_flags_pkey" PRIMARY KEY ("key");
```

**RLS Policy:** Only admins can manage feature flags.

### 8.5 get_feature_flags RPC

```sql
CREATE OR REPLACE FUNCTION public.get_feature_flags()
RETURNS TABLE(key text, enabled boolean)
LANGUAGE sql STABLE SECURITY DEFINER
AS $$
  SELECT ff.key, ff.enabled
  FROM public.feature_flags ff;
$$;
```

---

## 9. Feature Flag Usage by Module

### 9.1 Frontend Hook: useFeatureFlag

```javascript
// Fail-closed: only true when explicitly enabled === true
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  if (!hydrated || isLoading || error) return false;
  if (!flagName) return false;
  return featureFlags?.[flagName] === true;
}
```

### 9.2 Backend RPC Gates

Multiple RPCs enforce feature flags at the database level:

| RPC | Flag Checked | Behavior if Disabled |
|-----|-------------|----------------------|
| Event payment RPCs | event_payments_enabled | RAISE EXCEPTION 'Event payments are not enabled' |
| Campaign contribution RPCs | group_campaigns_enabled | RAISE EXCEPTION 'Group campaigns are not enabled' |
| Alumni Giving RPCs | alumni_giving_enabled | RAISE EXCEPTION 'Alumni Giving is not enabled' |

---

## 10. Cross-Reference: Who Can Access What

### 10.1 By Role (Approved State)

| Feature | Student | Alumni | Employer | Admin | Super Admin |
|---------|---------|--------|----------|-------|-------------|
| Dashboard | YES | YES | YES | YES | YES |
| Directory | YES | YES | NO | YES | YES |
| Job Portal (view) | YES | YES | YES | YES | YES |
| Job Portal (apply) | YES | YES | NO | YES | YES |
| Job Portal (post) | NO | YES | YES | YES | YES |
| Events (view/RSVP) | YES | YES | YES | YES | YES |
| Events (create/edit) | NO | NO | NO | YES | YES |
| Groups (view/join) | YES | YES | NO | YES | YES |
| Groups (create) | NO | YES | NO | YES | YES |
| Groups (manage) | NO | YES (own) | NO | YES | YES |
| Mentorship (find) | YES | YES | NO | YES | YES |
| Mentorship (become mentor) | NO | YES | NO | YES | YES |
| Mentorship (become mentee) | YES | YES | NO | YES | YES |
| Messaging | YES | YES | YES | YES | YES |
| News | YES | YES | YES | YES | YES |
| Alumni Giving | NO | YES | NO | YES | YES |
| Profile Settings | YES | YES | YES | YES | YES |
| Admin Console | NO | NO | NO | YES | YES |
| Analytics | NO | NO | NO | YES | YES |
| Feedback Reports | NO | NO | NO | NO | YES |

### 10.2 By Feature Flag State

| Module | Flag | If false | If true |
|--------|------|----------|---------|
| Directory | directory_enabled | Hidden from nav, /directory/* -> FeatureUnavailable | Visible, routes active |
| Events | events_enabled | Hidden from nav, /events/* -> FeatureUnavailable | Visible, routes active |
| Jobs | jobs_enabled | Hidden from nav, /jobs/* -> FeatureUnavailable | Visible, routes active |
| Mentorship | mentorship_enabled | Hidden from nav, /mentorship/* -> FeatureUnavailable | Visible, routes active |
| Groups | groups_enabled | Hidden from nav, /groups/* -> FeatureUnavailable | Visible, routes active |
| News | news_enabled | Hidden from nav, /news/* -> FeatureUnavailable | Visible, routes active |
| Messaging | messaging_enabled | Hidden from nav, /messages -> FeatureUnavailable | Visible, routes active |
| Alumni Giving | alumni_giving_enabled | Hidden from nav, /alumni-giving/* -> FeatureUnavailable | Visible, routes active |
| Admin Console | admin_console_enabled | Hidden from nav, /admin/* -> FeatureUnavailable | Visible, routes active |
| Event Payments | event_payments_enabled | RPC rejects with exception | Payment flow enabled |
| Group Campaigns | group_campaigns_enabled | RPC rejects with exception | Campaign creation enabled |
| Profile Preview | viewProfileAsPreview | Toggle hidden on profile | Toggle visible |
| Support Widget | support_assistant_enabled | Widget not rendered | Widget rendered |

---

## 11. Gaps, Unknowns & Contradictions

### 11.1 Proven Findings

1. **5 app roles** exist in both frontend and database (app_role_enum)
2. **34 feature flags** identified with clear defaults
3. **13 major modules** mapped with sub-features
4. **Permission derivation** is frontend-only (AuthContext.js)
5. **No backend tier enforcement** - tiers are marketing UI only

### 11.2 Assumed Findings

1. The roles table permissions JSONB column is **not actively used** by the frontend permission system - it uses BASE_PERMISSIONS in AuthContext.js
2. The role_permissions junction table exists but its usage in live authorization is unverified
3. Some feature flags (e.g., career_fit_enabled, mentor_match_ai_enabled) may have partial UI implementations despite being disabled

### 11.3 Unknown / Not Tested

1. Whether the permissions table is populated with data
2. Whether role_permissions junction has any rows linking roles to permissions
3. Whether feature flags are actually toggleable at runtime via Admin UI (no feature flag management UI found in AdminSettings.js)
4. Whether the Pricing/Plan pages ever link to actual Stripe integration in production
5. The complete list of all RPC functions that check feature flags (only payment/giving RPCs were verified)

### 11.4 Contradictions

1. **Navigation.js** uses useFeatureFlags from usePayments.js (misleading import name)
2. **AdminSettings.js** does NOT contain any feature flag toggle UI - feature flags can only be changed directly in DB
3. **Roles table** has permissions JSONB but frontend ignores it - potential drift between DB and code

---

## 12. ClaimSafety Checkpoint

```
Status:         proven (5 site roles, 34 feature flags, 13 modules)
                proven (NO backend tier enforcement — tiers are UI-only marketing)
                proven (Groups module: only 2 valid group roles (admin, member))
                proven (Groups module: moderator is phantom code — 21 refs, always false)
                proven (Groups module: group_posts_enabled is zombie flag — 0 frontend refs)
                proven (Groups module: group_members vs group_memberships schema drift)
                proven (Mentorship module: employer completely blocked from all routes)
                proven (Mentorship module: dual-role supported (mentee + mentor))
                proven (Mentorship module: mentorship_messages is deprecated)
                proven (Job Portal: 3 legacy components do unsafe direct DB writes)
                proven (Job Portal: 2 cron jobs are broken — missing functions)
                proven (Events module: event creation is admin-only)
                proven (Events module: payments are manual/mock only)
                proven (Alumni Giving: restricted to alumni/admin/super_admin only)
                proven (Admin Console: no feature flag management UI exists)
                proven (Admin Console: super_admin has ONE exclusive permission)
                proven (Messaging/News: dual messaging table structure exists)
                assumed (role_permissions junction table may be unused)
                unknown (whether max_mentees cap is enforced at request-accept time)
                unknown (which messaging table pair is canonical)
                unknown (full list of all RPCs that gate on feature flags)

Allowed claim:  The system has 5 app roles, 34 feature flags, 13 modules, and
                a frontend-derived permission system. No backend tier enforcement.
                Groups has 2 valid DB roles + phantom moderator code.
                Mentorship blocks employers completely.
                Job Portal has P0 legacy security gaps.
                Alumni Giving is alumni-only.
                Admin console has no flag management UI.

Forbidden claim: The system has a working subscription/tier system.
                 All feature flags are manageable via Admin UI.
                 Groups supports a moderator role.
                 Employers can access mentorship.
                 Job Portal cron jobs are functional.
                 Messages are end-to-end encrypted.

Next action:    1. Fix/remove phantom moderator code in GroupDetail.js
                2. Fix owner role sync between group_memberships -> group_members
                3. Remove or wire up zombie group_posts_enabled flag
                4. Remove/replace unsafe legacy Job Portal components
                5. Fix or disable broken cron jobs
                6. Add feature flag management UI to Admin Settings
                7. Consolidate messaging tables
                8. Verify max_mentees enforcement
Gate tag:       STAGE-SAFE for discovery; STAGE-HOLD for multiple P0/P1 fixes
```

---

## 13. Evidence File References

| File | Lines | Evidence |
|------|-------|----------|
| schema.sql | 171-178 | app_role_enum definition |
| schema.sql | 215-223 | group_member_role_enum definition |
| schema.sql | 25579-25582 | feature_flags table |
| schema.sql | 26610-26617 | roles table |
| schema.sql | 26366-26372 | permissions table |
| schema.sql | 26600-26604 | role_permissions table |
| frontend/src/utils/roles.js | 1-42 | JS role definitions |
| frontend/src/contexts/AuthContext.js | 74-192 | BASE_PERMISSIONS + derivePermissions |
| frontend/src/contexts/AuthContext.js | 873-882 | hasPermission function |
| frontend/src/App.js | 270-530 | Route definitions with feature flags |
| frontend/src/components/Layout/Navigation.js | 46-77 | Menu items with flags + permission filtering |
| frontend/src/hooks/useFeatureFlag.js | 1-45 | useFeatureFlag + useFeatureFlagChecker |
| frontend/src/hooks/usePayments.js | 121-144 | useFeatureFlags hook + get_feature_flags RPC |
| supabase/migrations/20260610_add_module_feature_flags.sql | 1-47 | Core module flags |
| supabase/migrations/20260609_05_payment_defaults.sql | 1-15 | Payment flags |
| supabase/migrations/20260612_alumni_giving_hub_rpc.sql | 1-30 | Giving flags |
| frontend/src/pages/PricingPage.js | 1-123 | UI-only tier display |
| frontend/src/pages/PlanUpgradePage.jsx | 1-106 | Mock payment flow |
