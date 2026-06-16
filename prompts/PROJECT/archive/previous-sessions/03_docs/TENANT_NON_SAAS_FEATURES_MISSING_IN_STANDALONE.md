# Alumni Tenant → Standalone: Non-SaaS Features Gap Analysis

> **Filter Applied:** Excluding product owner console, institute owner dashboard, portal admin, tenant lifecycle management, health monitor, data export, onboarding wizard, and cross-tenant features.
> **Date:** 2026-06-08

---

## 1. News & Content Curation System

A full news feed that aggregates approved group comments and event updates, with admin moderation.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **News Feed Page** | `pages/NewsPage.jsx` | **MISSING** |
| **News Moderation Page** | `pages/AdminNewsPage.jsx` | **MISSING** |
| **News API** | `api/news.js` | **MISSING** |
| **DB RPCs** | `get_news_feed`, `suggest_group_comment_as_news`, `admin_review_news_item`, `admin_publish_event_to_news` | **MISSING** |

**User-Facing Behavior:**
- Users see a `/news` page with curated updates from groups and events
- Items have expiry (24h / 3d / 7d / 30d / never)
- Admins can approve, reject, or remove news items
- Group comments can be suggested as news by members
- Events can be published to news by admins

---

## 2. Group Polls & Group Resources

Inside groups, Tenant has two additional tabs that Standalone's `GroupDetail.js` lacks entirely.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Group Polls Tab** | `components/Groups/GroupPollsTab.js` (547 lines) | **MISSING** |
| **Group Resources Tab** | `components/Groups/GroupResourcesTab.js` (424 lines) | **MISSING** |
| **Polls API** | `createGroupPoll`, `fetchGroupPolls`, `voteInGroupPoll`, `closeGroupPoll`, `fetchGroupPollOptions`, `getGroupPollOptionCounts`, `fetchMyGroupPollVotes` | **MISSING** |
| **Resources API** | `createGroupDocument`, `fetchGroupDocuments`, `fetchGroupPinnedDocuments`, `pinGroupDocument`, `unpinGroupDocument` | **MISSING** |

**User-Facing Behavior:**
- **Polls:** Members can create polls with multiple options, vote, see live results with bar charts, and admins can close polls
- **Resources:** Members can share links/documents inside a group, admins can pin important resources to the top

---

## 3. Offer Letter Flow (Different Implementation)

Tenant has a distinct offer letter UX. Standalone has its own (see inverse note below), but Tenant's is missing.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Offer Response** | `components/Jobs/OfferResponse.jsx` | **MISSING** |
| **Send Offer Modal** | `components/Jobs/SendOfferModal.jsx` | **MISSING** |
| **DB RPCs** | `respond_to_job_offer`, `send_job_offer` | Present in Standalone via different RPCs |

**User-Facing Behavior:**
- Employers upload a PDF offer letter and set an expiry (default 7 days)
- Applicants see an offer banner with countdown, can view the PDF via signed URL, and accept/decline
- Calls `send_job_offer` and `respond_to_job_offer` RPCs

> **Inverse:** Standalone has `OfferLetterActions.jsx`, `OfferLetterView.jsx`, and `ApplicationWithdraw.jsx` which Tenant lacks. So both products have offer letter systems, but with different UX flows.

---

## 4. Internationalization (i18n / Arabic Support)

Full localization infrastructure with Arabic and English support.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **i18n Setup** | `i18n/index.js` | **MISSING** |
| **Arabic Locales** | `locales/ar/` | **MISSING** |
| **English Locales** | `locales/en/` | **MISSING** |
| **Language Banner** | `components/common/PortalLanguageBanner.jsx` | **MISSING** |

**User-Facing Behavior:**
- Portal can switch between English and Arabic
- Language preference banner shown to users
- All UI text is translatable via locale files

---

## 5. Bulk Alumni CSV Import (Roster Ingest)

Admins can bulk-import alumni via CSV upload.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Roster Ingest UI** | `components/Admin/AlumniRosterIngest.jsx` | **MISSING** |
| **Edge Function** | `supabase/functions/alumni-ingest-csv/` | **MISSING** |
| **Migration** | `20260413270000_alumni_ingest_rollback.sql` | **MISSING** |

**User-Facing Behavior:**
- Admin uploads a CSV with columns: `student_id`, `first_name`, `last_name`, `email`, `graduation_year`, `program`
- Edge function processes the CSV and bulk-inserts alumni profiles
- Returns counts: inserted, updated, rejected

---

## 6. UI/UX Primitives & Accessibility

