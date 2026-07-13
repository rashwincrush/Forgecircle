# Phase A Discovery Report — Part 3: Entitlement System Map, Capability Map, Workflow/Dependency Map

**Evidence Source:** Subagent codebase scan (routes, feature gates, role checks, package/entitlement code, manifests, duplicates), SQL queries against control plane tables.

---

## 1. Existing Entitlement System Map

### 1.1 System Architecture (3-Tier)

The entitlement system has **three tiers** of feature access checking, all backed by database RPCs:

```
Tier 1: Global Feature Flags (feature_flags table)
  ↓ via get_feature_flags() RPC
Tier 2: Tenant Entitlements (tenant_entitlements + package_features)
  ↓ via get_entitled_features() RPC
Tier 3: Unified Access Check (can_access_feature RPC)
  ↓ combines flag + entitlement + role permission
```

**Resolution Order** (from `usePayments.js` lines 160-163):
1. `entitledFeatures[flag] === true` → enabled (entitlement wins)
2. `entitledFeatures[flag] === false` → disabled (entitlement wins)
3. Flag not in entitledFeatures → fall back to global `featureFlags`
4. Flag in neither → `false` (fail-closed)

### 1.2 Frontend Hooks

| Hook | File | Purpose | RPC |
|------|------|---------|-----|
| `useFeatureFlag(flagName)` | `hooks/useFeatureFlag.js` | Single flag check | `can_access_feature(p_feature_key, p_action)` with legacy fallback |
| `useFeatureFlagChecker()` | `hooks/useFeatureFlag.js` | Bulk checker for route gating | Same RPC, bulk mode |
| `useCanAccessFeature(featureKey, action)` | `hooks/useFeatureAccess.js` | Phase 6 single feature access check | `can_access_feature(feature_key, action)` |
| `useFeatureAccessChecker()` | `hooks/useFeatureAccess.js` | Phase 6 bulk checker | Same RPC, bulk mode |
| `useFeatureFlags()` | `hooks/usePayments.js` | Fetch global flags | `get_feature_flags()` |
| `useEntitledFeatures()` | `hooks/usePayments.js` | Fetch tenant entitlements | `get_entitled_features()` |
| `useJobTierAccess()` | `hooks/useJobTierAccess.js` | Job tier checks | Uses `useCanAccessFeature` |

### 1.3 Frontend Components

| Component | File | Route | Purpose |
|-----------|------|-------|---------|
| `FeatureGate` | `components/shared/FeatureGate.jsx` | — | Wrapper component for flag-based gating |
| `PackageManagementConsole` | `components/Admin/PackageManagementConsole.jsx` | `/admin/packages` | Package CRUD, feature mapping, tenant entitlements |
| `PackageBuilder` | `components/Admin/PackageBuilder.jsx` | `/admin/package-builder` | Form-based package builder (NOT drag-and-drop) |
| `TenantManagementPanel` | `components/Founder/TenantManagementPanel.jsx` | Founder Cockpit | Tenant CRUD, membership, entitlements display |
| `FeatureCoverageConsole` | — | `/admin/feature-coverage` | Feature coverage dashboard |

### 1.4 Route Guard Pattern

Every feature-gated route in `App.js` follows this pattern:
```jsx
<ProtectedRoute roles={[...]} permission="view:jobs">
  <FeatureGate flag="jobs_enabled">
    <Component />
  </FeatureGate>
</ProtectedRoute>
```

Or the shorthand:
```jsx
{isEnabled('jobs_enabled') && <Route ... />}
```

**100+ routes** are defined in `App.js` (lines 411-748), organized by module with consistent feature flag gating.

### 1.5 Role-Permission Matrix (from `feature_role_permissions` table)

| Feature | Role | Permission |
|---------|------|------------|
| directory_enabled | admin | view:alumni_directory |
| directory_enabled | alumni | view:alumni_directory |
| directory_enabled | student | view:alumni_directory |
| directory_enabled | super_admin | view:alumni_directory |
| jobs_enabled | admin | post:jobs, view:jobs |
| jobs_enabled | alumni | apply:jobs, post:jobs, view:jobs |
| jobs_enabled | student | apply:jobs, view:jobs |
| jobs_enabled | employer | manage:jobs, post:jobs, view:job_applications, view:jobs |
| jobs_enabled | placement_officer | post:jobs |
| jobs_enabled | super_admin | post:jobs, view:jobs |
| mentorship_enabled | admin | manage:mentorship |
| mentorship_enabled | alumni | request:mentorship |
| mentorship_enabled | student | request:mentorship |
| mentorship_enabled | super_admin | manage:mentorship |

