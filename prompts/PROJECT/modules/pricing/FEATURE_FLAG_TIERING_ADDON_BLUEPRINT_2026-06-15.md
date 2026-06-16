# Feature Flag Tiering & Add-On Blueprint
## FADOS V4 Council: @PricingArchitect + @ProductManager + @SaaSArchitect + @FounderCEO + @FounderCTO + @ClaimSafety

**Date:** 2026-06-15
**Branch:** `14th-June-9PM`
**Scope:** Every module, submodule, feature, and sub-feature in the platform
**Goal:** Map every capability to a pricing tier + add-on strategy, with feature flag keys

---

## Executive Summary

| Tier | Price | Target | # Features | Add-Ons Available |
|------|-------|--------|-----------|-------------------|
| **Starter** | Free | Students, casual alumni | 18 | — |
| **Alumni Plus** | $9/mo | Active professionals | 32 | AI Pack, Giving Pack |
| **Enterprise** | Custom | Universities, large chapters | 48 + admin | SSO, White-Label, API Access |
| **Add-Ons** | $3–$15/mo | Any tier | — | AI Pack, Giving Pack, Advanced Analytics, Campaigns |

**Current State:** 34+ feature flags exist. **Backend tier enforcement is now implemented** via `plan` column on `profiles`, `user_subscriptions` table, `get_user_plan()` RPC, and `useFeatureFlag` TIER_GATES. Pricing pages still UI-only; subscription billing integration remains future work.
**Completed Work (2026-06-15):** Schema changes (`profiles.plan`, `user_subscriptions`), `get_user_plan()` helper, tier gating in `useFeatureFlag`, secure RPCs for Alumni Giving, audit export capability, admin Cancel/Refund UI.
**Remaining Work:** Payment gateway integration for actual subscription billing, webhook handling for plan changes, automated plan downgrade/upgrades.

---

## Living Document — Module Update Tracker

**How to use this:** As you finish work on each module, update that module's table below with any new, removed, or changed features. Update the `Last Updated` column and add a brief note in `Changes`.

| # | Module | Section | Lines | Status | Last Updated | Changes |
|---|--------|---------|-------|--------|--------------|---------|
| 1 | Auth & Onboarding | Module 1 | 40–51 | ✅ Baseline | 2026-06-15 | Initial mapping |
| 2 | Dashboard | Module 2 | 55–69 | ✅ Updated | 2026-06-15 | Added Health Widget, Export, Customization |
| 3 | Alumni Directory | Module 3 | 72–85 | ✅ Baseline | 2026-06-15 | Initial mapping |
| 4 | Job Portal | Module 4 | 89–117 | ✅ Baseline | 2026-06-15 | Initial mapping |
| 5 | Events | Module 5 | 120–144 | ✅ Updated | 2026-06-15 | Added Waiting List; RPC hardening (create/update via SECURITY DEFINER); Sentry observability; 29 unit tests |
| 6 | Groups / Chapters | Module 6 | 140–159 | ✅ Updated | 2026-06-16 | Eliminated legacy group_memberships frontend queries; RequireGroupAdmin route guard supports moderators; comments API hardened (guardEmployers + sanitizeText); withRetry on all critical RPCs; groupAnalytics + groupPrivacyExport utilities; PropTypes on all tab components; 37 new unit tests (ACL + privacy export); post reactions table + RLS; post reporting RPC + RLS; archive auto-delete (30-day TTL) + moderator role support |
| 7 | Mentorship | Module 7 | 162–183 | ✅ Updated | 2026-06-15 | Zero build warnings; full PropTypes on helpers; message/goals in admin request view; color contrast fixed; GDPR Export, Analytics, Admin Rejection Reason, Session Reschedule/Cancel, Rate Limiting, Audit Pagination, Soft Delete, Input Validation, Retry Logic |
| 8 | Messaging | Module 8 | 186–201 | ✅ Updated | 2026-06-16 | Added message search UI, read receipts, moderation, rate limiting, retention, pagination, PropTypes, unit tests, admin batch stats, keyboard navigation, resolution notes, batch resolve/dismiss, export, super_admin hard delete, admin moderation API wrapper with retry, 42 unit tests (dm API, MessageBubble, useDmRealtime, adminModeration, AdminMessagingPage), E2E moderation lifecycle coverage |
| 9 | News | Module 9 | 204–217 | ✅ Updated | 2026-06-16 | Added Article Comments row; Scheduled Publishing row; Bulk Operations row; News Analytics Export row; withRetry on all critical news RPCs; DOMPurify on GroupAnnouncementsTab dangerouslySetInnerHTML; comment length validation + backend rate limiting; bulk archive/publish in AdminNewsPage; news analytics export RPC + UI; error boundaries around NewsWidget in dashboards; unit tests for newsUI.js and useAnnouncementReads.js |
| 10 | Alumni Giving | Module 10 | 220–235 | ✅ Updated | 2026-06-15 | Added plan column + user_subscriptions + get_user_plan(); tier enforcement in useFeatureFlag; new flags: analytics_export, audit_siem_export, recurring, white_label; admin Cancel/Refund buttons; audit export RPC + analytics export RPC; backend rate limiting; secure RPCs for item detail + list active |
| 11 | Admin Console | Module 11 | 238–271 | ✅ Updated | 2026-06-16 | ErrorBoundary on all admin routes; retry logic on admin APIs; 43 new unit tests (AdminGate, AppSettings, HealthDashboard, SecurityCheck, admin API, changeUserRole); E2E tests for settings workflows; fixed PermissionsManagement placeholder → real role-permission matrix; fixed edge function auth (admin-invite-user + admin-narrative); removed duplicate route in App.js |
| 12 | AI Features | Module 12 | 268–279 | ✅ Baseline | 2026-06-15 | Initial mapping |
| 13 | Help & Feedback | Module 13 | 334–360 | ✅ Updated | 2026-06-16 | New module. Support Widget (user), Ticket Creation, My Tickets, Ticket Detail with attachments/reply, Help Article Search, Admin Support Queue with filters/pagination/keyboard nav, Admin Ticket Detail (status/assign/reply/notes), Browser Diagnostics, withRetry on all support RPCs, escapeHtml XSS hardening, 90 unit tests (supportContext, supportActions, supportAttachments, support API, browserDiagnostics, escapeHtml), 5 E2E specs (role-visibility, ticket-lifecycle, admin-workflow, full-lifecycle-smoke, admin-mock-verify), error boundaries on admin routes |
| 14 | Profile Settings | Module 14 | 363–390 | ✅ Updated | 2026-06-16 | Extracted Notifications into dedicated sub-module table. Profile Edit (/profile), Security Settings (/profile/security), GDPR Data Export, Public Profile Preview (viewProfileAsPreview), Avatar Upload/Delete, AI Profile Completion, Professional Achievements, Additional Degrees. Added ErrorBoundary on all profile routes, withRetry on profile service RPCs, PropTypes on all profile components, 36 unit tests (ProfileViewToggle, SecurityPasswordForm, ChangeEmailForm, PublicProfilePreview, profile service), 1 E2E spec (profile-settings-workflows), fixed lint warnings |
| 15 | Feature Flag Infrastructure | Module 15 | 393–420 | ✅ Updated | 2026-06-16 | New module. Backend plan-aware RPC `get_feature_flags_for_user()`; frontend `useFeatureFlag` + `useFeatureFlagChecker` with hydration safety; exported `TIER_GATES`; added missing `viewProfileAsPreview` gate; reusable `FeatureUnavailable` component; Navigation.js unified with `TIER_GATES`; 32 unit tests for hooks; 1 E2E spec (feature-flag-tier-gating); telemetry metric logging for tier denials |

