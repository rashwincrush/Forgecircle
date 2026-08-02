# ForgeCircle Modular Packaging — Repository Inventory

Generated during discovery for modular packaging strategy.

## Executive Summary

The system is built on a feature-catalog-driven architecture with role-based access control (RBAC), tenant entitlements, and package-based feature distribution.

## 1. Modules/Features Inventory

### 1.1 Core Feature Areas (by Route)

**Dashboard System**
- Location: `apps/web/src/routes/`
- Components: `useDashboardRoutes`, `AlumniDashboardV3`, `AdminDashboardV3`, `PlacementDashboardV3`, `EmployerDashboardV3`, `StudentDashboardV3`, `SuperAdminDashboardV3`
- Role-specific dashboards for each user type

**Alumni Module**
- Routes: `useAlumniRoutes`
- Pages: `DirectoryPage`, `AlumniProfile`, `MentorshipLayout`, `MentorProfile`, `MentorshipInfo`, `AlumniGivingPage`, `AlumniGivingItemDetailPage`, `MyContributionsPage`, `RecurringSchedulesPage`, `GivingLeaderboardPage`

**Jobs Module**
- Routes: `useJobsRoutes`
- Pages: `JobListingsPage`, `JobDetails`, `PostJob`, `JobAlerts`, `SavedJobsPage`, `EditJob`, `MyJobPostings`, `ManageJobApplications`, `CandidatePipeline`, `JobApplicationStatus`

**Events Module**
- Routes: `useEventsRoutes`
- Pages: `EventsPage`, `CreateEvent`, `MyRegistrationsList`, `EmployerHostedEvents`, `EventModerationPanel`

**Groups Module**
- Routes: `useGroupsRoutes`
- Pages: `GroupsPage`, `GroupManage`

**Messaging Module**
- Routes: `useMessagingRoutes`
- Pages: `Messages`

**Placement Module**
- Routes: `usePlacementRoutes`
- Pages: `AdminCompaniesPage`, `AdminCompanyDetailPage`, `AdminCompanyEditPage`, `AdminCompanyCreatePage`, `AdminPlacementDrivesPage`, `AdminPlacementDriveCreatePage`, `AdminPlacementDriveDetailPage`, `AdminPlacementDriveEditPage`, `AdminPlacementDriveCreateJobPage`, `AdminPlacementDriveLinkJobsPage`, `AdminPlacementReportsPage`, `AdminReferralImpactPage`, `AdminPlacementAuditTrailPage`, `OutcomeEvidenceCenterPage`, `StudentPlacementProfileSection`, `StudentPlacementStatusSection`, `StudentPlacementDrivesSection`, `StudentPlacementDriveDetail`

**Profile Module**
- Routes: `useProfileRoutes`
- Pages: `Profile`, `ProfileCompletion`, `Security`, `ResumeProfileSettings`, `NotificationSettings`, `UpdatePassword`, `AlumniProfile`, `PrivacyCenter`, `PublicCompanyProfile`, `EditCompanyProfile`, `EmployerCompanyProfile`

**Support Module**
- Routes: `useSupportRoutes`
- Pages: `NotificationsPage`, `NewsPage`, `NewsDetailPage`, `PricingPage`, `PlanUpgradePage`, `SupportTicketForm`

### 1.2 Feature Manifests

Location: `apps/web/src/features/` — each feature has a manifest defining feature key, routes, permissions, dependencies, backend bindings, flags.

**Identified Features:**
1. `directory` - Alumni directory functionality
2. `jobs` - Job board and application management
3. `mentorship` - Mentorship program management
4. `events` - Event creation and management
5. `groups` - Community groups
6. `messaging` - User messaging system
7. `alumni_giving` - Donation and contribution management
8. `placement` - Placement cell management
9. `admin_console` - Administrative interface
10. `news` - News and announcements
11. `notifications` - Notification system
12. `support` - Support ticket system
13. `companies` - Company profile management
14. `outcome_evidence` - Placement outcome tracking
15. `profile` - User profile management
16. `privacy_center` - Privacy settings