**Key finding:** `messaging_enabled` and `notifications_enabled` have NO role-permission mappings in the table (they're stubs). Roles `employer` and `placement_officer` are missing from `directory_enabled` (may be intentional — employers don't browse alumni directory).

### 1.6 Duplicate Systems Check

**No duplicate feature flag systems found.** All `process.env` checks are legitimate configuration (Supabase URL, Sentry, Firebase, NODE_ENV for debug logging). No hardcoded feature booleans that bypass the flag system. The `is_admin_only_posts` checks in Groups are domain-specific business logic, not feature flags.

---

## 2. Capability Candidate Map

### 2.1 Registered Capabilities (in `feature_catalog`)

| Capability | Module | Status | Routes | RPCs | Tables |
|------------|--------|--------|--------|------|--------|
| Alumni Directory | directory | ready | 3 | 2 | 3 |
| Jobs & Opportunities | jobs | ready | 15 | 3 | 3 |
| Mentorship Program | mentorship | ready | 3 | 3 | 3 |
| Messaging | messaging | **stub** | 0 | 0 | 0 |
| Notifications | notifications | **stub** | 0 | 0 | 0 |

### 2.2 Unregistered Capabilities (have routes + flags but NO catalog entry)

| Capability | Flag | Routes | In feature_flags? | In feature_catalog? | Manifest? |
|------------|------|--------|-------------------|---------------------|-----------|
| Events | `events_enabled` | 8+ | YES (enabled) | NO | NO |
| Groups | `groups_enabled` | 2+ | YES (enabled) | NO | NO |
| Alumni Giving | `alumni_giving_enabled` | 5 | YES (enabled) | NO | NO |
| News | `news_enabled` | 2 | YES (enabled) | NO | NO |
| Placement | `placements_enabled` | 5+ | YES (enabled) | NO | NO |
| Admin Console | `admin_console_enabled` | 25+ | YES (enabled) | NO | NO |
| Support/Help | `support_assistant_enabled` | 4+ | YES (enabled) | NO | NO |
| Privacy Center | `privacy_center_enabled` | 1+ | YES (enabled) | NO | NO |
| Profile | `profiles_enabled` | 5+ | YES (enabled) | NO | NO |
| Outcome Evidence | `outcome_evidence_center_enabled` | 1+ | YES (enabled) | NO | NO |

**Key finding:** 10 major modules are operating entirely outside the Founder Control Plane. They have feature flags and route guards but are not registered in `feature_catalog`, have no manifests, no declared dependencies, and no role-permission mappings in the control plane. Their access control is handled entirely in frontend code (`ProtectedRoute` + `FeatureGate`).

### 2.3 Candidate Capsule Grouping (for Phase B packaging)

Based on route analysis and feature flag usage, the natural capsule groupings are:

**Core Capsules (registered):**
1. **Directory** — alumni search, profiles, bookmarks, connections
2. **Jobs** — job board, applications, alerts, employer posting, offers
3. **Mentorship** — mentor matching, requests, sessions, plans

**Stub Capsules (registered but incomplete):**
4. **Messaging** — DMs, group chat (stub in catalog, but fully implemented in code with 12 E2E tests)
5. **Notifications** — in-app and push (stub in catalog, but fully implemented with bell + settings)

**Unregistered Capsules (candidates for registration):**
6. **Events** — event creation, RSVP, feedback, payments, attendance
7. **Groups** — group creation, membership, posts, comments, polls, documents
8. **Alumni Giving** — donations, campaigns, recurring, leaderboard, receipts
9. **News** — news articles, comments
10. **Placement** — placement drives, referrals, outcomes, companies
11. **Admin Console** — worklist, analytics, users, activity logs, settings, invites, CSV, data tools
12. **Support** — help center, tickets, admin queue
13. **Privacy Center** — consent, data subject requests, breach workflow

**Cross-Cutting Capsules (infrastructure, not sellable):**
14. **Auth & Onboarding** — registration, login, profile completion, role assignment
15. **Profile Settings** — security, email change, notification preferences
16. **AI Features** — job post assistant, mentor match, profile genie, tone rewrite (currently disabled)