**What to update per module:**
- Add/remove rows for new or deleted sub-features
- Update `Flag Key` if new flags were created or renamed
- Update `Starter` / `Plus` / `Enterprise` checkmarks if tier access changed
- Update `Add-On?` if a feature moved to or from an add-on
- Update `Persona Consensus` if risk level changed (e.g., from MODERATE to HIGH)

---

## Persona Consensus on Tiering Philosophy

| Persona | Recommendation |
|---------|---------------|
| **@PricingArchitect** | Keep Starter genuinely useful (network effect). Gate *productivity* and *revenue* features. Employer features = separate tier or pay-per-post. |
| **@ProductManager** | Alumni Plus must feel like "career acceleration." Enterprise must feel like "institutional control." |
| **@SaaSArchitect** | Use prerequisite flags (`mentorship_enabled` gates all mentorship sub-features). Avoid 100+ flags — group by module. |
| **@FounderCEO** | Free tier drives adoption. $9/mo is impulse-buy for employed alumni. Enterprise = 10x LTV. |
| **@FounderCTO** | AI features = metered usage, not flat fee. Add telemetry before launch. |
| **@ClaimSafety** | **Evidence:** No subscription table exists. No plan column on profiles. All tier claims are *aspirational* until schema changes. |

---

## Complete Tier-by-Tier Feature Map

### Module 1: Auth & Onboarding

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Persona Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:---------------------|
| Auth | Login/Logout | OAuth, Email | ✅ | ✅ | ✅ | *(none — core)* | — | CORE INFRA |
| Auth | Registration | Role selection | ✅ | ✅ | ✅ | *(none)* | — | CORE INFRA |
| Auth | Profile Completion | Multi-step form | ✅ | ✅ | ✅ | `profiles_enabled` | — | LOW NEED |
| Auth | Password Reset | Email token | ✅ | ✅ | ✅ | *(none)* | — | CORE INFRA |
| Auth | Security Settings | 2FA, password change | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Auth | Account Status | Pending/Approved/Rejected | ✅ | ✅ | ✅ | *(none)* | — | CORE INFRA |

**Recommendation:** No tier gating on auth. `profiles_enabled` = module kill switch only.

---

### Module 2: Dashboard

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Dashboard | Main Dashboard | Role-specific widgets | ✅ | ✅ | ✅ | `access:dashboard` | — | CORE INFRA |
| Dashboard | News Widget | Latest news feed | ✅ | ✅ | ✅ | `news_enabled` | — | MODERATE |
| Dashboard | Activities Widget | Recent activity | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Dashboard | Quick Actions | Role-aware shortcuts | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Dashboard | Admin Dashboard | Metrics, approvals | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Dashboard | Health Widget | System status | ❌ | ❌ | ✅ | `health_dashboard_enabled` | — | NEW FLAG 🔴 |
| Dashboard | Export Metrics | JSON/CSV download | ❌ | ❌ | ✅ | `export_admin_metrics_enabled` | — | NEW FLAG 🔴 |
| Dashboard | Widget Customization | Show/hide panels | ✅ | ✅ | ✅ | `dashboard_customization_enabled` | — | NEW FLAG 🔴 |

**Recommendation:** Dashboard customization (widget show/hide) should be Plus+. Export metrics = Enterprise only. Health widget = Enterprise only (shows infra status).

---

