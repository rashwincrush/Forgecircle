# ForgeCircle Feature-Flag & AI Coverage Audit

**Project:** PROJ-FORGECIRCLE  
**Repo:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle`  
**Scope:** Read-only audit of `feature_flags`, `feature_catalog`, `feature_role_permissions`, `feature_dependencies`, and frontend Edge Function / feature-flag usage.  
**Date:** 2026-07-20  

## 1. Executive Summary

- **70 flags** exist in `public.feature_flags`; **16** rows in `feature_catalog`; **15** catalog features have a matching DB flag (`companies_enabled` is missing from `feature_flags`).
- **33 flags are actively enforced** in the frontend with `useFeatureFlag`, `useFeatureFlagChecker`, `useCanAccessFeature`, or `FeatureGate`; **6 are referenced only in feature manifests**; **31 are not referenced anywhere** in `apps/web/src`.
- **5 AI-specific flags** are present in the DB (`ai_features_enabled`, `career_fit_enabled`, `mentor_match_ai_enabled`, `profile_genie_enabled`, `smart_digest_enabled`). `ai_features_enabled` is **disabled**, which disables the master-gated AI UI (tone rewrite, job-post assistant, job-alert suggestions, admin narrative). The dedicated AI flags `career_fit_enabled`, `mentor_match_ai_enabled`, and `profile_genie_enabled` are enabled, but **none of the AI Edge Functions check the DB flags themselves**; they only check auth, role, and rate limits.
- The biggest AI gaps: `smart_digest_enabled` has no live frontend call; `MentorMatchCard` (the only consumer of `mentor_match_ai_enabled`) is not imported anywhere; `send-weekly-digest` and `graduation-transition-agent` have no AI feature flag at all; and `generate_alert_suggestions_enabled` exists only in the dev-bypass object.

## 2. Methodology

1. Queried Supabase (server `ForgeCircle`, tool `execute_sql`):
   - `SELECT key, enabled FROM feature_flags ORDER BY key;`
   - `SELECT feature_key, module, display_name, description, routes, readiness_status FROM feature_catalog ORDER BY feature_key;`
   - `SELECT feature_key, array_agg(DISTINCT role), array_agg(DISTINCT permission_key) FROM feature_role_permissions GROUP BY feature_key;`
   - `SELECT feature_key, depends_on_feature_key, dependency_type, notes FROM feature_dependencies ORDER BY feature_key;`
2. Searched `apps/web/src` with `grep` for `useFeatureFlagChecker`, `useFeatureFlag`, `FeatureGate`, `isEnabled(`, `featureFlags[`, `entitledFeatures`, `REACT_APP_FEATURE`, and `window.ALUMNI_AUTH?.devBypass`.
3. Listed all Edge Functions under `supabase/functions/` and read the AI-related ones: `ai-job-post-assistant`, `check-job-fit`, `find-mentor-match`, `generate-alert-suggestions`, `generate-profile`, `admin-narrative`, `tone-rewrite`, `smart-digest-summary`, `graduation-transition-agent`, `send-weekly-digest`.
4. Read key frontend files: `PostJob.js`, `FitScoreCard.jsx`, `MentorMatchCard.jsx`, `ToneAssistant.jsx`, `ProfileGenieStep.jsx`, `JobAlerts.js`, `AdminNarrativeCard.jsx`, `useJobTierAccess.js`, `usePayments.js`, `useFeatureFlag.js`, `FeatureGate.jsx`, `PlacementFeatureGate.jsx`.

## 3. Database Snapshot

| Table | Rows | Notes |
|-------|------|-------|
| `feature_flags` | 70 | Current on/off toggles. |
| `feature_catalog` | 16 | Top-level product modules with routes/readiness. |
| `feature_role_permissions` | 16 feature_keys | Only catalog features have role rows. |
| `feature_dependencies` | 39 | Mostly `recommends`; `requires` checked by `useFeatureDependencies`. |

### 3.1 Catalog features missing a DB flag

| Catalog `feature_key` | `feature_flags` row? | Code usage |
|-----------------------|----------------------|------------|
| `companies_enabled` | **No** | Only referenced in `apps/web/src/features/companies/manifest.json` (line 2/16/33). No runtime enforcement. |

### 3.2 `feature_dependencies` `requires` edges

These are the only hard-blocking dependencies:

- `jobs_enabled` → `directory_enabled`
- `mentorship_enabled` → `directory_enabled`
- `outcome_evidence_center_enabled` → `placements_enabled`
- `placements_enabled` → `jobs_enabled`

## 4. Top-Level Feature Flag Inventory

| Key | Enabled | Module / Display Name | Roles / Permissions | Routes Gated | Enforced in Code? | Notes |
|-----|---------|----------------------|---------------------|--------------|-------------------|-------|
| `admin_console_enabled` | true | admin_console / Admin Console | admin, super_admin (`access:all`, `manage:settings`) | `/admin/*`, `/founder-cockpit`, `/billing` | **Yes** | `AdminRoutes.jsx:89`, `sidebarNav.js`, `useFeatureFlagChecker` |
| `alumni_giving_enabled` | true | alumni_giving / Alumni Giving | alumni, admin, super_admin (`access:profile_settings`, `access:all`) | `/alumni-giving*` | **Yes** | `AlumniRoutes.jsx:101`, `EventDetail.js:181`, multiple giving pages |
| `companies_enabled` | **N/A** | companies / Companies | employer (`manage:company_profile`), admin/super_admin/placement_officer (`manage:company_crm`) | `/companies/:id`, `/company*` | **No** | Catalog feature without a `feature_flags` row. Only in manifest. |
| `directory_enabled` | true | directory / Alumni Directory | admin, alumni, student, super_admin (`view:alumni_directory`) | `/directory` | **Yes** | `AlumniRoutes.jsx:33`, `sidebarNav.js:113` |
| `events_enabled` | true | events / Events | alumni, student, employer, admin, super_admin, placement_officer (`access:events`, `events:create`, `access:all`) | `/events*` | **Yes** | `EventsRoutes.jsx:36`, `sidebarNav.js` |
| `groups_enabled` | true | groups / Groups | all logged-in roles (`access:groups`, `access:all`) | `/groups`, `/groups/:id/manage` | **Yes** | `GroupsRoutes.jsx:21`, `sidebarNav.js` |
| `jobs_enabled` | true | jobs / Jobs & Opportunities | all roles (`view:jobs`, `apply:jobs`, `post:jobs`, `manage:jobs`, `view:job_applications`) | `/jobs*` | **Yes** | `JobsRoutes.jsx:50`, `sidebarNav.js`, `SavedJobsPage.js:39` |
| `mentorship_enabled` | true | mentorship / Mentorship Program | alumni, student (`request:mentorship`), admin, super_admin (`manage:mentorship`) | `/mentorship*` | **Yes** | `AlumniRoutes.jsx:59`, `MentorshipHub.jsx:182`, many mentorship panels |
| `messaging_enabled` | true | messaging / Messaging | all roles (`message:users`) | `/messages` | **Yes** | `MessagingRoutes.jsx:18`, `sidebarNav.js` |
| `news_enabled` | true | news / News | all roles (`access:news`, `access:all`) | `/news`, `/news/:slug`, `/admin/news` | **Yes** | `SupportRoutes.jsx:32` |
| `notifications_enabled` | true | notifications / Notifications | all roles (`access:profile_settings`, `access:all`) | `/notifications`, `/settings/notifications`, `/admin/notifications` | **Yes** | `SupportRoutes.jsx:24` |
| `outcome_evidence_center_enabled` | true | outcome_evidence / Outcome Evidence Center | admin, super_admin, placement_officer (`view:placement_reports`) | `/admin/outcomes` | **Yes** | `PlacementRoutes.jsx:85` via `<FeatureGate flag="outcome_evidence_center_enabled">` |
| `placements_enabled` | true | placement / Placement | admin, super_admin, placement_officer (`manage:company_crm`, `manage:placement_drives`, `view:placement_reports`); alumni/student (`access:profile_settings`) | `/placement*`, `/admin/companies*`, `/admin/placement-drives*` | **Yes** | `PlacementRoutes.jsx` multiple `FeatureGate` props, `PlacementFeatureGate.jsx:18` |
| `privacy_center_enabled` | true | privacy_center / Privacy Center | admin, super_admin (`access:all`) | `/privacy-center`, `/privacy-policy` | **Yes** | `PrivacyCenter.jsx:45` |
| `profiles_enabled` | true | profile / Profile | all roles (`access:profile_settings`, `view:alumni_directory`) | `/profile*`, `/complete-profile`, `/directory/:id` | **No** | Referenced only in `features/profile/manifest.json`; no `useFeatureFlag('profiles_enabled')` call found. |
| `support_assistant_enabled` | true | support / Support | all roles (`access:profile_settings`, `access:all`) | `/admin/support*` | **Yes** | `AdminRoutes.jsx:140`, `SupportWidget.js:21` |

## 5. Sub-Feature / Operational / AI Flag Inventory

Flags below are ordered alphabetically. `Enforced` means the flag is read by `useFeatureFlag` / `isEnabled` / `FeatureGate` / `useCanAccessFeature` in the frontend. `Manifest only` means the string appears only in a `features/*/manifest.json` file.

| Key | Enabled | Parent Module | Enforced? | Code References / Gating Location | Notes |
|-----|---------|---------------|-----------|-----------------------------------|-------|
| `advanced_analytics_enabled` | true | analytics | No | None in `apps/web/src`. | Dead flag. |
| `ai_features_enabled` | **false** | AI / Master AI switch | **Yes** | `PostJob.js:194/467/1989`, `JobAlerts.js:79/458/678/1073`, `ToneAssistant.jsx:33`, `AdminNarrativeCard.jsx:85`, `useJobTierAccess.js:39/53/65` | Disabled → all master-gated AI UI is off. Edge Functions do not check this flag. |
| `alumni_giving_mock_mode_enabled` | true | alumni_giving | No | None in `apps/web/src`. | Dead flag. |
| `alumni_job_leads_enabled` | true | jobs | **Yes** (hook) | `useJobTierAccess.js:37/51/63` | No separate UI beyond `useJobTierAccess`. |
| `analytics_enabled` | true | analytics | No | None. | Dead flag. |
| `api_versioning_enabled` | true | platform | No | None. | Dead flag. |
| `audit_siem_export_enabled` | true | security | No | None. | Dead flag. |
| `auth_enabled` | true | auth | No | None. | Dead flag. |
| `breach_workflow_enabled` | true | privacy_center | **Yes** | `AdminBreachWorkflow.jsx:39` | — |
| `career_fit_enabled` | true | jobs / AI | **Yes** | `FitScoreCard.jsx:21/28`; invoked from `JobDetailsInApp.jsx:580` | Edge Function `check-job-fit` does **not** check this flag. |
| `consent_management_enabled` | true | privacy_center | No | `features/privacy_center/manifest.json` only. | Manifest only; not enforced. |
| `content_reports_enabled` | true | admin_console / messaging / groups | **Yes** | `GroupDetail.js:100`, `MessageBubble.js:12`, `AdminRoutes.jsx:124/131`, `SupportReportsDashboard.jsx:29`, `ReportModal.js:32`, `AdminWorklistPage.jsx:78` | — |
| `cookie_consent_enabled` | true | privacy_center | **Yes** | `CookieConsentBanner.jsx:7` | — |
| `daily_security_health_report_enabled` | true | security | No | None. | Dead flag. |
| `data_export_enabled` | true | privacy_center | No | None. | Dead flag. |
| `directory_advanced_filters` | true | directory | No | None. | Dead flag. |
| `directory_bulk_messaging` | true | directory | No | None. | Dead flag. |
| `directory_csv_export` | true | directory | No | None. | Dead flag. |
| `directory_profile_analytics` | true | directory | No | None. | Dead flag. |
| `directory_saved_searches` | true | directory | No | None. | Dead flag. |
| `employer_jobs_enabled` | true | jobs | **Yes** (hook) | `useJobTierAccess.js:38/52/64` | — |
| `event_payments_enabled` | true | events | **Yes** | `CreateEvent.js:29`, `EditEvent.js:29` | — |
| `event_rsvps_enabled` | true | events | No | None. | Dead flag. |
| `event_feedback_enabled` | **N/A** | events | No | `features/events/manifest.json:44` | **Not in `feature_flags`**. Route `/events/:id/feedback` exists but is not gated separately. |
| `export_control_enabled` | true | privacy_center | No | `features/privacy_center/manifest.json` only. | Manifest only. |
| `export_daily_limit_super_admin` | true | privacy_center | No | None. | Dead flag. |
| `export_rate_limit_enabled` | true | privacy_center | No | None. | Dead flag. |
| `foreign_donations_enabled` | true | alumni_giving | No | None. | Dead flag. |
| `gdpr_rights_enabled` | true | privacy_center | **Yes** | `PrivacyCenter.jsx:47` (declared but unused in JSX) | Flag is read but variable `gdprRightsEnabled` is marked `// eslint-disable-line no-unused-vars`. |
| `group_campaigns_enabled` | true | groups | **Yes** | `GroupCampaignsTab.jsx:31`, `CampaignDetail.jsx:36` | — |
| `group_management_enabled` | true | groups | No | None. | Dead flag. |
| `group_posts_enabled` | true | groups | No | None. | Dead flag. |
| `health_check_enabled` | true | platform | No | None. | Dead flag. |
| `ip_rate_limiting_enabled` | true | platform | No | None. | Dead flag. |
| `job_alerts_enabled` | true | jobs | **Yes** (hook) | `useJobTierAccess.js:34/48/60` | Edge Function `send-weekly-digest` checks this (not an AI flag). |
| `job_applications_enabled` | true | jobs | **Yes** (hook) | `useJobTierAccess.js:33/47` | — |
| `mentor_match_ai_enabled` | true | mentorship / AI | **Yes** (dead component) | `MentorMatchCard.jsx:15/24` | Component is not imported anywhere, so the UI is unreachable. Edge Function `find-mentor-match` does not check the flag. |
| `message_search_enabled` | **N/A** | messaging | **Yes** | `ChatWindow.js:97` | **Not in `feature_flags`**. `useFeatureFlag('message_search_enabled')` will always return `false`. |
| `mock_payments_enabled` | true | events/payments | **Yes** | `EventDetail.js:180` | — |
| `multi_tenant_enabled` | true | platform | No | None. | Dead flag. |
| `news_commenting_enabled` | true | news | No | None. | Dead flag. |
| `offer_letters_enabled` | true | jobs | **Yes** | `ManageJobApplications.js:134`, `JobApplicationStatus.js:33`, `useJobTierAccess.js:36/50/62` | — |
| `payment_provider_enabled` | true | payments | No | None. | Dead flag. |
| `payments_mock_mode_enabled` | true | events/payments | **Yes** | `EventDetail.js:180` | — |
| `placement_module_enabled` | true | placement | No | None. | Dead flag. |
| `profile_genie_enabled` | true | profile / AI | **Yes** | `ProfileGenieStep.jsx:6`, `Profile.js:145/1555` | `Profile.js` calls fallback service, not `generate-profile` Edge Function. Onboarding `ProfileGenieStep.jsx` invokes the Edge Function. Edge Function does not check the flag. |
| `provider_payments_enabled` | true | payments | No | None. | Dead flag. |
| `retention_policy_enabled` | true | privacy_center | No | `features/privacy_center/manifest.json` only. | Manifest only. |
| `saml_sso_enabled` | false | auth | No | None. | Disabled and unreferenced. |
| `scim_provisioning_enabled` | false | auth | No | None. | Disabled and unreferenced. |
| `smart_digest_enabled` | true | notifications / AI | No | `features/notifications/manifest.json` only. | Edge Function `smart-digest-summary` exists; `NotificationsPage.js:158` has the invocation commented out. Flag not enforced. |
| `sso_enabled` | false | auth | No | None. | Disabled and unreferenced. |
| `subprocessor_registry_enabled` | true | privacy_center | No | `features/privacy_center/manifest.json` only. | Manifest only. |
| `tax_benefit_enabled` | true | alumni_giving | No | None. | Dead flag. |
| `user_warnings_enabled` | true | platform | **Yes** | `WarningBanner.js:13` | — |
| `viewProfileAsPreview` | true | profile | **Yes** | `Profile.js:144` | — |
| `white_label_enabled` | false | platform | No | None. | Disabled and unreferenced. |

### 5.1 Flags referenced in code but missing from `feature_flags`

| Key | Where referenced | Impact |
|-----|------------------|--------|
| `companies_enabled` | `features/companies/manifest.json` | Catalog feature has no toggle. |
| `event_feedback_enabled` | `features/events/manifest.json:44` | Event feedback route not separately gated. |
| `message_search_enabled` | `components/Messages/ChatWindow.js:97` | `useFeatureFlag` returns `false` → search disabled. |
| `alumni_giving_recurring_enabled` | `pages/AlumniGivingItemDetailPage.js:38`, `pages/RecurringSchedulesPage.js:48` | `useFeatureFlag` returns `false` → recurring giving UI disabled. |
| `alumni_giving_audit_siem_export_enabled` | `pages/AdminAlumniGivingPage.js:78` | `useFeatureFlag` returns `false`. |
| `alumni_giving_analytics_export_enabled` | `pages/AdminAlumniGivingPage.js:79` | `useFeatureFlag` returns `false`. |
| `priority_job_alerts_enabled` | `hooks/useJobTierAccess.js:35/49/61` | `useCanAccessFeature` returns `false` → priority alerts disabled. |
| `generate_alert_suggestions_enabled` | `hooks/usePayments.js:36` (dev bypass only) | Dead dev-bypass flag, no `useFeatureFlag` consumer. |

## 6. AI Feature Flag Coverage

### 6.1 AI Edge Functions

| Edge Function | File | Calls LLM / Groq? | Checks any DB feature flag? | Notes |
|---------------|------|-------------------|----------------------------|-------|
| `ai-job-post-assistant` | `supabase/functions/ai-job-post-assistant/index.ts` | Yes (`callLLM`) | **No** | Only checks role (employer/admin) and rate limit. |
| `check-job-fit` | `supabase/functions/check-job-fit/index.ts` | Yes (hybrid: deterministic + LLM narrative) | **No** | Only verifies caller `userId` and rate limit. |
| `find-mentor-match` | `supabase/functions/find-mentor-match/index.ts` | Yes (hybrid) | **No** | Only auth + rate limit. |
| `generate-alert-suggestions` | `supabase/functions/generate-alert-suggestions/index.ts` | Yes (regex + LLM fallback) | **No** | Only auth + rate limit. |
| `generate-profile` | `supabase/functions/generate-profile/index.ts` | Yes | **No** | Auth optional; rate-limited if user present. |
| `tone-rewrite` | `supabase/functions/tone-rewrite/index.ts` | Yes | **No** | Only auth + rate limit. |
| `admin-narrative` | `supabase/functions/admin-narrative/index.ts` | Yes (direct Groq) | **No** — it checks `jobs_enabled`, `events_enabled`, `groups_enabled`, `mentorship_enabled`, `messaging_enabled` (lines 111-122) but **not** `ai_features_enabled**. | Admin role + rate limit. |
| `smart-digest-summary` | `supabase/functions/smart-digest-summary/index.ts` | Yes | **No** | Auth + rate limit; not called by current UI. |
| `send-weekly-digest` | `supabase/functions/send-weekly-digest/index.ts` | Yes (direct Groq for email intro) | **No AI flag** — checks `jobs_enabled` and `job_alerts_enabled` (lines 62-63). | Cron-only. |
| `graduation-transition-agent` | `supabase/functions/graduation-transition-agent/index.ts` | Yes (direct Groq) | **No flag at all**. | Cron-only, status "ON HOLD". |

### 6.2 Frontend AI gating

| AI Capability | Controlling Flag | Flag Checked in UI? | 100% Behind Flag? | Hardcoded / Bypass Risk |
|---------------|------------------|---------------------|-------------------|---------------------------|
| Job-post AI assistant | `ai_features_enabled` | **Yes** (`PostJob.js:194/467/1989`) | No — Edge Function does not check the flag; direct call possible by employer/admin. | Direct Edge Function call bypasses UI flag. |
| Job-alert AI suggestions | `ai_features_enabled` | **Yes** (`JobAlerts.js:79/458/678/1073`) | No — `generate-alert-suggestions` Edge Function has no flag check. | Direct call possible. |
| Tone rewrite | `ai_features_enabled` | **Yes** (`ToneAssistant.jsx:33`) | No — `tone-rewrite` Edge Function has no flag check. | Used in `ChatWindow`, `ApplyDialog`, `MentorProfile`; direct Edge Function call possible. |
| Admin narrative | `ai_features_enabled` | **Yes** (`AdminNarrativeCard.jsx:95`) | No — `admin-narrative` Edge Function checks module flags, not `ai_features_enabled`. | Direct call possible by admin. |
| Career fit / job fit | `career_fit_enabled` | **Yes** (`FitScoreCard.jsx:21/28`) | No — `check-job-fit` Edge Function has no flag check. | Direct call possible. |
| Mentor match AI | `mentor_match_ai_enabled` | **Yes** (`MentorMatchCard.jsx:15/24`) | **N/A — component is dead code** (not imported anywhere). | Even if reachable, `find-mentor-match` Edge Function has no flag check. |
| Profile Genie | `profile_genie_enabled` | **Yes** (`ProfileGenieStep.jsx:6`; `Profile.js:145`) | No — `generate-profile` Edge Function has no flag check. | `Profile.js` calls the fallback `groqService.generateProfileCompletionSuggestions` (returns static fallback) instead of the Edge Function; onboarding calls the Edge Function. |
| Smart digest | `smart_digest_enabled` | **No** | No | `NotificationsPage.js:158` has the call commented out; `smart-digest-summary` Edge Function has no flag check. |
| Weekly digest AI intro | **None** | N/A | No | `send-weekly-digest` only checks `jobs_enabled` + `job_alerts_enabled`. No master AI kill switch. |
| Graduation transition suggestions | **None** | N/A | No | Cron-only; no feature flag. |

### 6.3 AI flag status in DB

| Flag | Enabled | Purpose | Risk |
|------|---------|---------|------|
| `ai_features_enabled` | **false** | Master AI kill switch | Disables UI, but Edge Functions remain callable. |
| `career_fit_enabled` | true | Career-fit scorecard | UI gated; backend ungated. |
| `mentor_match_ai_enabled` | true | AI mentor match | UI component unreachable; backend ungated. |
| `profile_genie_enabled` | true | AI profile generation | UI gated; backend ungated. |
| `smart_digest_enabled` | true | AI notification digest | Not wired to UI; backend ungated. |

## 7. Coverage Metrics

| Metric | Value |
|--------|-------|
| Total flags in `feature_flags` | 70 |
| Total rows in `feature_catalog` | 16 |
| Top-level features with a matching DB flag | 15 / 16 (`companies_enabled` missing) |
| Top-level features enforced in frontend | 14 / 16 (`companies_enabled` missing flag; `profiles_enabled` manifest-only) |
| Sub-feature / operational / AI flags not in catalog | 55 |
| Sub-feature / AI flags actively enforced in frontend | 24 (19 DB + 5 non-DB keys) |
| Flags referenced only in manifests | 6 (`consent_management_enabled`, `export_control_enabled`, `retention_policy_enabled`, `subprocessor_registry_enabled`, `profiles_enabled`, `smart_digest_enabled`) |
| Flags not referenced anywhere in `apps/web/src` | 31 |
| AI-specific flags in DB | 5 |
| AI Edge Functions | 10 |
| AI Edge Functions that check an AI flag | **0** |
| AI features with no flag at all | 2 (`send-weekly-digest`, `graduation-transition-agent`) |

### 7.1 Flags with no frontend references

These 31 DB flags appear to be operational or future toggles with no current frontend usage:

`advanced_analytics_enabled`, `alumni_giving_mock_mode_enabled`, `analytics_enabled`, `api_versioning_enabled`, `audit_siem_export_enabled`, `auth_enabled`, `daily_security_health_report_enabled`, `data_export_enabled`, `directory_advanced_filters`, `directory_bulk_messaging`, `directory_csv_export`, `directory_profile_analytics`, `directory_saved_searches`, `event_rsvps_enabled`, `export_daily_limit_super_admin`, `export_rate_limit_enabled`, `foreign_donations_enabled`, `group_management_enabled`, `group_posts_enabled`, `health_check_enabled`, `ip_rate_limiting_enabled`, `multi_tenant_enabled`, `news_commenting_enabled`, `payment_provider_enabled`, `placement_module_enabled`, `provider_payments_enabled`, `saml_sso_enabled`, `scim_provisioning_enabled`, `sso_enabled`, `tax_benefit_enabled`, `white_label_enabled`.

*(Exact non-referenced set derived from per-flag `grep` in `apps/web/src`.)*

## 8. Key Gaps & Risks

1. **Master AI flag disabled, but Edge Functions remain open.** `ai_features_enabled` is `false`, so the UI hides AI features. However, every AI Edge Function (`ai-job-post-assistant`, `check-job-fit`, `find-mentor-match`, `generate-alert-suggestions`, `generate-profile`, `tone-rewrite`, `admin-narrative`, `smart-digest-summary`) can still be invoked directly if the caller passes auth/role/rate-limit checks. The backend does not read `feature_flags` for these functions.
2. **Dead mentor-match UI.** `MentorMatchCard.jsx` is the only consumer of `mentor_match_ai_enabled`, but it is not imported anywhere (`grep MentorMatchCard` returns only its own file). Users cannot reach the feature even though the flag is enabled and the Edge Function exists.
3. **Smart digest is wired to a flag but not to code.** `smart_digest_enabled` exists and is enabled, but `NotificationsPage.js:158` comments out the `smart-digest-summary` invocation. The Edge Function is also not behind the flag.
4. **Two AI features have no flag.** `send-weekly-digest` and `graduation-transition-agent` call Groq directly and have no `ai_features_enabled` guard (only cron/secret auth).
5. **Missing DB flags for live code.** `message_search_enabled`, `alumni_giving_recurring_enabled`, `alumni_giving_audit_siem_export_enabled`, `alumni_giving_analytics_export_enabled`, `priority_job_alerts_enabled`, and `event_feedback_enabled` are referenced in code/manifests but have no row in `feature_flags`. `useFeatureFlag` will fail-closed and disable them.
6. **Companies module has no flag.** `companies_enabled` is in `feature_catalog` and `features/companies/manifest.json` but not in `feature_flags`, and it is not enforced in the frontend.
7. **Dev bypass of flags.** `usePayments.js:23-37` defines `DEV_BYPASS_FLAGS` and `usePayments.js:149/197` plus `AuthContext.js:677` set `window.ALUMNI_AUTH.devBypass = true` in dev mode. This returns hardcoded `true` for `career_fit_enabled`, `mentor_match_ai_enabled`, `generate_alert_suggestions_enabled`, etc. Production builds block it (`import.meta.env.PROD`), but it remains a local-dev override.
8. **`generate_alert_suggestions_enabled` is orphaned.** It appears only in `DEV_BYPASS_FLAGS`; no component calls `useFeatureFlag('generate_alert_suggestions_enabled')`.
9. **Manifest-only flags.** `consent_management_enabled`, `export_control_enabled`, `retention_policy_enabled`, `subprocessor_registry_enabled`, `profiles_enabled`, and `smart_digest_enabled` are declared in manifests but not enforced at runtime.
10. **No backend `can_access_feature` check in Edge Functions.** While the frontend uses `useCanAccessFeature` for some flags (e.g., `useJobTierAccess.js`), the AI Edge Functions do not call `isFeatureFlagEnabled` from `supabase/functions/_shared/featureFlags.ts`.

## 9. Recommendations

1. Add `ai_features_enabled` checks to every AI Edge Function using `supabase/functions/_shared/featureFlags.ts` so the master AI kill switch is respected backend-side.
2. Add per-AI-flag checks where appropriate (`career_fit_enabled`, `mentor_match_ai_enabled`, `profile_genie_enabled`, `smart_digest_enabled`) inside their respective Edge Functions.
3. Either import `MentorMatchCard` into the mentorship discover flow or remove the component and the `mentor_match_ai_enabled` flag.
4. Wire `smart_digest_enabled` to `NotificationsPage.js` or remove the flag if the feature is not shipping.
5. Add missing `feature_flags` rows for `companies_enabled`, `event_feedback_enabled`, `message_search_enabled`, `alumni_giving_recurring_enabled`, `alumni_giving_audit_siem_export_enabled`, `alumni_giving_analytics_export_enabled`, `priority_job_alerts_enabled`, and `generate_alert_suggestions_enabled` (or remove the references).
6. Remove or implement the dead operational flags (`advanced_analytics_enabled`, `api_versioning_enabled`, etc.) to reduce confusion.
7. Add `isFeatureFlagEnabled` checks to `send-weekly-digest` and `graduation-transition-agent` (or retire them if on hold).

---

*End of report.*