Better UI components and a11y support in Tenant.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Breadcrumbs** | `components/ui/Breadcrumbs.jsx` | **MISSING** |
| **Drawer (Slide-out Panel)** | `components/ui/Drawer.jsx` | **MISSING** |
| **Masked Token Display** | `components/ui/MaskedToken.jsx` | **MISSING** |
| **Skeleton Loader** | `components/ui/SkeletonLoader.jsx` | **MISSING** |
| **Error Boundary** | `components/shared/ErrorBoundary.jsx` | **MISSING** |
| **Focus Trap Hook** | `hooks/useFocusTrap.js` | **MISSING** |
| **Mobile Nav Context** | `components/Layout/MobileNavContext.js` | **MISSING** |
| **Site Header** | `components/Layout/SiteHeader.js` | **MISSING** |
| **Site Layout** | `components/Layout/SiteLayout.js` | **MISSING** |

**User-Facing Behavior:**
- Breadcrumb navigation across pages
- Slide-out drawers for forms/details (with Escape key and focus trap)
- Skeleton loading states instead of spinners
- Error boundaries prevent full app crashes
- Focus trap ensures keyboard users stay inside modals/drawers

---

## 7. Resilience & Quality Utilities

Developer-facing utilities that improve user experience.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Network Status Hook** | `hooks/useNetworkStatus.js` (+ `useAsyncWithRetry`) | **MISSING** |
| **Page Data Hook** | `hooks/usePageData.js` (+ `usePageDataPaginated`) | **MISSING** |
| **Expired Jobs Hook** | `hooks/useExpiredJobs.js` | **MISSING** |
| **Jobs Realtime Hook** | `hooks/useJobsRealtime.js` | **MISSING** |
| **Sanitize Utility** | `utils/sanitize.js` (escapeHtml, stripHtml) | **MISSING** |
| **Fetch with Retry** | `utils/fetchWithRetry.js` (exponential backoff + jitter) | **MISSING** |
| **Directory Display** | `utils/directoryDisplay.js` (location, avatar, degree parsing) | **MISSING** |
| **Map Error to Toast** | `utils/mapSupabaseErrorToToast.js` (3,140 bytes) | Smaller version (1,299 bytes) |
| **Job Errors** | `utils/jobErrors.js` (15,825 bytes) | Smaller version (4,970 bytes) |

**User-Facing Impact:**
- Offline detection with auto-retry on network recovery
- Standardized loading/error/retry patterns across all list pages
- Better directory rendering with structured degree/department parsing
- More comprehensive job error handling and user-friendly messages
- XSS protection in text rendering

---

## 8. Notification Batching System

At the DB level, Tenant has a notification batching migration.

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Migration** | `202604141600_notification_batching_system.sql` (16,777 bytes) | **MISSING** |

**User-Facing Behavior:**
- Notifications are batched rather than sent individually for high-frequency events
- Reduces notification spam for users

---

## 9. Group Archive & Cleanup

| Artifact | Tenant Path | Standalone Status |
|----------|-------------|-------------------|
| **Migration** | `202604141000_group_archive_with_cleanup.sql` | **MISSING** |

**User-Facing Behavior:**
- Groups can be archived (soft-delete) with cleanup of related data
- Different from hard delete; preserves history

---

## Summary Table: What to Port (If Desired)

| Priority | Feature | Effort | User Impact |
|----------|---------|--------|-------------|
| 🔥 High | **Group Polls & Resources** | Medium | High engagement inside groups |
| 🔥 High | **News Feed** | Medium | New content discovery channel |
| 🔥 High | **i18n / Arabic** | High | Accessibility for Arabic-speaking users |
| Medium | **Bulk Alumni CSV Import** | Low | Admin efficiency |
| Medium | **UI Primitives** (Drawer, Breadcrumbs, ErrorBoundary, Skeleton) | Low | Better UX & a11y |
| Medium | **Resilience Utilities** (retry, sanitize, page data hooks) | Low | Better stability & DX |
| Low | **Notification Batching** | Low | Reduced notification spam |
| Low | **Group Archive** | Low | Better group lifecycle management |
| Note | **Offer Letter Flow** | — | Standalone already has a different implementation |

---

## Inverse: What Standalone Has That Tenant Lacks

For context, these Standalone features are NOT in Tenant:

- **AI Services:** `groqService.js`, `aiJobService.js`, AI edge functions (`ai-job-post-assistant`, `check-job-fit`, `tone-rewrite`, `find-mentor-match`)
- **Email Automation:** `emailService.js`, `email-worker`, `send-weekly-digest`, `configure-smtp`, `email-webhook`
- **Advanced Mentorship Scheduling:** Google Meet/Calendar integration, `ScheduleVideoSessionModal`, `SessionDetails`, `MentorshipCalendar`
- **Email Templates:** Admin email template manager/editor (`EmailTemplateManager`, `EmailTemplateEditor`)
- **WhatsApp Contact:** `WhatsAppContact.jsx`
- **Tone Assistant:** `ToneAssistant.jsx`
- **Profile Genie:** `ProfileGenieStep.jsx`
- **Company Team Management:** `CompanyTeamManagement.js`
- **Application Withdraw:** `ApplicationWithdraw.jsx`
- **E2E Testing:** Playwright suite (428 tests)
- **Next.js Landing Page**
- **Sentry Error Tracking**