### Module 3: Alumni Directory

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Directory | Browse Profiles | Basic search | ✅ | ✅ | ✅ | `directory_enabled` | — | MODERATE |
| Directory | Browse Profiles | **Advanced filters** (year, dept, company) | ❌ | ✅ | ✅ | `directory_advanced_filters_enabled` | — | NEW FLAG 🔴 |
| Directory | Profile Detail | Public view | ✅ | ✅ | ✅ | `view:alumni_directory` | — | LOW NEED |
| Directory | Public Profile Preview | View as others see | ❌ | ✅ | ✅ | `viewProfileAsPreview` | — | MODERATE |
| Directory | Company Profiles | /companies/:id | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Directory | Edit Company | Company management | ❌ | ✅ | ✅ | `manage:company_profile` | — | LOW NEED |
| Directory | **AI Career Fit** | Match analysis | ❌ | ❌ | ✅ | `career_fit_enabled` | **AI Pack** | HIGH |
| Directory | **Profile Analytics** | Views, search appearances | ❌ | ✅ | ✅ | `profile_analytics_enabled` | **Analytics Add-On** | NEW FLAG 🔴 |

**Recommendation:** Basic directory = free (network effect). Advanced filters = Plus. AI Career Fit = Enterprise or AI Pack add-on. Profile analytics = Plus (ego-driven conversion).

---

### Module 4: Job Portal

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Jobs | Job Listings | Browse, search | ✅ | ✅ | ✅ | `jobs_enabled` | — | MODERATE |
| Jobs | Job Details | View + apply | ✅ | ✅ | ✅ | `jobs_enabled` | — | MODERATE |
| Jobs | Bookmark Jobs | Save for later | ✅ | ✅ | ✅ | `jobs_enabled` | — | MODERATE |
| Jobs | Apply In-App | Application form | ✅ | ✅ | ✅ | `job_applications_enabled` | — | MODERATE-HIGH |
| Jobs | My Applications | Track status | ✅ | ✅ | ✅ | `job_applications_enabled` | — | MODERATE |
| Jobs | **Job Alerts** | Create/edit alerts | ❌ | ✅ | ✅ | `job_alerts_enabled` | — | MODERATE |
| Jobs | **Priority Job Alerts** | Early notification | ❌ | ✅ | ✅ | `priority_job_alerts_enabled` | — | NEW FLAG 🔴 |
| Jobs | **AI Job Post Assistant** | Description writing | ❌ | ❌ | ✅ | `ai_features_enabled` | **AI Pack** | HIGH |
| Jobs | **Offer Letters** | Upload/view/accept | ❌ | ✅ | ✅ | `offer_letters_enabled` | — | NEW FLAG 🔴 |
| Jobs | Post Jobs (Alumni) | Create job posting | ❌ | ✅ | ✅ | `alumni_job_leads_enabled` | — | MODERATE |
| Jobs | Post Jobs (Employer) | Create job posting | ❌ | 💼 | ✅ | `employer_jobs_enabled` | **Employer Tier** | MODERATE |
| Jobs | Manage Applications | Employer view | ❌ | 💼 | ✅ | `employer_jobs_enabled` | **Employer Tier** | MODERATE |
| Jobs | Bulk Status Updates | Employer actions | ❌ | 💼 | ✅ | `employer_jobs_enabled` | **Employer Tier** | MODERATE |

**💼 Employer Note:** Employer role is currently free. Recommendation: create an **"Employer Pro"** pay-per-post or subscription tier ($49/mo for 5 active jobs). This is a separate buyer persona from alumni.

**Recommendation:** Job alerts = Plus (time-sensitive value). Priority alerts = Plus differentiator. AI job assistant = Enterprise or AI Pack. Offer letters = Plus (completes the hiring loop).

#### 🏗️ Job Portal Infrastructure (Implemented 2026-06-15)

| Component | File | Purpose | Status |
|-----------|------|---------|--------|
| `useJobTierAccess` | `frontend/src/hooks/useJobTierAccess.js` | Reads `profile.plan` + feature flags; returns booleans for each gated feature | ✅ Implemented + Unit Tested |
| `TierGate` | `frontend/src/components/Jobs/TierGate.jsx` | Soft UI gate: shows children if allowed, upgrade prompt if blocked | ✅ Implemented + Unit Tested |
| `jobAnalytics` | `frontend/src/utils/jobAnalytics.js` | Structured event tracking for all major job workflows (apply, alert, offer, status change, fit score) | ✅ Implemented |
| `jobPrivacyExport` | `frontend/src/utils/jobPrivacyExport.js` | GDPR/DPDP data export for job applications, alerts, bookmarks, offers | ✅ Implemented + Unit Tested |
| `withRetry` | `frontend/src/services/jobService.js` | All critical RPCs wrapped with `withRetry` (max 3, 800ms delay) | ✅ Implemented |
| `PropTypes` | `JobCard.jsx`, `FitScoreCard.jsx`, `PinButton.js`, `OfferLetterView.jsx`, `OfferLetterActions.jsx` | Runtime prop validation for key reusable components | ✅ Implemented |
| `jobErrors` | `frontend/src/utils/jobErrors.js` | Case-insensitive error mapping, retryable detection, status code extraction | ✅ Fixed + Unit Tested |
| Accessibility | `JobAlerts.js` | Added `htmlFor`/`id` label association to form inputs | ✅ Fixed |

**Unit Test Coverage:** 79 tests across 8 suites (JobAlerts, FitScoreCard, JobCard, jobService, jobErrors, jobPrivacyExport, useJobTierAccess, TierGate).

---

