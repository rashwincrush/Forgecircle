# Deep Gap Analysis: Alumni Tenant vs. Alumni Standalone

**Date:** 2026-06-08
**Analyst:** Devin
**Scope:** Features, modules, and sub-modules present in the Alumni Tenant platform (`/Users/ashwin/Desktop/AI Projects/Alumni Tenant`) that are **absent or underdeveloped** in the current Alumni Standalone repo.

---

## Executive Summary

The Alumni Tenant platform is a **multi-tenant SaaS** built to serve multiple institutions under a single platform. The Alumni Standalone is a **single-tenant deployment** of what appears to be a derivative/fork of the same codebase, stripped of the SaaS orchestration layer but enriched with AI features and extensive E2E testing infrastructure.

**Key insight:** The Standalone is essentially the Tenant platform with the multi-tenant shell removed, but with significant AI, testing, and job-portal enhancements added. The Tenant retains the SaaS business logic that the Standalone lacks.

---

## 1. Multi-Tenancy & SaaS Orchestration (COMPLETELY ABSENT in Standalone)

This is the defining architectural gap. The Standalone has zero multi-tenant capability.

### 1.1 Institution/Tenant Management
| Feature | Tenant | Standalone |
|---|---|---|
| Institution/Tenant Isolation | Full tenant-scoped data access | Single tenant only |
| Tenant Creation Wizard | `TenantSetupWizard.jsx` | Not present |
| Tenant Lifecycle (Create/Pause/Deactivate) | Full CRUD | Not present |
| Tenant Health Monitoring | `HealthDashboard.jsx`, SQL health checks | Not present |
| Tenant Data Export | `20260105_tenant_data_export.sql` | Not present |
| Tenant Configuration Management | Configurable per tenant | Global config only |
| Tenant Feature Flags | Per-tenant toggles | Global only |
| Cross-Tenant Admin Views | Product Owner can view all tenants | Not applicable |

### 1.2 Role Hierarchy (3-Layer vs Flat)
| Role | Tenant | Standalone |
|---|---|---|
| Product Owner | Platform super-admin | Replaced by `super_admin` |
| Institute Owner | Tenant-level owner | **ABSENT** |
| Portal Admin | Scoped to one institution | Flat `admin` role |
| Alumni | Graduate members | Same |
| Student | Current students | Same |
| Employer | Corporate partners | Same |
| Mentor | Mentorship provider | Same |

**Gap Detail:** The Standalone collapses the 3-tier admin hierarchy (Product Owner → Institute Owner → Portal Admin) into a flat 2-tier system (`super_admin` → `admin`). This means:
- No concept of an "Institute Owner" who manages their own tenant
- No portal-admin scoping by institution ID
- No cross-tenant visibility for a platform operator

### 1.3 Console Admin Pages (Product Owner Dashboard)
**Entirely missing from Standalone:**
- `ConsoleAdminDashboard.jsx`
- `ConsoleAdminTenants.jsx` (tenant listing)
- `ConsoleAdminTenantCreate.jsx` (create new tenant)
- `ConsoleAdminTenantManage.jsx` (manage specific tenant)
- `ConsoleAdminTenantSetup.jsx` (tenant onboarding)
- `ConsoleAdminTenantOwnersPage.jsx` (manage institute owners)
- `ConsoleAdminTenantAdminsPage.jsx` (manage portal admins)
- `ConsoleAdminAudits.jsx` (platform-wide audit logs)
- `ConsoleAdminSettings.jsx` (platform settings)
- `ConsoleAdminShell.jsx` (layout)

### 1.4 Institute Owner Dashboard
**Entirely missing from Standalone:**
- `InstituteOwnerDashboard.jsx`
- `InstituteOwnerUsers.jsx`
- `InstituteOwnerLegacyRedirect.jsx`
- `InstituteOwnerSettings.jsx`
- `InstituteOwnerOnboarding.jsx`
- `InstituteOwnerTenantGate.jsx`
- `InstituteOwnerShell.jsx` (layout)

### 1.5 Portal Admin Scoping
In Tenant, Portal Admin URLs include `:institutionId`:
- `/portal-admin/:institutionId/users`
- `/portal-admin/:institutionId/events/moderation`
- `/portal-admin/:institutionId/jobs/applications`

In Standalone, these are flat routes without institution scoping.

---

## 2. Feature Flags & Entitlement System (COMPLETELY ABSENT in Standalone)

The Tenant has a sophisticated feature-gating system; the Standalone has global on/off only.

### 2.1 Feature Kill Switches
- Platform-level kill switches (`feature_kill_switches` table)
- Institution-level feature overrides (`institution_feature_flags` table)
- Feature configuration stored as JSON
- Feature precedence logic: Kill Switch > Entitlements > Tenant Override

### 2.2 Supported Gated Features in Tenant
- `events`
- `jobs`
- `directory`
- `groups`
- `messages`
- `notifications`
- `mentorship`
- And more...

### 2.3 Standalone Gap
The Standalone has no `useInstitutionFeatures()` hook. Features are either globally enabled or hard-coded. There's no way to sell tiered plans where some tenants get jobs but not mentorship, for example.