---

## 3. Workflow and Dependency Map

### 3.1 Declared Dependencies (from `feature_dependencies` table)

```
directory_enabled ← (requires) ← jobs_enabled
directory_enabled ← (requires) ← mentorship_enabled
messaging_enabled ← (recommends) ← mentorship_enabled
notifications_enabled ← (recommends) ← mentorship_enabled
```

### 3.2 Actual Dependencies (inferred from code + routes)

These dependencies exist in practice but are NOT declared in `feature_dependencies`:

| Feature | Actually Depends On | Evidence |
|---------|---------------------|----------|
| Events | Notifications | `send-event-reminders` edge function checks `notifications_enabled` |
| Events | Messaging (indirect) | Event broadcast uses email, not in-app messaging |
| Groups | Content Reports | `content_reports_enabled` flag gates report button in groups |
| Groups | Messaging | Group chat is a conversation type in `conversations` table |
| Jobs | Notifications | `send-job-notification` edge function checks `jobs_enabled` |
| Jobs | Directory | `jobs/:jobId/applicants/:id` routes to `AlumniProfile` |
| Mentorship | Notifications | `send-mentorship-notification` edge function checks `mentorship_enabled` |
| Mentorship | Directory | `/mentorship/mentor/:id` requires `view:alumni_directory` |
| Mentorship | Messaging | Mentor-mentee chat uses `conversations` table |
| Placement | Jobs | Placement drives link to jobs (`/admin/placement-drives/:id/link-jobs`) |
| Placement | Directory | Student placement portal shows alumni referrals |
| Alumni Giving | Notifications | Donation receipts sent via email |
| Admin Console | All modules | Admin dashboard shows widgets for all enabled features |
| Support | All modules | Support widget detects module from route context |

### 3.3 Workflow: Feature Access Resolution (Current)

```
User requests route (e.g., /jobs)
  → ProtectedRoute checks role + permission (view:jobs)
    → FeatureGate checks flag (jobs_enabled)
      → useFeatureFlag calls can_access_feature RPC
        → RPC checks:
          1. Is feature in tenant_entitlements for user's tenant?
          2. Is feature in package_features for user's package?
          3. Is global feature_flag enabled?
          4. Does user's role have permission in feature_role_permissions?
        → Returns boolean
      → If false: show FeatureUnavailable or redirect
      → If true: render component
```

### 3.4 Workflow: Package Assignment (Current)

```
Admin (super_admin) opens /admin/packages
  → PackageManagementConsole loads packages + package_features
  → Admin can:
    1. Create/edit package (name, price, tier, metadata)
    2. Map features to package (included vs add-on)
    3. Assign package to tenant (creates tenant_entitlements row)
  → All writes go through admin/service-role RLS
```

### 3.5 Workflow: View-As-Role (Current — Limited)

```
Super_admin opens /founder-cockpit
  → FounderCockpit shows TenantManagementPanel
  → founder-roleplay-swap edge function:
    1. Verifies super_admin JWT
    2. Checks ALLOWED_PERSONA_EMAILS (currently empty)
    3. Mints session for test persona
    4. Logs to admin_actions
  → admin_impersonation_sessions table tracks session
```

**Key finding:** The "view-as-role" workflow exists but is gated by `ALLOWED_PERSONA_EMAILS` which is currently empty. There is no UI for selecting a role to preview — it's persona-based (email allowlist), not role-based. The `viewProfileAsPreview` flag is enabled but appears to be for profile preview only, not full role impersonation.

### 3.6 Proposed vs Actual Workflow Delta

| Proposed | Actual | Delta |
|----------|--------|-------|
| Drag-and-drop package builder | Form-based PackageBuilder | UI enhancement needed |
| View-as-role for any role | Persona-based (email allowlist, empty) | Feature expansion needed |
| Consistent logic flows for selected features | 3-tier resolution (flag → entitlement → RPC) | Already consistent, needs completion |
| All modules in feature catalog | Only 5 of 15+ modules registered | Registration backlog |
| Full dependency graph | 4 declared, 14+ actual | Dependency declaration backlog |

---

*End of Part 3. Continue to Part 4: `04_edge_functions_tests_and_delta.md`*