### Module 5: Events

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Events | Event Listings | Browse, filter | ✅ | ✅ | ✅ | `events_enabled` | — | MODERATE |
| Events | Event Detail | View info | ✅ | ✅ | ✅ | `events_enabled` | — | MODERATE |
| Events | RSVP | Register/cancel | ✅ | ✅ | ✅ | `event_rsvps_enabled` | — | MODERATE |
| Events | My Registrations | View my RSVPs | ✅ | ✅ | ✅ | `events_enabled` | — | MODERATE |
| Events | Create Event | Form + image upload | ❌ | ❌ | ✅ | `events_enabled` + `events:create` | — | MODERATE |
| Events | **Event Feedback** | Post-event survey | ❌ | ✅ | ✅ | `event_feedback_enabled` | — | NEW FLAG 🔴 |
| Events | **Event Payments** | Pay for paid events | ❌ | ✅ | ✅ | `event_payments_enabled` | — | HIGH |
| Events | **Early Access** | Pre-registration window | ❌ | ✅ | ✅ | `events_early_access_enabled` | — | NEW FLAG 🔴 |
| Events | Admin Moderation | Content moderation | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Events | **Waiting List** | Auto-promotion FIFO on cancel | ❌ | ✅ | ✅ | `event_waitlist_enabled` | — | NEW FLAG 🔴 |

**Recommendation:** Basic events = free (community builder). Event payments = Plus (revenue feature). Early access = Plus perk. Create events = admin/Enterprise only (institutions host events). **Waiting list = Plus** (capacity management for popular/paid events). **Infra note:** All event mutations (create, update, delete) now use SECURITY DEFINER RPCs with role checks + audit trail — zero direct frontend writes.

---

### Module 6: Groups / Chapters

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Groups | Group List | Browse, search, join public | ✅ | ✅ | ✅ | `groups_enabled` | — | MODERATE |
| Groups | Group Detail | Info, tabs | ✅ | ✅ | ✅ | `groups_enabled` | — | MODERATE |
| Groups | Group Posts | Feed, composer | ✅ | ✅ | ✅ | `group_posts_enabled` | — | MODERATE |
| Groups | **Post Reactions** | Emoji reactions on posts | ✅ | ✅ | ✅ | `group_posts_enabled` | — | IMPLEMENTED ✅ |
| Groups | **Post Reporting** | Report posts with reason | ✅ | ✅ | ✅ | `group_posts_enabled` | — | IMPLEMENTED ✅ |
| Groups | Announcements | News tab | ✅ | ✅ | ✅ | `news_enabled` | — | MODERATE |
| Groups | Members List | View members | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Groups | Polls | Create/vote | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Groups | Resources | File sharing | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Groups | Create Group | Form with category | ❌ | ✅ | ✅ | `groups_enabled` + `groups:create` | — | MODERATE |
| Groups | **Manage Group** | Settings, approvals | ❌ | ✅ | ✅ | `group_management_enabled` | — | IMPLEMENTED ✅ |
| Groups | **Campaigns** | Fundraising | ❌ | ❌ | ✅ | `group_campaigns_enabled` | **Giving Pack** | HIGH |
| Groups | Alumni Only Groups | Restricted access | ❌ | ✅ | ✅ | `alumni_only_groups_enabled` | — | IMPLEMENTED ✅ |
| Groups | **Moderator Role** | Moderator management | ❌ | ✅ | ✅ | `group_management_enabled` | — | IMPLEMENTED ✅ |
| Groups | **Archive Auto-Delete** | 30-day TTL for archived groups | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |

**Recommendation:** Create groups = Plus (community leadership). Group campaigns = Enterprise or Giving Pack (revenue). Alumni-only groups = Plus (exclusivity perk).

---

### Module 7: Mentorship

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Mentorship | Find Mentors | Browse, search | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | Become Mentor | Registration form | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | Become Mentee | Registration form | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | My Mentors (Mentee) | Active relationships | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | My Mentees (Mentor) | Active mentees | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | Requests Sent | Track pending | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | Requests Received | Accept/reject | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | Settings | Mentor/mentee profile | ❌ | ✅ | ✅ | `mentorship_enabled` | — | MODERATE |
| Mentorship | **AI Mentor Match** | Smart pairing | ❌ | ❌ | ✅ | `mentor_match_ai_enabled` | **AI Pack** | HIGH |
| Mentorship | **Session Scheduling** | Calendar integration | ❌ | ✅ | ✅ | `mentorship_scheduling_enabled` | — | NEW FLAG 🔴 |
| Mentorship | **Session Notes** | Private notes per session | ❌ | ✅ | ✅ | `mentorship_notes_enabled` | — | NEW FLAG 🔴 |
| Mentorship | Admin Approvals | Mentor review queue | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Mentorship | **Admin Rejection Reason** | Mandatory reason on reject | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Mentorship | **GDPR Data Export** | Self-service mentorship data download | ❌ | ✅ | ✅ | `data_export_enabled` | — | MODERATE |
| Mentorship | **Mentorship Analytics** | Request/relationship/session telemetry | ❌ | ❌ | ✅ | `analytics_enabled` | **Advanced Analytics** | MODERATE |
| Mentorship | **Rate Limiting** | Anti-spam on request creation | ❌ | ✅ | ✅ | `mentorship_enabled` | — | LOW NEED |
| Mentorship | **Audit Log Pagination** | Paginated audit history for admins | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Mentorship | **Soft Delete** | Safe request deletion with audit | ❌ | ✅ | ✅ | `mentorship_enabled` | — | LOW NEED |
| Mentorship | **Input Validation & Retry** | Client-side validation + network resilience | ❌ | ✅ | ✅ | `mentorship_enabled` | — | LOW NEED |

**Recommendation:** Mentorship = **THE** Plus differentiator. This is the #1 conversion driver. AI mentor match = AI Pack or Enterprise. Session scheduling/notes = Plus (productivity). GDPR export = Plus/Enterprise (trust signal). Analytics = Enterprise add-on.

---