---

## 3. News & Content Management (COMPLETELY ABSENT in Standalone)

### 3.1 News Module
| Sub-Feature | Tenant | Standalone |
|---|---|---|
| News Listing Page | `NewsPage.jsx` | **ABSENT** |
| News Creation (Admin) | `AdminNewsPage.jsx` | **ABSENT** |
| News Publishing | Yes | **ABSENT** |
| News Categories | Yes | **ABSENT** |
| News Search | Yes | **ABSENT** |
| News Archival | Yes | **ABSENT** |
| Featured News | Yes | **ABSENT** |

**Business Impact:** The Tenant can operate as a content portal for each institution. The Standalone cannot publish news articles, announcements, or editorial content.

---

## 4. TSA Onboarding (Tenant Self-Activation) (COMPLETELY ABSENT in Standalone)

The Tenant has a dedicated onboarding flow for new institutions. The Standalone has no equivalent.

### 4.1 TSA Onboarding Components
- `TsaOnboardingPage.jsx`
- `TsaOnboardingPortalAdmins.jsx`
- `TsaOnboardingShell.jsx`
- `StepDirectoryMinConfig.jsx`
- `StepLocaleSetup.jsx`
- `StepPortalAdmins.jsx`
- `StepGoLive.jsx`

**Business Impact:** This is a self-service onboarding funnel that allows new institutions to sign up, configure their portal, add admins, and go live without manual engineering intervention. The Standalone requires manual deployment per institution.

---

## 5. Advanced Messaging Features (Partially Missing in Standalone)

### 5.1 Messaging Comparison
| Feature | Tenant | Standalone |
|---|---|---|
| Direct Messages | Yes | Yes |
| Conversation List | Yes | Yes |
| Chat Window | Yes | Yes |
| Message Attachments | Yes | Yes |
| Connection-based gating | Yes | Yes |
| **Message Reactions** | **Yes** | **ABSENT** |
| **Message Editing** | **Yes** | **ABSENT** |
| **Message Deletion** | **Yes** | **ABSENT** |
| **Read Receipts** | **Yes** | **ABSENT** |
| **Typing Indicators** | **Yes** | **ABSENT** |
| **Message Search** | **Yes** | **Planned but not implemented** |

**Gap Detail:** The Standalone has a functional messaging system but lacks the polish features (reactions, edit/delete, read receipts, typing indicators) that the Tenant has.

---

## 6. Groups & Communities (Tenant Has More Sub-Features)

### 6.1 Group Feature Comparison
| Feature | Tenant | Standalone |
|---|---|---|
| Create Groups | Yes | Yes |
| Group Details | Yes | Yes |
| Group Membership | Yes | Yes |
| Group Posts | Yes | Yes |
| Comments on Posts | Yes | Yes |
| Group Invitations | Yes | Yes |
| Private/Alumni-Only Groups | Yes | Yes |
| **Group Polls** | **Yes** (`GroupPollsTab.js`) | **ABSENT** |
| **Poll Creation & Voting** | **Yes** | **ABSENT** |
| **Poll Results** | **Yes** | **ABSENT** |
| Group Resources/Documents | Yes | Yes |
| Group Archival | Yes | Yes |

---

## 7. Events (Tenant Has Additional Sub-Features)

### 7.1 Event Feature Comparison
| Feature | Tenant | Standalone |
|---|---|---|
| Create/Edit Events | Yes | Yes |
| Event Details | Yes | Yes |
| Event Listing | Yes | Yes |
| RSVP & Attendance | Yes | Yes |
| Event Approval | Yes | Yes |
| Event Feedback | Yes | Yes |
| **Event Calendar View** | **Yes** (`EventCalendar.js`) | **ABSENT** |
| **Event Priority Levels** | **Yes** (`PriorityStrip.js`) | **ABSENT** |
| **Hybrid Events** | **Yes** | **ABSENT** |
| **Event Registration Deadlines** | **Yes** | **ABSENT** |
| Waitlist Management | Yes | Yes |

---

## 8. Public Marketing Pages (Tenant Has More)

### 8.1 Public Page Comparison
| Page | Tenant | Standalone |
|---|---|---|
| Landing Page | Yes | Yes |
| **Pricing Page** | **Yes** (`PricingPage.js`) | **ABSENT** |
| **Plan Upgrade** | **Yes** (`PlanUpgradePage.jsx`) | **ABSENT** |
| **About Page** | **Yes** (`AboutPage.js`) | **ABSENT** |
| **Terms of Service** | **Yes** (`TermsOfService.js`) | **ABSENT** |
| **Privacy Policy** | **Yes** (`PrivacyPolicy.js`) | **ABSENT** |
| **Help Center** | **Yes** (`HelpCenter.js`) | **ABSENT** |
| **Contact Us** | **Yes** (`ContactUs.js`) | **ABSENT** |
| **Kill Switch Page** | **Yes** (`KillSwitchPage.jsx`) | **ABSENT** |