## 2. User Roles & Permissions

### 2.1 Role Catalog

**Database Table:** `public.role_catalog`

Defined roles: `platform_owner`, `platform_admin`, `implementation_officer`, `tenant_admin`, `placement_officer`, `employer`, `mentor`, `alumni`, `student`, `viewer`.

### 2.2 Permission Catalog

**Database Table:** `public.permission_catalog`

Key permissions: `access:dashboard`, `view:alumni_directory`, `request:mentorship`, `view:jobs`, `post:jobs`, `access:events`, `events:create`, `access:groups`, `message:users`, `manage:company_profile`, `manage:company_crm`, `manage:placement_drives`, `view:placement_reports`, `access:profile_settings`, `access:news`, `access:all`.

### 2.3 Canonical Access Control

**RPC Functions:**
- `get_app_context` - canonical source of truth for roles and permissions
- `can_access_feature` - check feature access based on entitlements

## 3. Feature Flags, Entitlements & Packages

### 3.1 Database Schema

- `public.feature_catalog` - all features with metadata
- `public.package_features` - maps features to packages
- `public.packages` - sellable packages, pricing, billing cycles
- `public.tenant_entitlements` - tenant package/feature assignments

### 3.2 Package Management Functions

**Location:** `apps/web/src/utils/supabase.js`

- `getPackages()`, `getTenantEntitlements()`, `assignTenantEntitlement()`, `revokeTenantEntitlement()`, `updatePackageFeatureMapping()`, `removePackageFeatureMapping()`, `createPackage()`, `createPackageWithFeatures()`

### 3.3 Package Management UI

- `apps/web/src/components/admin/PackageManagementConsole.jsx`
- `apps/web/src/components/admin/PackageBuilder.jsx`

### 3.4 Feature Access Control

```javascript
const { data, error } = await supabase.rpc('can_access_feature', {
  p_feature_key: 'jobs',
  p_user_id: userId
});
```

## 4. Onboarding & Internationalization

### 4.1 Onboarding

- `public.onboarding_sessions`

### 4.2 Localization

- `apps/web/src/i18n/` with `en.json`, `hi.json`, `bn.json`, `ta.json`, `ar.json`
- Hook: `useTenantLocales`
- RPCs: `set_tenant_second_locale`, `set_user_preferred_locale`

## 5. Pricing & Payment Infrastructure

- `apps/web/src/pages/PricingPage.js`
- `apps/web/src/pages/PlanUpgradePage.jsx`
- `apps/web/src/hooks/usePayments.js`
- Tables: `event_payment_records`, `event_payment_settings`, `payment_rate_limits`, `payment_settings`, `alumni_giving_items`, `alumni_giving_contributions`, `alumni_giving_recurring_schedules`

## 6. Key Architectural Patterns

1. Feature-driven architecture: `feature_catalog` → `package_features` → `tenant_entitlements` → `can_access_feature`
2. RBAC: `role_catalog` + `permission_catalog` + `get_app_context`
3. Modular packages: composable feature collections with pricing and entitlements

## 7. Recommendations

### Strengths
- Feature catalog, RBAC, package mapping, i18n, payment foundation all exist.

### Enhancements
1. Feature dependency validation in manifests
2. Package versioning for upgrades
3. Entitlement expiration for trials
4. Usage analytics
5. A/B testing infrastructure

## 8. Key Files

- `apps/web/src/routes/` — all route definitions
- `apps/web/src/App.js` — main routing
- `apps/web/src/features/` — feature definitions
- `supabase/migrations/` — database migrations
- `apps/web/src/components/admin/PackageManagementConsole.jsx`
- `apps/web/src/components/admin/PackageBuilder.jsx`
- `apps/web/src/i18n/`
- `apps/web/src/hooks/useTenantLocales.js`
- `apps/web/src/pages/PricingPage.js`
- `apps/web/src/pages/PlanUpgradePage.jsx`