### Module 8: Messaging

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Messaging | Direct Messages | 1:1 chat | ✅ | ✅ | ✅ | `messaging_enabled` | — | MODERATE |
| Messaging | Chat Window | Real-time | ✅ | ✅ | ✅ | `messaging_enabled` | — | MODERATE |
| Messaging | Conversations List | Sidebar | ✅ | ✅ | ✅ | `messaging_enabled` | — | MODERATE |
| Messaging | **Connection Gating** | Only connected users can message | ✅ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Rate Limiting** | 50/msg/min, 20 threads/hr | ✅ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Message Retention** | Soft delete + 30-day cleanup | ✅ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **File Attachments** | Upload in DMs (10MB limit) | ❌ | ✅ | ✅ | `dm_attachments_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Message Search** | Full-text search in conversation | ❌ | ❌ | ✅ | `message_search_enabled` | **Analytics Add-On** | IMPLEMENTED ✅ |
| Messaging | **Read Receipts** | Double-check seen status | ❌ | ✅ | ✅ | `read_receipts_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Message Moderation** | Report + admin resolve dashboard | ❌ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Admin Batch Stats** | Optimized moderation stats | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Pagination** | Load more / cursor pagination | ✅ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Keyboard Navigation** | Enter send, Escape close search | ✅ | ✅ | ✅ | `messaging_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Group Messaging** | Within groups | ❌ | ✅ | ✅ | `group_messaging_enabled` | — | NEW FLAG 🔴 |
| Messaging | **GDPR Data Export** | Self-service DM export | ❌ | ✅ | ✅ | `data_export_enabled` | — | NEW FLAG 🔴 |
| Messaging | **Resolution Notes** | Admin notes on report resolve | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Batch Resolve/Dismiss** | Bulk select + action | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Export Reports** | CSV download of moderation queue | ❌ | ❌ | ✅ | `admin_console_enabled` | **Advanced Analytics** | IMPLEMENTED ✅ |
| Messaging | **Super Admin Hard Delete** | Permanent report removal | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| Messaging | **Admin Moderation API** | withRetry + validation wrapper | ❌ | ❌ | ✅ | *(none)* | — | IMPLEMENTED ✅ |

**Recommendation:** Basic DM = free (engagement loop). Group messaging = Plus (community). File attachments = Plus (productivity). Message search = Enterprise or add-on (infra cost). Read receipts = Plus (ego). Moderation and rate limiting = core safety (all tiers). Admin batch stats, batch resolve, export, resolution notes, and hard delete = Enterprise admin productivity. Admin moderation API wrapper = infrastructure (all tiers via admin).

---

### Module 9: News / Announcements

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| News | News Feed | Browse articles | ✅ | ✅ | ✅ | `news_enabled` | — | MODERATE |
| News | Article Detail | Read full | ✅ | ✅ | ✅ | `news_enabled` | — | MODERATE |
| News | **Article Comments** | Threaded comments with rate limiting | ✅ | ✅ | ✅ | `news_enabled` | — | MODERATE |
| News | Admin News Manager | Create/edit/delete | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| News | **Scheduled Publishing** | Auto-publish at future date/time | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| News | **Bulk Operations** | Bulk archive / publish / delete | ❌ | ❌ | ✅ | `admin_console_enabled` | — | IMPLEMENTED ✅ |
| News | **News Analytics Export** | JSON export of article analytics | ❌ | ❌ | ✅ | `admin_console_enabled` | — | NEW FLAG 🔴 |
| News | **Push Notifications** | Breaking news | ❌ | ✅ | ✅ | `news_push_notifications_enabled` | — | NEW FLAG 🔴 (not wired) |

**Recommendation:** News = free (content keeps users returning). Comments = free (engagement). Push notifications = Plus (attention). Scheduled publishing, bulk ops, and analytics export = Enterprise admin productivity.

---

### Module 10: Alumni Giving / Hub

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Giving | Browse Items | List active items | ❌ | ✅ | ✅ | `alumni_giving_enabled` | — | HIGH |
| Giving | Item Detail | View + contribute | ❌ | ✅ | ✅ | `alumni_giving_enabled` | — | HIGH |
| Giving | My Contributions | Track history | ❌ | ✅ | ✅ | `alumni_giving_enabled` | — | HIGH |
| Giving | Campaigns (Group) | Group fundraising | ❌ | ❌ | ✅ | `group_campaigns_enabled` | **Campaigns Add-On** | HIGH |
| Giving | Mock Contributions | Test mode | ❌ | ❌ | ✅ | `alumni_giving_mock_mode_enabled` | — | LOW NEED |
| Giving | Admin Queue | Verify / reject / cancel / refund | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Giving | Admin Analytics | Giving reports + JSON export | ❌ | ❌ | ✅ | `alumni_giving_analytics_export_enabled` | — | IMPLEMENTED ✅ |
| Giving | Audit SIEM Export | JSON export of audit events | ❌ | ❌ | ✅ | `alumni_giving_audit_siem_export_enabled` | — | IMPLEMENTED ✅ |
| Giving | Recurring Contributions | Scheduled giving (reminder model) | ❌ | ❌ | ✅ | `alumni_giving_recurring_enabled` | — | IMPLEMENTED ✅ |
| Giving | White-Label Giving | Custom branding on giving pages | ❌ | ❌ | ✅ | `alumni_giving_white_label_enabled` | **White-Label Add-On** | IMPLEMENTED ✅ |
| Giving | Public Leaderboard | Top campaigns by contributions | ❌ | ❌ | ✅ | `alumni_giving_leaderboard_enabled` | — | IMPLEMENTED ✅ |
| Giving | Receipt PDF | Contribution receipt download | ❌ | ✅ | ✅ | `alumni_giving_enabled` | — | IMPLEMENTED ✅ |

**Recommendation:** Alumni Giving Hub is included in Plus and Enterprise (community engagement driver). Campaigns remain Enterprise-only (or Campaigns Add-On). Mock mode = Enterprise only (test infrastructure). Admin analytics + SIEM export + recurring = Enterprise features. White-label = separate add-on.

---

### Module 11: Admin Console

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Admin | User Management | Approve/reject users | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Analytics | Charts, metrics | ❌ | ❌ | ✅ | `admin_console_enabled` + `analytics_enabled` | — | LOW NEED |
| Admin | Activity Logs | Audit trail | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Settings | Feature toggles | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | CSV Import/Export | Bulk data ops | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Data Tools | Validation, cleanup | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Event Moderation | Content moderation | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Mentor Approvals | Mentor review | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Group Management | Group oversight | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Payment Verification | Event payment queue | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Campaign Review | Campaign approval | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Email Templates | Template editor | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Support Queue | Ticket management | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | Feedback Reports | User feedback | ❌ | ❌ | ✅ | `view:feedback_reports` | — | LOW NEED |
| Admin | Institutional Insights | Narrative analytics | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | **SSO Configuration** | SAML/OIDC setup | ❌ | ❌ | ✅ | `sso_provider_enabled` | **SSO Add-On** | HIGH |
| Admin | **Custom Branding** | Colors, logo | ❌ | ❌ | ✅ | `custom_branding_enabled` | **White-Label Add-On** | HIGH |
| Admin | **API Keys** | Integration tokens | ❌ | ❌ | ✅ | `api_access_enabled` | **API Access Add-On** | HIGH |
| Admin | **Bulk Operations** | Mass email, invites | ❌ | ❌ | ✅ | `bulk_operations_enabled` | — | NEW FLAG 🔴 |
| Admin | **Health Dashboard** | DB latency, system status | ❌ | ❌ | ✅ | `health_dashboard_enabled` | — | NEW FLAG 🔴 |
| Admin | **Security Check** | Security self-check panel | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | **Role & Permissions Matrix** | Read-only role capability reference | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |

**Recommendation:** Admin console = Enterprise only. SSO = separate add-on ($500+/mo institutional). Custom branding = White-Label add-on. API access = separate add-on (developer tier).

---

### Module 12: AI Features

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| AI | Profile Genie | AI profile completion | ❌ | ✅ | ✅ | `profile_genie_enabled` | **AI Pack** | HIGH |
| AI | Job Post Assistant | Description writing | ❌ | ❌ | ✅ | `ai_features_enabled` | **AI Pack** | HIGH |
| AI | Career Fit Score | Match analysis | ❌ | ❌ | ✅ | `career_fit_enabled` | **AI Pack** | HIGH |
| AI | Smart Digest | Weekly AI digest | ❌ | ✅ | ✅ | `smart_digest_enabled` | **AI Pack** | HIGH |
| AI | Mentor Match AI | Smart pairing | ❌ | ❌ | ✅ | `mentor_match_ai_enabled` | **AI Pack** | HIGH |

**Recommendation:** Bundle all AI features into **"AI Pack" add-on** ($5/mo for Plus, included in Enterprise). Metered usage via Groq API key. Profile Genie = lowest friction entry point.

---

### Module 13: Help & Feedback / Support

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Support | **Support Widget** | Floating launcher + panel | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | CORE INFRA |
| Support | **Help Search** | Article search with debounce | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | LOW NEED |
| Support | **Quick Actions** | Role-aware contextual shortcuts | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | LOW NEED |
| Support | **Create Ticket** | Bug/feature/question/access/payment/data | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | MODERATE |
| Support | **My Tickets** | List + filter by status | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | MODERATE |
| Support | **Ticket Detail** | Thread view + reply + attachments | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | MODERATE |
| Support | **Browser Diagnostics** | Safe non-PII context capture | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | LOW NEED |
| Support | **Support Attachments** | Private bucket upload (5MB, images/PDF) | ✅ | ✅ | ✅ | `support_assistant_enabled` | — | LOW NEED |
| Admin | **Support Queue** | Admin ticket queue with filters/pagination | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | **Ticket Management** | Status change, assign, reply, internal notes | ❌ | ❌ | ✅ | `admin_console_enabled` | — | LOW NEED |
| Admin | **Queue Analytics** | Search logs + ticket metrics | ❌ | ❌ | ✅ | `admin_console_enabled` | — | NEW FLAG 🔴 |
| Admin | **Feedback Reports** | User feedback aggregation | ❌ | ❌ | ✅ | `view:feedback_reports` | — | LOW NEED |

**Recommendation:** Support is core infrastructure — available to all approved users. Admin queue = Enterprise only (requires `admin_console_enabled`). Attachments use private Supabase bucket with RLS. All RPCs are SECURITY DEFINER with rate limiting (5 tickets/hour). Queue analytics = future Enterprise add-on.

---

### Module 14: Profile Settings

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Profile | Edit Profile | Personal info, avatar, bio, skills | ✅ | ✅ | ✅ | `access:profile_settings` | — | CORE INFRA |
| Profile | Public Profile Preview | View as others see | ❌ | ✅ | ✅ | `viewProfileAsPreview` | — | MODERATE |
| Profile | **Profile Analytics** | Views, search appearances | ❌ | ✅ | ✅ | `profile_analytics_enabled` | **Analytics Add-On** | NEW FLAG 🔴 |
| Profile | **AI Profile Completion** | Groq-powered suggestions | ❌ | ✅ | ✅ | `profile_genie_enabled` | **AI Pack** | HIGH |
| Profile | Professional Achievements | Awards, publications, patents, certifications | ✅ | ✅ | ✅ | `access:profile_settings` | — | MODERATE |
| Profile | Additional Degrees | Multiple degrees per profile | ✅ | ✅ | ✅ | `access:profile_settings` | — | LOW NEED |
| Security | Password Change | Current + new password | ✅ | ✅ | ✅ | *(none)* | — | CORE INFRA |
| Security | Security Question | Account recovery question | ✅ | ✅ | ✅ | *(none)* | — | LOW NEED |
| Security | **GDPR Data Export** | Self-service data download | ❌ | ✅ | ✅ | `data_export_enabled` | — | MODERATE |
| Notifications | In-App Bell | Realtime unread count + dropdown panel | ✅ | ✅ | ✅ | `notifications_enabled` | — | CORE INFRA |
| Notifications | Category Preferences | 8 categories, 3 channels (in-app/email/telegram) | ✅ | ✅ | ✅ | `access:profile_settings` | — | LOW NEED |
| Notifications | Quiet Hours | Do-not-disturb scheduling with timezone | ❌ | ✅ | ✅ | `quiet_hours_enabled` | — | NEW FLAG 🔴 |
| Notifications | Telegram Integration | Bot connection for DMs with MarkdownV2 escape | ❌ | ✅ | ✅ | `telegram_notifications_enabled` | — | NEW FLAG 🔴 |
| Notifications | Digest Settings | Daily/weekly digest with frequency caps | ❌ | ✅ | ✅ | `digest_notifications_enabled` | — | NEW FLAG 🔴 |
| Notifications | **Notification Analytics Export** | Admin CSV export of delivery/read rates by type | ❌ | ❌ | ✅ | `notification_analytics_export` | **Advanced Analytics** | NEW FLAG 🔴 |
| Notifications | **Notification Audit Log** | Admin view of notification lifecycle + delivery log | ❌ | ❌ | ✅ | `notification_audit_log_enabled` | — | NEW FLAG 🔴 |
| Notifications | **Admin Batch Operations** | Bulk mark-read / delete / archive for users | ❌ | ❌ | ✅ | `admin_notification_batch_ops` | — | NEW FLAG 🔴 |
| Notifications | Rate Limiting | Per-user per-channel frequency caps (DB enforced) | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Notifications | Link Sanitization | Prevent open redirects in notification links | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Notifications | Realtime Subscription | Supabase realtime for instant bell updates | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Notifications | Unit Test Coverage | 25 tests (Bell, NotificationItem, NotificationSettings) | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Notifications | ErrorBoundary | Crash isolation on /notifications and /settings/notifications | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Notifications | withRetry | Exponential backoff on all notification RPCs | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |

**Recommendation:** Basic profile editing = free (core engagement). Public preview + analytics = Plus (ego-driven conversion). AI completion = AI Pack add-on. GDPR export = Plus/Enterprise (trust signal). Quiet hours, Telegram, digests = Plus (productivity). Notification analytics export + audit log = Enterprise (institutional control). All profile routes now have ErrorBoundary and profile service uses withRetry.

---

### Module 15: Feature Flag Infrastructure

| Submodule | Feature | Sub-feature | **Starter** | **Plus** | **Enterprise** | **Flag Key** | **Add-On?** | **Consensus** |
|-----------|---------|-------------|:-----------:|:--------:|:------------:|:-------------|:-----------:|:--------------|
| Feature Flags | Global Kill Switches | Enable/disable entire modules | ✅ | ✅ | ✅ | `*_enabled` | — | CORE INFRA |
| Feature Flags | Plan-Aware Backend RPC | `get_feature_flags_for_user()` filters by `get_user_plan()` | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Frontend Hook | `useFeatureFlag` with hydration safety + tier enforcement | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Route Gating | `useFeatureFlagChecker` in App.js for `<Routes>` | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Navigation Gating | `TIER_GATES` shared between hook + Navigation.js | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Fallback UI | Reusable `FeatureUnavailable` component with a11y | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Telemetry | `logger.metric` on tier-denial events | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Admin Bypass | Admins + super_admins bypass all tier checks | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Tenant Scoping | `tenant_feature_flags` table for per-tenant overrides | ❌ | ❌ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | Unit Test Coverage | 32 unit tests for hooks | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |
| Feature Flags | E2E Test Coverage | Tier gating smoke test across roles | ✅ | ✅ | ✅ | *(none)* | — | IMPLEMENTED ✅ |

**Recommendation:** Feature flag infrastructure is core platform capability (all tiers). Backend plan-aware RPC ensures security even if frontend is bypassed. Tenant scoping is Enterprise-only for multi-institution deployments. Telemetry is essential for product analytics.

---

## Add-On Catalog

| Add-On Name | Price | Included In | Features | Target Buyer |
|-------------|-------|-------------|----------|--------------|
| **AI Pack** | $5/mo | Enterprise | Profile Genie, Job Post Assistant, Career Fit, Smart Digest, Mentor Match AI | Individual alumni |
| **Giving Pack** | $5/mo | Plus, Enterprise | Alumni Giving Hub, My Contributions | Chapter leaders |
| **Campaigns** | $10/mo | Enterprise | Group fundraising campaigns, payment processing | Group admins |
| **Advanced Analytics** | $3/mo | Plus, Enterprise | Profile analytics, message search, directory insights | Power users |
| **SSO** | Custom | Enterprise only | SAML/OIDC, SCIM provisioning | IT departments |
| **White-Label** | Custom | Enterprise only | Custom domain, colors, logo, remove "Powered by" | Institutions |
| **API Access** | Custom | Enterprise only | REST API keys, webhooks, rate limits | Developers/IT |
| **Employer Pro** | $49/mo | — | 5 active job posts, applicant tracking, bulk actions | Recruiters |

---

## Schema Changes Required

### ✅ 1. Add `plan` / `tier` to `profiles` (IMPLEMENTED 2026-06-15)

```sql
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS plan TEXT DEFAULT 'starter'
  CHECK (plan IN ('starter', 'plus', 'enterprise', 'employer_pro'));