**Business Impact:** The Tenant can be marketed as a SaaS product with public-facing pages. The Standalone is missing the entire marketing/legal surface area.

---

## 9. RBAC & Permissions Depth (Tenant Deeper)

### 9.1 RBAC Comparison
| Feature | Tenant | Standalone |
|---|---|---|
| Role enum | 7 roles with hierarchy | 6 flat roles |
| `role_permissions` table | **Yes** | **ABSENT** |
| `user_permissions` overrides | **Yes** | **ABSENT** |
| Permission expiration | **Yes** | **ABSENT** |
| `can()` function | **Yes** | **ABSENT** |
| `is_institute_owner()` | **Yes** | **ABSENT** |
| `is_platform_super_admin()` | **Yes** | **ABSENT** |

---

## 10. Notification System (Tenant Has Batching)

| Feature | Tenant | Standalone |
|---|---|---|
| In-app notifications | Yes | Yes |
| Real-time notifications | Yes | Yes |
| Notification types | 20+ types | 7+ types |
| **Notification Batching** | **Yes** (`202604141600_notification_batching_system.sql`) | **ABSENT** |
| Mark as Read | Yes | Yes |
| Notification preferences | Yes | Yes |

---

## 11. Security & Session Management (Tenant Has More UI)

| Feature | Tenant | Standalone |
|---|---|---|
| Password change | Yes | Yes |
| 2FA | Yes | Yes |
| **Session Management UI** | **Yes** | **ABSENT** |
| **Login History** | **Yes** | **ABSENT** |
| **Device Management** | **Yes** | **ABSENT** |
| Security questions | Yes | Yes |
| Email change | Yes | Yes |

---

## 12. DevContainer & Local Dev Setup (Tenant Only)

The Tenant includes a `.devcontainer/` directory with:
- Docker container definitions
- Code Server configuration
- Playwright testing setup
- Supervisord configuration
- Python environment setup

The Standalone has no `.devcontainer/` setup.

---

## 13. Cross-Tenant Features (Tenant Only)

The Tenant has explicit support for cross-tenant operations:
- Cross-tenant job posting
- Cross-tenant event visibility
- Cross-tenant mentorship
- Cross-tenant messaging

This enables a platform-wide network effect. The Standalone is siloed by design.

---

## 14. Rate Limiting & Platform Governance (Tenant Only)

- Rate limiting system (`20260105_rate_limiting_system.sql`)
- Per-user rate limits
- Per-endpoint rate limits
- 429 error handling
- Rate limit reset logic

The Standalone has no rate limiting at the platform level.

---

## 15. Archived FastAPI Backend (Tenant Only)

The Tenant has an `archive/backend/` directory containing a FastAPI backend with:
- User registration endpoint
- Login endpoint
- Health check
- Groups router

This represents an earlier architectural iteration. The Standalone has no FastAPI backend artifact.

---

## What the Standalone Has That the Tenant Lacks

For completeness and strategic context, here are the major capabilities in the Standalone that are absent from the Tenant:

1. **AI Feature Suite:** Profile Genie, AI Job Post Assistant, Job Fit Scoring, Tone Rewrite, Graduation Transition Agent, Mentor Matching
2. **E2E Testing Infrastructure:** 50+ Playwright specs, page object models, golden datasets, lifecycle tests
3. **Email Infrastructure:** SMTP setup, SendGrid integration, Email Template Manager, Weekly Digest, Email Unsubscribe
4. **Advanced Job Features:** Job Alert Performance Stats, extensive offer letter flow, job state normalization
5. **Monitoring:** Sentry integration, Vercel Analytics, Vercel Speed Insights
6. **Security Questions:** Password reset via security questions
7. **Profile Sharing:** Share profile via link/social media
8. **Jitsi Meet Integration:** Video session link generation

---

## Strategic Assessment

### The Tenant is a SaaS Business Platform
It has:
- Multi-tenant architecture for selling to multiple institutions
- Feature flags for tiered pricing
- Self-service onboarding (TSA)
- Marketing/legal pages (Pricing, TOS, Privacy)
- Platform governance (rate limiting, health checks, cross-tenant features)
- Advanced messaging polish (reactions, read receipts, typing indicators)

### The Standalone is a Product-Enhanced Single Deployment
It has:
- All core alumni networking features (jobs, events, groups, mentorship, directory, messaging)
- Extensive AI integration
- Massive E2E test coverage
- More mature email infrastructure
- Advanced job portal features (fit scoring, tone rewrite, alert analytics)

### Recommendation
If the goal is to converge the two products, the Standalone should adopt:
1. The multi-tenant shell (Console Admin, Institute Owner, Portal Admin hierarchy)
2. The feature flag/entitlement system
3. The TSA onboarding flow
4. The news/content management module
5. The marketing/legal pages
6. The advanced messaging features (reactions, edit, delete, read receipts)
7. The group polls system

Conversely, the Tenant should adopt:
1. The AI feature suite from Standalone
2. The E2E testing infrastructure
3. The advanced email/notification system
4. The job alert performance analytics

---

*End of Report*