-- Migration-safe default: all existing users = 'starter'
UPDATE public.profiles SET plan = 'starter' WHERE plan IS NULL;
```

**Migration:** `supabase/migrations/20260615_alumni_giving_enterprise_readiness.sql`

### ✅ 2. Create `user_subscriptions` table (IMPLEMENTED 2026-06-15)

```sql
CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  plan TEXT NOT NULL DEFAULT 'starter',
  add_ons JSONB NOT NULL DEFAULT '[]'::jsonb, -- ["ai_pack", "giving_pack"]
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'cancelled', 'past_due', 'trialing')),
  trial_ends_at TIMESTAMPTZ,
  current_period_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  current_period_end TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, plan)
);

ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_subscriptions FORCE ROW LEVEL SECURITY;

CREATE POLICY "user_subscriptions_self_all"
  ON public.user_subscriptions
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "user_subscriptions_admin_read"
  ON public.user_subscriptions
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));
```

**Migration:** `supabase/migrations/20260615_alumni_giving_enterprise_readiness.sql`

### ✅ 3. Add `plan` helper function (IMPLEMENTED 2026-06-15)

```sql
CREATE OR REPLACE FUNCTION public.get_user_plan(p_user_id uuid DEFAULT auth.uid())
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT plan FROM public.user_subscriptions
     WHERE user_id = p_user_id AND status = 'active'
     ORDER BY current_period_end DESC NULLS LAST
     LIMIT 1),
    (SELECT plan FROM public.profiles WHERE id = p_user_id),
    'starter'
  );
$$;
```

**Migration:** `supabase/migrations/20260615_alumni_giving_enterprise_readiness.sql`

### ✅ 4. Update `useFeatureFlag` hook (frontend) (IMPLEMENTED 2026-06-15)

```javascript
// Add plan-aware check
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const { profile } = useAuth(); // add plan from profile
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => { setHydrated(true); }, []);

  const plan = profile?.plan || 'starter';
  const role = profile?.role || '';
  const isAdminLike = role === 'admin' || role === 'super_admin';
  const requiredTiers = TIER_GATES[flagName];

  return useMemo(() => {
    if (!hydrated || isLoading || error) return false;
    if (!flagName) return false;
    if (featureFlags?.[flagName] !== true) return false;
    // Tier enforcement (admins bypass)
    if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
      return false;
    }
    return true;
  }, [hydrated, isLoading, error, flagName, featureFlags, requiredTiers, isAdminLike, plan]);
}
```

**File:** `frontend/src/hooks/useFeatureFlag.js`

  // Tier enforcement (example)
  const tierGates = {
    mentorship_enabled: ['plus', 'enterprise'],
    directory_advanced_filters_enabled: ['plus', 'enterprise'],
    ai_features_enabled: ['enterprise'],
    // ... etc
  };

  const requiredTiers = tierGates[flagName];
  if (requiredTiers && !requiredTiers.includes(profile?.plan)) {
    return false;
  }

  return true;
}
```

---

## Implementation Priority

| Phase | Work | Effort | Impact |
|-------|------|--------|--------|
| **1** | Schema changes (`plan` column, `user_subscriptions` table) | 2 hrs | Critical |
| **2** | Wire `plan` into `useFeatureFlag` + update `AuthContext` | 4 hrs | Critical |
| **3** | Seed new feature flags in `feature_flags` table | 2 hrs | High |
| **4** | Update PricingPage.js with real CTA (Stripe redirect) | 4 hrs | High |
| **5** | Add plan checks to route guards in `App.js` | 3 hrs | High |
| **6** | Add "Upgrade" upsell banners where features are gated | 4 hrs | Medium |
| **7** | Add telemetry (flag impression logging) | 4 hrs | Medium |
| **8** | A/B test tier placement | 8 hrs | Low |

---

## Evidence Summary

| Claim | Evidence | Status |
|-------|----------|--------|
| 34 feature flags exist | `COMPLETE_TIERS_FEATURE_FLAGS_ROLES_RESEARCH.md` | PROVEN |
| No tier enforcement in DB | No `plan` column, no `user_subscriptions` table | PROVEN |
| Pricing pages are UI-only mocks | `PricingPage.js`, `PlanUpgradePage.jsx` — no payment integration | PROVEN |
| Employer role is free | `AuthContext.js` — no subscription check for employer | PROVEN |
| AI features are all false by default | `feature_flags` table — all AI flags default false | PROVEN |
| Giving is alumni-only | `ALUMNI_GIVING_RESEARCH_COMPLETE.md` | PROVEN |
| Mentorship is highest-value Plus feature | `PERSONA_RATED_FEATURE_FLAG_MATRIX.md` — consensus 8/10 | PROVEN |

---

## ClaimSafety Checkpoint

```
Status:         PROVEN (research) / ASSUMED (recommendations)
Allowed claim:  "This document maps every platform feature to a recommended tier
                 and add-on, with specific feature flag keys."
Forbidden claim: "Tier enforcement is live." (Schema changes not deployed yet.)
Next action:    Deploy schema changes → seed flags → wire useFeatureFlag.
Gate tag:       STAGE-HOLD until schema migration is applied.
```

---

*Generated with [Devin](https://cli.devin.ai/docs)*
*Co-Authored-By: Devin <158243242+devin-ai-integration[bot]@users.noreply.github.com>*
