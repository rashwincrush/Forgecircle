# ForgeCircle Mobile Architecture — Confluence + Jira Execution Plan

**Date:** 2026-07-23
**Status:** DRAFT — Pending Ashwin's approval before execution
**Decisions confirmed:**
1. Jira project: Existing `CIRCLE` (next key: CIRCLE-359)
2. Epic structure: Phase-based (7 epics)
3. Orchestration: Extend existing `!next-task` Devin orchestration
4. Confluence depth: Full deep-dive (5 additional pages)

---

## Part A — Confluence Page Tree

All pages created under the FO space (id 425987), parented to the new "ForgeCircle Mobile Architecture" parent page.

### A.1 Page Hierarchy

```
ForgeCircle Home (426094) — EXISTING
└── ForgeCircle Mobile Architecture (NEW — parent page, P-100)
    ├── Mobile Architecture — Index (NEW — P-101)
    ├── Part 1 — Overview, Tech Stack & PWA Strategy (NEW — P-102)
    ├── Part 2 — Module-by-Module Feature Mapping (NEW — P-103)
    ├── Part 3 — Phased Build Plan, MVP Scope & Team (NEW — P-104)
    ├── Comparison Verdict — Council + Research (NEW — P-105)
    ├── Deep Architecture — Flutter Layer Detail (NEW — P-106)
    ├── Deep Architecture — PWA Role-Scoped Manifests (NEW — P-107)
    ├── Deep Architecture — Offline Sync Engine (NEW — P-108)
    ├── Deep Architecture — Security & Compliance (NEW — P-109)
    ├── Deep Architecture — Push Notification & Deep Linking (NEW — P-110)
    ├── Jira Execution Plan — Mobile (NEW — P-111)
    ├── To-Dos & Pendings (NEW — P-112)
    └── Open Questions for Ashwin (NEW — P-113)
```

**Total: 14 new Confluence pages** (1 parent + 13 children)

### A.2 Page Content Outlines

#### P-100: ForgeCircle Mobile Architecture (parent page)
- Brief overview of the mobile architecture initiative
- Links to all child pages
- Council verdict summary (UNANIMOUS APPROVE)
- Tech stack at a glance table
- Phase summary table with Jira epic links

#### P-101: Mobile Architecture — Index
- Navigation index for all mobile architecture pages
- Quick reference: tech stack, team, timeline, budget
- Link to Jira execution plan page
- Link to to-dos & pendings page

#### P-102: Part 1 — Overview, Tech Stack & PWA Strategy
- Source: `docs/mobile-architecture/part1_overview_techstack_pwa.md`
- Three-tier strategy: Flutter native (iOS+Android), PWA (enhanced React web), Web desktop (admin)
- Tech stack table (Flutter 3.x, Riverpod 3.x, Drift, GoRouter, etc.)
- PWA strategy (role-scoped manifests)
- Monorepo placement (apps/mobile)

#### P-103: Part 2 — Module-by-Module Feature Mapping
- Source: `docs/mobile-architecture/part2_module_feature_mapping.md`
- All 6 user roles (alumni, student, employer, admin, super_admin, placement_officer)
- 14 modules mapped with mobile-specific features
- Per-module: screens, offline capability, push notifications, deep links

#### P-104: Part 3 — Phased Build Plan, MVP Scope & Team
- Source: `docs/mobile-architecture/part3_build_plan_mvp_team.md`
- 5-phase plan (Phase 0-4)
- Recommended team: 1 senior Flutter dev + 1 mid Flutter dev + 1 part-time backend dev
- Budget estimates
- Risk assessment with mitigations
- Success metrics per phase

#### P-105: Comparison Verdict — Council + Research
- Source: `docs/mobile-architecture/comparison_verdict.md`
- MobileDevelopmentCouncil verdict (12 members, UNANIMOUS APPROVE)
- 8 additions from research (supafreeze, Riverpod 3.x, role-scoped PWA, slang, sync metadata, realtime-as-invalidation, WAL mode, FVM)
- 5 conditions from the council
- Unified tech stack table

#### P-106: Deep Architecture — Flutter Layer Detail (NEW CONTENT)
**This is a new deep-dive page. Content outline:**

1. **Project Structure**
   - `apps/mobile/` folder layout
   - `lib/` structure: `core/`, `features/`, `shared/`, `l10n/`, `main.dart`
   - Feature-first organization (not layer-first)
   - `core/`: `database/`, `network/`, `auth/`, `config/`, `constants/`, `errors/`, `theme/`, `router/`
   - `features/`: `auth/`, `dashboard/`, `directory/`, `jobs/`, `events/`, `groups/`, `mentorship/`, `messaging/`, `news/`, `profile/`, `notifications/`, `placement/`, `giving/`, `admin/`
   - Each feature: `data/` (models, repos, datasources), `domain/` (entities, usecases), `presentation/` (pages, widgets, providers)

2. **Riverpod 3.x Provider Graph**
   - `@riverpod` annotation + `riverpod_generator` setup
   - Provider hierarchy: AppProvider → AuthProvider → RoleProvider → FeatureProviders
   - `authProvider` (AsyncValue<AuthState>) — watches session
   - `roleProvider` (AsyncValue<UserRole>) — derives role from auth
   - `databaseProvider` (Drift database instance)
   - `supabaseProvider` (SupabaseClient instance)
   - `syncEngineProvider` (SyncEngine instance)
   - Per-feature providers: `jobsProvider`, `eventsProvider`, `directoryProvider`, etc.
   - Code generation: `dart run build_runner build`
   - Example provider code

3. **GoRouter Route Tree**
   - `/login` → LoginPage
   - `/signup` → SignupPage
   - `/dashboard` → RoleDashboardRedirect
   - `/alumni-dashboard` → AlumniDashboardPage
   - `/student-dashboard` → StudentDashboardPage
   - `/employer-dashboard` → EmployerDashboardPage
   - `/admin-dashboard` → AdminDashboardPage
   - `/directory` → DirectoryPage
   - `/directory/:id` → ProfileDetailPage
   - `/jobs` → JobsListPage
   - `/jobs/:id` → JobDetailPage
   - `/jobs/post` → JobPostPage (employer only)
   - `/events` → EventsListPage
   - `/events/:id` → EventDetailPage
   - `/groups` → GroupsListPage
   - `/groups/:id` → GroupDetailPage
   - `/mentorship` → MentorshipListPage
   - `/messaging` → ConversationsListPage
   - `/messaging/:id` → ChatPage
   - `/profile` → ProfilePage
   - `/profile/edit` → ProfileEditPage
   - `/notifications` → NotificationsListPage
   - `/placement` → PlacementListPage
   - `/giving` → GivingPage
   - `/admin/worklist` → AdminWorklistPage
   - Redirect logic: unauthenticated → /login, authenticated → role dashboard
   - ShellRoute with BottomNavigationBar for tab routes
   - GoRoute with NavigatorKey for push routes

4. **Drift Database Schema**
   - Database class: `ForgeCircleDatabase`
   - Tables: Users, Profiles, Jobs, JobApplications, Events, EventRegistrations, Groups, GroupMembers, MentorshipRelations, Messages, Conversations, Notifications, News, Contributions, Companies, PlacementDrives, SyncQueue
   - Sync metadata fields on all cached tables: `id`, `updatedAt`, `clientUpdatedAt`, `version`, `deletedAt`, `syncStatus`
   - SyncQueue table: `id`, `entityType`, `entityId`, `operation`, `payload`, `payloadHash`, `retryCount`, `nextRunAt`, `status`
   - DAOs (Data Access Objects) per feature
   - WAL mode + foreign keys + synchronous=NORMAL
   - `createInBackground` for UI thread isolation
   - Migration strategy (Drift schema migrations)

5. **Freezed + supafreeze Model Generation**
   - `supafreeze` config: connects to Supabase, fetches schema, generates `.supafreeze.dart`
   - `freezed` 3 + `json_serializable` for immutable models
   - Build pipeline: `supafreeze` → `build_runner build` → `.freezed.dart` + `.g.dart`
   - Example: `JobModel`, `EventModel`, `ProfileModel` with `fromJson`/`toJson`
   - Enum generation from PostgreSQL enums (sync_status, user_role, etc.)
   - Foreign key embedding (Job → Company, Event → EventRegistrations)

6. **FVM + Build Pipeline**
   - `.fvmrc` with Flutter 3.27+ pinned
   - `fvm flutter` commands in CI/CD
   - `pubspec.yaml` dependencies (full list)
   - `build_runner` for code generation
   - `dart format` + `dart analyze` in pre-commit
   - Codemagic `codemagic.yaml` config

7. **slang i18n Setup**
   - `lib/l10n/strings_en.yaml` and `lib/l10n/strings_hi.yaml`
   - Type-safe access: `t.dashboard.welcome`, `t.jobs.applyNow`
   - Plurals: `t.directory.members(count: 42)`
   - Code generation: `dart run slang`
   - Locale switching: `LocaleSettings.setLocale(AppLocale.hi)`

#### P-107: Deep Architecture — PWA Role-Scoped Manifests (NEW CONTENT)
**Content outline:**

1. **Manifest File Structure**
   - 6 manifest files: `alumni.webmanifest`, `student.webmanifest`, `employer.webmanifest`, `admin.webmanifest`, `placement.webmanifest`, `super-admin.webmanifest`
   - Each manifest: unique `id`, role-specific `name`, `short_name`, `scope`, `theme_color`, `icons`, `start_url`
   - W3C multi-apps explainer reference
   - Example manifest JSON for each role

2. **Service Worker Configuration**
   - `vite-plugin-pwa` with `injectRegister: 'auto'`
   - Workbox runtime caching strategies per role
   - Cache namespaces: `api-cache-alumni-v1`, `api-cache-employer-v1`, etc.
   - StaleWhileRevalidate for profile/directory data
   - NetworkFirst for jobs/events (fresh data preferred)
   - CacheFirst for images/avatars
   - Background sync for offline mutations

3. **Role Config Object**
   - `ROLE_CONFIG` map: role → cachedEndpoints, cachedPages, offlineQueues
   - Example for each of the 6 roles
   - Runtime role detection from JWT

4. **Install Prompt UX**
   - `beforeinstallprompt` event handling
   - Custom install banner per role
   - "Install ForgeCircle Alumni" vs "Install ForgeCircle Employer"
   - iOS Safari instructions (no beforeinstallprompt on iOS)
   - Dismissal tracking (don't show again for 7 days)

5. **Offline Fallback Page**
   - `/offline.html` — branded offline page
   - Shows cached data summary
   - "You're offline. Showing cached data."
   - Queue indicator (X actions pending sync)

6. **PWA → Native App Handoff**
   - If user has native app installed, deep links open in native app
   - If not, PWA handles the route
   - Universal Links + App Links configuration

#### P-108: Deep Architecture — Offline Sync Engine (NEW CONTENT)
**Content outline:**

1. **Sync Architecture**
   - Drift is primary data source for UI reads
   - Supabase Realtime triggers Drift cache invalidation (not direct UI updates)
   - SyncEngine class: `syncAll()`, `syncEntity()`, `processQueue()`, `resolveConflict()`
   - Flow diagram: UI ← Riverpod ← Drift ← SyncEngine ← Supabase

2. **SyncQueue Table Schema**
   - Full DDL for `sync_queue` table
   - Fields: id, entityType, entityId, operation, payload, payloadHash, retryCount, nextRunAt, status
   - Indexes on status, nextRunAt, entityType
   - Cleanup: delete completed entries older than 7 days

3. **Conflict Resolution Strategies**
   - **Last-write-wins** for: profile updates, group posts, event registrations
   - **Server-wins** for: job applications, payments, admin actions
   - **Merge** for: profile fields (non-conflicting fields merge automatically)
   - **Manual resolution** for: mentorship requests, group membership changes
   - Conflict detection: compare `version` field
   - Conflict logging: `sync_conflicts` table for audit

4. **Workmanager Background Sync**
   - `Workmanager().initialize()` with callback dispatcher
   - Periodic task: every 15 minutes, process sync queue
   - Constraints: network connected, battery not low
   - Backoff: exponential, 30s initial, 5 min max
   - Notification: "Syncing ForgeCircle data..." (optional)

5. **Realtime-as-Invalidation Pattern**
   - Supabase Realtime subscription per channel
   - On event: update Drift row → Riverpod reacts to Drift stream
   - Not: Supabase Realtime → UI directly
   - Resilience: if realtime disconnects, UI works from Drift cache
   - Reconnection: Supabase client auto-reconnects, then full sync

6. **WAL Mode + Crash Safety**
   - `PRAGMA journal_mode = WAL`
   - `PRAGMA synchronous = NORMAL`
   - `PRAGMA foreign_keys = ON`
   - `PRAGMA busy_timeout = 5000`
   - Explanation: WAL prevents corruption on app kill
   - Performance: WAL allows concurrent reads during writes

7. **Per-Module Offline Capability Matrix**
   - Table: Module | Read offline | Write offline | Sync strategy | Conflict resolution
   - Dashboard: read-only, refresh on reconnect
   - Directory: read offline, server-wins
   - Jobs: read offline, apply offline (queued), server-wins
   - Events: read offline, RSVP offline (queued), server-wins
   - Messaging: read offline, send offline (queued), last-write-wins
   - Profile: read+write offline, merge
   - Notifications: read offline, no write
   - Giving: read offline, donate online only (payment)

#### P-109: Deep Architecture — Security & Compliance (NEW CONTENT)
**Content outline:**

1. **Encrypted Local Database**
   - Drift + SQLCipher via `sqlcipher_flutter_libs`
   - Encryption key stored in `flutter_secure_storage` (Keychain on iOS, Keystore on Android)
   - Key rotation strategy
   - Database file location: app documents directory

2. **Secure Storage**
   - `flutter_secure_storage` for: auth tokens, encryption key, biometric key
   - iOS: Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
   - Android: EncryptedSharedPreferences (Jetpack Security) with Master Key in Keystore
   - No sensitive data in SharedPreferences or Hive

3. **Biometric Authentication**
   - `local_auth` package
   - Opt-in (not forced) — user enables in settings
   - Fallback to PIN/password if biometric fails
   - Biometric key stored in secure storage
   - Session timeout: 15 minutes, re-auth with biometric

4. **Certificate Pinning (Phase 4)**
   - `dio` with `IOHttpClientAdapter` + `SecurityContext`
   - Pin to Supabase SSL certificate SHA-256
   - Configurable (can disable for debugging)
   - Fail-closed: if pin mismatch, block request

5. **Screenshot Prevention**
   - iOS: `UITextField.isSecureTextEntry` hack on sensitive views
   - Android: `FLAG_SECURE` on sensitive activities
   - Applied to: profile (PII), messaging (private), payments, admin screens

6. **Jailbreak/Root Detection**
   - `jailbreak_root_detection` package
   - On detection: disable sensitive features, show warning
   - Don't crash — degrade gracefully

7. **Compliance Alignment**
   - **GDPR:** Data export, data deletion, consent management
   - **DPDP (India):** Data localization (Supabase region), consent, data fiduciary obligations
   - **FERPA:** Student records access control, audit logging
   - **App Store / Play Store:** Content moderation, report/block flows, age rating

8. **Content Moderation (App Store Requirement)**
   - Report user, report post, report message
   - Block user
   - Admin moderation queue (web + mobile read-only)
   - Auto-filter: profanity filter on user-generated content
   - App Store requirement: all UGC apps must have moderation

#### P-110: Deep Architecture — Push Notification & Deep Linking (NEW CONTENT)
**Content outline:**

1. **FCM + APNs Setup**
   - `firebase_messaging` package
   - iOS: APNs certificate in Firebase, `UNUserNotificationCenter` delegate
   - Android: FCM with notification channels (O+)
   - Notification channels: Default, Messages, Jobs, Events, Admin
   - Permission request: on first launch, after value demonstration

2. **10 Notification Types with Deep Links**
   - Table: Type | Title | Body | Deep Link | Channel | Priority
   - New message: `/messaging/:conversationId`
   - Job deadline: `/jobs/:jobId`
   - Event reminder: `/events/:eventId`
   - Mentorship request: `/mentorship/:requestId`
   - Group post: `/groups/:groupId`
   - Job application status: `/jobs/:jobId/applications/:appId`
   - Placement drive: `/placement/:driveId`
   - Admin action needed: `/admin/worklist`
   - News announcement: `/news/:articleId`
   - Contribution receipt: `/giving/:contributionId`

3. **Universal Links (iOS) + App Links (Android)**
   - iOS: `apple-app-site-association` JSON at `/.well-known/`
   - Android: `assetlinks.json` at `/.well-known/`
   - Both point to `forgecircle.app` domain
   - GoRouter deep link handler: `GoRouter.routerDelegate.initialRoutes`
   - Fallback: if app not installed, web app handles the route

4. **Rich Notifications**
   - Image: profile avatar for messages, company logo for jobs
   - Action buttons: "Accept" / "Decline" for mentorship requests
   - Action buttons: "View" / "Apply" for job alerts
   - iOS: Notification Service Extension for image loading
   - Android: `NotificationCompat.Builder` with `setStyle(BigPictureStyle)`

5. **Notification Preferences**
   - Per-type toggle in settings
   - Per-channel toggle (messages, jobs, events, admin)
   - Quiet hours: no notifications 10pm-7am (user configurable)
   - Default: all enabled except marketing

6. **Push Token Management**
   - Register token on login: `insert into push_tokens (user_id, token, platform)`
   - Unregister on logout: delete token
   - Token refresh: FCM tokens can rotate, handle `onTokenRefresh`
   - Multi-device: one user can have multiple tokens

#### P-111: Jira Execution Plan — Mobile
- Full Jira hierarchy (epics, stories, sub-tasks)
- All Jira work IDs (populated after Jira creation)
- Issue link map (Blocks, Relates)
- Label strategy (`devin-chain`, `mobile-arch`)
- Workflow status mapping
- `!next-task` orchestration config for mobile
- Readiness JQL filter

#### P-112: To-Dos & Pendings
- Confluence task lists (native checkbox format)
- Pending Ashwin decisions
- Pending manual actions (security handoff)
- Pending infrastructure setup
- Pending before Phase 0

#### P-113: Open Questions for Ashwin
- Confluence task lists
- 7 open questions from Part 3
- New questions from the verdict (8 additions)
- Architecture approval question

---

## Part B — Jira Issue Hierarchy

### B.1 Issue Count Estimate

| Type | Count |
|------|-------|
| Epic | 7 |
| Story | ~35 |
| Sub-task | ~150-180 |
| **Total** | **~190-220** |

### B.2 Epic 1: Mobile Architecture — Phase 0 (Foundation)

**Epic:** CIRCLE-359 — "Mobile Architecture — Phase 0 (Foundation)"
**Labels:** `devin-chain`, `mobile-arch`, `phase-0`
**Confluence ref:** P-104 (Part 3), P-106 (Flutter Layer Detail)

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-360 | Story | Flutter project setup (FVM, pubspec, folder structure) | CIRCLE-359 |
| CIRCLE-361 | Sub-task | Initialize Flutter project with FVM pinning (3.27+) | CIRCLE-360 |
| CIRCLE-362 | Sub-task | Set up Riverpod 3.x + @riverpod code generation | CIRCLE-360 |
| CIRCLE-363 | Sub-task | Set up GoRouter with role-based routing skeleton | CIRCLE-360 |
| CIRCLE-364 | Sub-task | Set up Drift database with sync metadata fields | CIRCLE-360 |
| CIRCLE-365 | Sub-task | Set up freezed 3 + json_serializable + supafreeze | CIRCLE-360 |
| CIRCLE-366 | Sub-task | Set up slang i18n (en, hi) | CIRCLE-360 |
| CIRCLE-367 | Sub-task | Set up Sentry + Firebase Crashlytics | CIRCLE-360 |
| CIRCLE-368 | Sub-task | Set up Codemagic CI/CD pipeline | CIRCLE-360 |
| CIRCLE-369 | Story | Supabase client integration | CIRCLE-359 |
| CIRCLE-370 | Sub-task | Configure supabase_flutter SDK | CIRCLE-369 |
| CIRCLE-371 | Sub-task | Implement auth (login, OTP, session management) | CIRCLE-369 |
| CIRCLE-372 | Sub-task | Implement biometric auth (local_auth, opt-in) | CIRCLE-369 |
| CIRCLE-373 | Sub-task | Implement secure token storage (flutter_secure_storage) | CIRCLE-369 |
| CIRCLE-374 | Story | Core design system | CIRCLE-359 |
| CIRCLE-375 | Sub-task | Material 3 theme + dark mode | CIRCLE-374 |
| CIRCLE-376 | Sub-task | Reusable widget library (cards, lists, sheets, dialogs) | CIRCLE-374 |
| CIRCLE-377 | Sub-task | Error/empty/loading state widgets | CIRCLE-374 |
| CIRCLE-378 | Story | Role resolution + navigation skeleton | CIRCLE-359 |
| CIRCLE-379 | Sub-task | Role detection from JWT claims | CIRCLE-378 |
| CIRCLE-380 | Sub-task | Bottom nav + drawer per role (6 roles) | CIRCLE-378 |
| CIRCLE-381 | Sub-task | Deep link handler (Universal Links + App Links) | CIRCLE-378 |
| CIRCLE-382 | Story | Content moderation foundation (App Store requirement) | CIRCLE-359 |
| CIRCLE-383 | Sub-task | Report user flow | CIRCLE-382 |
| CIRCLE-384 | Sub-task | Report post/message flow | CIRCLE-382 |
| CIRCLE-385 | Sub-task | Block user flow | CIRCLE-382 |

**Phase 0 total: 1 epic + 5 stories + 22 sub-tasks = 28 issues**

### B.3 Epic 2: Mobile Architecture — Phase 1 (Core Mobile Experience)

**Epic:** CIRCLE-386 — "Mobile Architecture — Phase 1 (Core Mobile Experience)"
**Labels:** `devin-chain`, `mobile-arch`, `phase-1`
**Confluence ref:** P-103 (Part 2), P-104 (Part 3)

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-387 | Story | Student/Alumni dashboard | CIRCLE-386 |
| CIRCLE-388 | Sub-task | ProfileCompletenessCard widget | CIRCLE-387 |
| CIRCLE-389 | Sub-task | JobDeadlineAlerts widget | CIRCLE-387 |
| CIRCLE-390 | Sub-task | MentorshipStatusCard widget | CIRCLE-387 |
| CIRCLE-391 | Sub-task | UpcomingEventsCard widget | CIRCLE-387 |
| CIRCLE-392 | Sub-task | PeopleYouMayKnowCard widget | CIRCLE-387 |
| CIRCLE-393 | Sub-task | NotificationsDigestCard widget | CIRCLE-387 |
| CIRCLE-394 | Story | Directory (alumni search + profile view) | CIRCLE-386 |
| CIRCLE-395 | Sub-task | Directory search with filters (batch, year, company, discipline) | CIRCLE-394 |
| CIRCLE-396 | Sub-task | Directory list with infinite scroll | CIRCLE-394 |
| CIRCLE-397 | Sub-task | Profile detail page (view-only) | CIRCLE-394 |
| CIRCLE-398 | Sub-task | Connect request flow | CIRCLE-394 |
| CIRCLE-399 | Sub-task | QR code profile sharing | CIRCLE-394 |
| CIRCLE-400 | Story | Jobs (browse + detail + apply) | CIRCLE-386 |
| CIRCLE-401 | Sub-task | Jobs list with filters (role, location, type, salary) | CIRCLE-400 |
| CIRCLE-402 | Sub-task | Job detail page (description, requirements, company info) | CIRCLE-403 |
| CIRCLE-403 | Sub-task | Job apply flow (resume select + cover letter + submit) | CIRCLE-400 |
| CIRCLE-404 | Sub-task | My applications list (status tracking) | CIRCLE-400 |
| CIRCLE-405 | Sub-task | Job save/bookmark | CIRCLE-400 |
| CIRCLE-406 | Sub-task | Job share (deep link) | CIRCLE-400 |
| CIRCLE-407 | Story | Events (browse + register) | CIRCLE-386 |
| CIRCLE-408 | Sub-task | Events list with filters (date, type, location) | CIRCLE-407 |
| CIRCLE-409 | Sub-task | Event detail page (description, agenda, attendees) | CIRCLE-407 |
| CIRCLE-410 | Sub-task | Event RSVP (register/unregister) | CIRCLE-407 |
| CIRCLE-411 | Sub-task | Event calendar sync (device calendar) | CIRCLE-407 |
| CIRCLE-412 | Sub-task | Event QR check-in | CIRCLE-407 |
| CIRCLE-413 | Story | Messaging (DM + realtime) | CIRCLE-386 |
| CIRCLE-414 | Sub-task | Conversations list | CIRCLE-413 |
| CIRCLE-415 | Sub-task | Chat page (messages, realtime) | CIRCLE-413 |
| CIRCLE-416 | Sub-task | Message input (text, emoji, attachments) | CIRCLE-413 |
| CIRCLE-417 | Sub-task | Voice messages (record + playback) | CIRCLE-413 |
| CIRCLE-418 | Sub-task | Typing indicators | CIRCLE-413 |
| CIRCLE-419 | Sub-task | Message search | CIRCLE-413 |
| CIRCLE-420 | Story | Notifications (push + in-app list) | CIRCLE-386 |
| CIRCLE-421 | Sub-task | Notifications list with filters | CIRCLE-420 |
| CIRCLE-422 | Sub-task | Push notification handling (FCM + APNs) | CIRCLE-420 |
| CIRCLE-423 | Sub-task | Notification deep link routing | CIRCLE-420 |
| CIRCLE-424 | Sub-task | Notification preferences (per-type toggle) | CIRCLE-420 |
| CIRCLE-425 | Story | Profile (view + edit + resume) | CIRCLE-386 |
| CIRCLE-426 | Sub-task | Profile view page (own profile) | CIRCLE-425 |
| CIRCLE-427 | Sub-task | Profile edit (photo, bio, experience, education) | CIRCLE-425 |
| CIRCLE-428 | Sub-task | Resume upload (PDF) | CIRCLE-425 |
| CIRCLE-429 | Sub-task | Profile completeness indicator | CIRCLE-425 |
| CIRCLE-430 | Story | Employer dashboard + job posting | CIRCLE-386 |
| CIRCLE-431 | Sub-task | Employer dashboard (active jobs, applications, stats) | CIRCLE-430 |
| CIRCLE-432 | Sub-task | Job posting form (title, description, requirements, salary) | CIRCLE-430 |
| CIRCLE-433 | Sub-task | Job edit/close | CIRCLE-430 |
| CIRCLE-434 | Story | Employer candidate pipeline (Kanban) | CIRCLE-386 |
| CIRCLE-435 | Sub-task | Kanban board (Applied → Screening → Interview → Offer → Hired) | CIRCLE-434 |
| CIRCLE-436 | Sub-task | Candidate detail view | CIRCLE-434 |
| CIRCLE-437 | Sub-task | Status update (drag-and-drop) | CIRCLE-434 |
| CIRCLE-438 | Sub-task | Candidate notes/rating | CIRCLE-434 |

**Phase 1 total: 1 epic + 8 stories + 41 sub-tasks = 50 issues**

### B.4 Epic 3: Mobile Architecture — Phase 2 (Engagement Modules)

**Epic:** CIRCLE-439 — "Mobile Architecture — Phase 2 (Engagement Modules)"
**Labels:** `devin-chain`, `mobile-arch`, `phase-2`

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-440 | Story | Groups (browse, join, feed, post) | CIRCLE-439 |
| CIRCLE-441 | Sub-task | Groups list with search | CIRCLE-440 |
| CIRCLE-442 | Sub-task | Group detail (feed, members, about) | CIRCLE-440 |
| CIRCLE-443 | Sub-task | Group post creation (text + image) | CIRCLE-440 |
| CIRCLE-444 | Sub-task | Group join/leave | CIRCLE-440 |
| CIRCLE-445 | Sub-task | Group post like/comment | CIRCLE-440 |
| CIRCLE-446 | Story | Mentorship (browse mentors, request, my mentors) | CIRCLE-439 |
| CIRCLE-447 | Sub-task | Mentor list with filters (expertise, industry) | CIRCLE-446 |
| CIRCLE-448 | Sub-task | Mentor profile view | CIRCLE-446 |
| CIRCLE-449 | Sub-task | Mentorship request flow | CIRCLE-446 |
| CIRCLE-450 | Sub-task | My mentorships (as mentee + as mentor) | CIRCLE-446 |
| CIRCLE-451 | Sub-task | Mentorship session scheduling | CIRCLE-446 |
| CIRCLE-452 | Story | News (browse, read) | CIRCLE-439 |
| CIRCLE-453 | Sub-task | News list with categories | CIRCLE-452 |
| CIRCLE-454 | Sub-task | News article reader | CIRCLE-452 |
| CIRCLE-455 | Sub-task | News share (deep link) | CIRCLE-452 |
| CIRCLE-456 | Story | Placement drives (student view) | CIRCLE-439 |
| CIRCLE-457 | Sub-task | Placement drive list | CIRCLE-456 |
| CIRCLE-458 | Sub-task | Drive detail (eligibility, rounds, schedule) | CIRCLE-456 |
| CIRCLE-459 | Sub-task | Drive registration | CIRCLE-456 |
| CIRCLE-460 | Story | Admin worklist (quick approvals) | CIRCLE-439 |
| CIRCLE-461 | Sub-task | Admin worklist (pending approvals) | CIRCLE-460 |
| CIRCLE-462 | Sub-task | Quick approve/reject | CIRCLE-460 |
| CIRCLE-463 | Sub-task | Admin alerts (push) | CIRCLE-460 |
| CIRCLE-464 | Story | Placement officer drive management | CIRCLE-439 |
| CIRCLE-465 | Sub-task | Drive creation | CIRCLE-464 |
| CIRCLE-466 | Sub-task | Student eligibility check | CIRCLE-464 |
| CIRCLE-467 | Sub-task | Drive analytics (attendance, results) | CIRCLE-464 |

**Phase 2 total: 1 epic + 6 stories + 22 sub-tasks = 29 issues**

### B.5 Epic 4: Mobile Architecture — Phase 3 (PWA + Offline)

**Epic:** CIRCLE-468 — "Mobile Architecture — Phase 3 (PWA + Offline)"
**Labels:** `devin-chain`, `mobile-arch`, `phase-3`

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-469 | Story | PWA role-scoped manifests (6 manifests) | CIRCLE-468 |
| CIRCLE-470 | Sub-task | Create alumni.webmanifest | CIRCLE-469 |
| CIRCLE-471 | Sub-task | Create student.webmanifest | CIRCLE-469 |
| CIRCLE-472 | Sub-task | Create employer.webmanifest | CIRCLE-469 |
| CIRCLE-473 | Sub-task | Create admin.webmanifest | CIRCLE-469 |
| CIRCLE-474 | Sub-task | Create placement.webmanifest | CIRCLE-469 |
| CIRCLE-475 | Sub-task | Create super-admin.webmanifest | CIRCLE-469 |
| CIRCLE-476 | Story | PWA service worker + Workbox caching | CIRCLE-468 |
| CIRCLE-477 | Sub-task | Configure vite-plugin-pwa | CIRCLE-476 |
| CIRCLE-478 | Sub-task | Role-scoped cache namespaces | CIRCLE-476 |
| CIRCLE-479 | Sub-task | Runtime caching strategies (StaleWhileRevalidate, NetworkFirst, CacheFirst) | CIRCLE-476 |
| CIRCLE-480 | Story | PWA offline fallback + install prompt | CIRCLE-468 |
| CIRCLE-481 | Sub-task | Offline fallback page (/offline.html) | CIRCLE-480 |
| CIRCLE-482 | Sub-task | Custom install banner per role | CIRCLE-480 |
| CIRCLE-483 | Sub-task | iOS Safari install instructions | CIRCLE-480 |
| CIRCLE-484 | Story | Full offline sync engine | CIRCLE-468 |
| CIRCLE-485 | Sub-task | SyncEngine class (syncAll, syncEntity, processQueue) | CIRCLE-484 |
| CIRCLE-486 | Sub-task | Conflict resolution (last-write-wins, server-wins, merge) | CIRCLE-484 |
| CIRCLE-487 | Sub-task | SyncQueue processing | CIRCLE-484 |
| CIRCLE-488 | Sub-task | Realtime-as-invalidation integration | CIRCLE-484 |
| CIRCLE-489 | Story | Background sync via Workmanager | CIRCLE-468 |
| CIRCLE-490 | Sub-task | Workmanager initialization | CIRCLE-489 |
| CIRCLE-491 | Sub-task | Periodic sync task (every 15 min) | CIRCLE-489 |
| CIRCLE-492 | Sub-task | Sync notification (optional) | CIRCLE-489 |
| CIRCLE-493 | Story | Offline queue for approvals/messages | CIRCLE-468 |
| CIRCLE-494 | Sub-task | Offline message queue | CIRCLE-493 |
| CIRCLE-495 | Sub-task | Offline approval queue | CIRCLE-493 |
| CIRCLE-496 | Sub-task | Queue status indicator in UI | CIRCLE-493 |

**Phase 3 total: 1 epic + 6 stories + 22 sub-tasks = 29 issues**

### B.6 Epic 5: Mobile Architecture — Phase 4 (Hardening + Launch)

**Epic:** CIRCLE-497 — "Mobile Architecture — Phase 4 (Hardening + Launch)"
**Labels:** `devin-chain`, `mobile-arch`, `phase-4`

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-498 | Story | Certificate pinning (configurable) | CIRCLE-497 |
| CIRCLE-499 | Sub-task | Dio + SecurityContext pinning | CIRCLE-498 |
| CIRCLE-500 | Sub-task | Configurable pin (disable for debugging) | CIRCLE-498 |
| CIRCLE-501 | Story | Jailbreak/root detection | CIRCLE-497 |
| CIRCLE-502 | Sub-task | jailbreak_root_detection integration | CIRCLE-501 |
| CIRCLE-503 | Sub-task | Graceful degradation on detection | CIRCLE-501 |
| CIRCLE-504 | Story | Screenshot prevention on sensitive screens | CIRCLE-497 |
| CIRCLE-505 | Sub-task | iOS isSecureTextEntry hack | CIRCLE-504 |
| CIRCLE-506 | Sub-task | Android FLAG_SECURE | CIRCLE-504 |
| CIRCLE-507 | Story | Accessibility audit (VoiceOver/TalkBack) | CIRCLE-497 |
| CIRCLE-508 | Sub-task | Semantic labels audit (all screens) | CIRCLE-507 |
| CIRCLE-509 | Sub-task | VoiceOver testing (iOS) | CIRCLE-507 |
| CIRCLE-510 | Sub-task | TalkBack testing (Android) | CIRCLE-510 |
| CIRCLE-511 | Sub-task | Dynamic type / font scaling | CIRCLE-507 |
| CIRCLE-512 | Story | App Store + Play Store submission | CIRCLE-497 |
| CIRCLE-513 | Sub-task | App Store listing (screenshots, description, ASO) | CIRCLE-512 |
| CIRCLE-514 | Sub-task | Play Store listing (screenshots, description, ASO) | CIRCLE-512 |
| CIRCLE-515 | Sub-task | Privacy policy + terms of service URLs | CIRCLE-512 |
| CIRCLE-516 | Sub-task | Age rating questionnaire | CIRCLE-512 |
| CIRCLE-517 | Story | Deprecate ForgeCircle-Android Kotlin skeleton | CIRCLE-497 |
| CIRCLE-518 | Sub-task | Remove ForgeCircle-Android from CI/CD | CIRCLE-517 |
| CIRCLE-519 | Sub-task | Archive ForgeCircle-Android folder | CIRCLE-517 |
| CIRCLE-520 | Story | Performance profiling on low-end devices | CIRCLE-497 |
| CIRCLE-521 | Sub-task | Profile on $100 Android phone (2GB RAM) | CIRCLE-520 |
| CIRCLE-522 | Sub-task | Profile on iPhone SE (2020) | CIRCLE-520 |
| CIRCLE-523 | Sub-task | Optimize jank (DevTools timeline) | CIRCLE-520 |
| CIRCLE-524 | Sub-task | Bundle size optimization | CIRCLE-520 |

**Phase 4 total: 1 epic + 7 stories + 20 sub-tasks = 28 issues**

### B.7 Epic 6: Mobile Architecture — Workflow & Lifecycle Validation

**Epic:** CIRCLE-525 — "Mobile Architecture — Workflow & Lifecycle Validation"
**Labels:** `devin-chain`, `mobile-arch`, `validation`

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-526 | Task | Validation governance and reporting | CIRCLE-525 |
| CIRCLE-527 | Task | Role-module lifecycle matrix (mobile) | CIRCLE-525 |
| CIRCLE-528 | Task | Notification coverage governance (mobile) | CIRCLE-525 |
| CIRCLE-529 | Task | Cross-tenant test governance (mobile) | CIRCLE-525 |
| CIRCLE-530 | Task | Evidence review and sign-off | CIRCLE-525 |
| CIRCLE-531 | Task | Release readiness tracking | CIRCLE-525 |

**Validation total: 1 epic + 6 tasks = 7 issues**

### B.8 Epic 7: Mobile Architecture — PWA Enhancement (Web)

**Epic:** CIRCLE-532 — "Mobile Architecture — PWA Enhancement (Web)"
**Labels:** `devin-chain`, `mobile-arch`, `pwa`

| Key | Type | Summary | Parent |
|-----|------|---------|--------|
| CIRCLE-533 | Story | Mobile-optimize admin/placement dashboards for read/approve | CIRCLE-532 |
| CIRCLE-534 | Sub-task | Responsive admin dashboard | CIRCLE-533 |
| CIRCLE-535 | Sub-task | Responsive placement dashboard | CIRCLE-533 |
| CIRCLE-536 | Sub-task | Touch-friendly admin controls | CIRCLE-533 |
| CIRCLE-537 | Story | PWA → Native app handoff | CIRCLE-532 |
| CIRCLE-538 | Sub-task | apple-app-site-association | CIRCLE-537 |
| CIRCLE-539 | Sub-task | assetlinks.json | CIRCLE-537 |
| CIRCLE-540 | Sub-task | Deep link fallback logic | CIRCLE-537 |

**PWA Enhancement total: 1 epic + 2 stories + 6 sub-tasks = 9 issues**

### B.9 Issue Link Map

**Blocks links (phase ordering):**
- CIRCLE-359 (Phase 0) Blocks CIRCLE-386 (Phase 1)
- CIRCLE-386 (Phase 1) Blocks CIRCLE-439 (Phase 2)
- CIRCLE-439 (Phase 2) Blocks CIRCLE-468 (Phase 3)
- CIRCLE-468 (Phase 3) Blocks CIRCLE-497 (Phase 4)
- CIRCLE-497 (Phase 4) Blocks CIRCLE-525 (Validation)

**Relates links (cross-module dependencies):**
- CIRCLE-413 (Messaging) Relates CIRCLE-420 (Notifications) — messaging needs push
- CIRCLE-400 (Jobs) Relates CIRCLE-430 (Employer dashboard) — jobs need employer side
- CIRCLE-407 (Events) Relates CIRCLE-412 (QR check-in) — events need check-in
- CIRCLE-446 (Mentorship) Relates CIRCLE-420 (Notifications) — mentorship needs push
- CIRCLE-484 (Offline sync) Relates CIRCLE-413 (Messaging) — messaging needs offline
- CIRCLE-484 (Offline sync) Relates CIRCLE-400 (Jobs) — jobs need offline apply
- CIRCLE-382 (Content moderation) Relates CIRCLE-440 (Groups) — groups need moderation
- CIRCLE-382 (Content moderation) Relates CIRCLE-413 (Messaging) — messaging needs moderation

**Relates links (existing work):**
- CIRCLE-359 (Phase 0) Relates CIRCLE-300 (V2 Multi-Tenant Architecture) — mobile builds on V2
- CIRCLE-369 (Supabase client) Relates CIRCLE-249 (P0 security) — mobile uses hardened backend

### B.10 Grand Total

| Phase | Epic | Stories | Sub-tasks | Tasks | Total |
|-------|------|---------|-----------|-------|-------|
| Phase 0 | 1 | 5 | 22 | 0 | 28 |
| Phase 1 | 1 | 8 | 41 | 0 | 50 |
| Phase 2 | 1 | 6 | 22 | 0 | 29 |
| Phase 3 | 1 | 6 | 22 | 0 | 29 |
| Phase 4 | 1 | 7 | 20 | 0 | 28 |
| Validation | 1 | 0 | 0 | 6 | 7 |
| PWA Enhancement | 1 | 2 | 6 | 0 | 9 |
| **Total** | **7** | **34** | **133** | **6** | **180** |

**Issue key range: CIRCLE-359 through CIRCLE-540 (180 issues)**

---

## Part C — Cross-Linking Strategy

### C.1 Confluence → Jira

Each Confluence page includes a "Jira Work Items" table at the bottom:

**Example (P-104 Part 3 — Phased Build Plan):**
```
| Phase | Epic | Stories | Sub-tasks |
|-------|------|---------|-----------|
| Phase 0 | CIRCLE-359 | CIRCLE-360, 369, 374, 378, 382 | CIRCLE-361–385 |
| Phase 1 | CIRCLE-386 | CIRCLE-387, 394, 400, 407, 413, 420, 425, 430, 434 | CIRCLE-388–438 |
| Phase 2 | CIRCLE-439 | CIRCLE-440, 446, 452, 456, 460, 464 | CIRCLE-441–467 |
| Phase 3 | CIRCLE-468 | CIRCLE-469, 476, 480, 484, 489, 493 | CIRCLE-470–496 |
| Phase 4 | CIRCLE-497 | CIRCLE-498, 501, 504, 507, 512, 517, 520 | CIRCLE-499–524 |
| Validation | CIRCLE-525 | — | CIRCLE-526–531 (Tasks) |
| PWA | CIRCLE-532 | CIRCLE-533, 537 | CIRCLE-534–540 |
```

### C.2 Jira → Confluence

Each Jira epic description includes:
```
Confluence Reference:
- Architecture: [Part 1 — Overview](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/P-102)
- Module Mapping: [Part 2 — Module Feature Mapping](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/P-103)
- Build Plan: [Part 3 — Phased Build Plan](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/P-104)
- Verdict: [Comparison Verdict](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/P-105)
- Deep Dive: [Flutter Layer Detail](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/P-106)
```

Each Jira story/sub-task description includes a link to the relevant deep-dive page.

### C.3 Jira → Jira (Issue Links)

Created after all issues exist, via REST API:
- 6 `Blocks` links (phase ordering)
- 8 `Relates` links (cross-module dependencies)
- 2 `Relates` links (existing work)

**Total: 16 issue links**

---

## Part D — Workflow Integration

### D.1 Labels

All 180 issues get:
- `devin-chain` — enables `!next-task` orchestration
- `mobile-arch` — mobile architecture filter

Phase epics also get:
- `phase-0`, `phase-1`, `phase-2`, `phase-3`, `phase-4`, `validation`, `pwa`

### D.2 Status Mapping

All issues start in `To Do` (status 10025).

The `!next-task` playbook transitions:
- To Do → In Progress (transition 21) when Devin picks up
- In Progress → In Review (transition 31) when evidence is attached
- In Review → Done (transition 41) when gates pass

### D.3 Readiness JQL

```jql
project = CIRCLE 
AND labels = devin-chain 
AND labels = mobile-arch 
AND status = "To Do" 
AND NOT labels = devin-claimed 
ORDER BY key ASC
```

### D.4 Ordering Algorithm (from existing playbook)

1. **Child-first:** Sub-tasks before their parent Story/Task
2. **Linked order:** If A Blocks B, A must be Done before B starts
3. **Epic order:** Phase 0 before Phase 1, etc.

---

## Part E — To-Dos & Pendings (Confluence Page P-112)

### E.1 Pending Ashwin Decisions

- [ ] Video calls: Jitsi (self-hosted) vs Agora (paid) vs Zoom SDK?
- [ ] Analytics: Firebase Analytics vs Amplitude vs PostHog?
- [ ] Crash reporting: Sentry vs Firebase Crashlytics (or both)?
- [ ] Localization: English + Hindi for launch, or English only?
- [ ] Payments: In-app purchases (Apple's 30%) or web payment redirect?
- [ ] Team: India, US, or hybrid?
- [ ] Timeline: 8-week MVP acceptable, or need faster?
- [ ] Apple Developer Program enrollment ($99/year) — when?
- [ ] Google Play Console enrollment ($25 one-time) — when?
- [ ] Firebase project setup (for FCM/APNs) — when?
- [ ] Codemagic CI/CD account setup — when?

### E.2 Pending Manual Actions (Security Handoff)

- [ ] Run `20260723_140000_chunk_v_realtime_authorization.sql` via Dashboard SQL Editor
- [ ] Disable Realtime "Allow public access" in Dashboard settings
- [ ] Enable "Leaked password protection" in Auth settings

### E.3 Pending Before Phase 0

- [ ] Confirm unified architecture (this comparison verdict)
- [ ] Update Part 1-3 docs with the 8 additions from the verdict
- [ ] Create Flutter project foundation (apps/mobile)
- [ ] Apply realtime RLS migration (manual Dashboard action)
- [ ] Set up Apple Developer Program
- [ ] Set up Google Play Console
- [ ] Set up Firebase project
- [ ] Set up Codemagic account

### E.4 Pending Before Phase 1

- [ ] Phase 0 complete (all 28 issues Done)
- [ ] Realtime RLS migration applied
- [ ] Push notification infrastructure (FCM + APNs) configured
- [ ] Test flight / internal testing track set up

### E.5 Pending Before Phase 3

- [ ] Phase 2 complete
- [ ] PWA vite-plugin-pwa installed in apps/web
- [ ] Role config object defined

### E.6 Pending Before Phase 4

- [ ] Phase 3 complete
- [ ] App Store Connect account active
- [ ] Play Console account active
- [ ] Privacy policy URL live
- [ ] Terms of service URL live

---

## Part F — Execution Sequence (When Approved)

### Step 1: Confluence Pages (P-100 through P-113)
- Create 14 Confluence pages via `atlassian` MCP `createConfluencePage` tool
- One at a time (not bulk — MCP is fine for single page creation)
- Order: P-100 (parent) first, then P-101 through P-113
- Content: Convert markdown from `docs/mobile-architecture/` to Confluence HTML format
- For deep-dive pages (P-106 through P-110): Write new content based on the outlines above

### Step 2: Jira Issues (CIRCLE-359 through CIRCLE-540)
- Create 180 issues via **Jira Cloud REST API directly** (per AGENTS.md rule)
- Python script: `scripts/create_mobile_jira_issues.py`
- Reads credentials from `~/.atlassian_credentials`
- Creates issues sequentially with parent fields
- 429 backoff, small delay every ~5 calls
- Adds labels (`devin-chain`, `mobile-arch`, phase labels)
- Outputs mapping file: `scripts/mobile_jira_mapping.json`

### Step 3: Issue Links
- Create 16 issue links via REST API
- 6 Blocks links (phase ordering)
- 8 Relates links (cross-module dependencies)
- 2 Relates links (existing work)

### Step 4: Cross-Linking
- Update Confluence pages (P-104, P-111) with Jira work ID tables
- Update Jira epic descriptions with Confluence page links
- Update Jira story descriptions with relevant deep-dive page links

### Step 5: To-Dos & Pendings
- Populate P-112 with Confluence native task lists
- Populate P-113 with open questions

### Step 6: Update ForgeCircle Home Page
- Add "Mobile Architecture" section to the homepage (426094)
- Link to P-100 (parent page)

### Step 7: Cleanup
- Delete `scripts/create_mobile_jira_issues.py` (temporary)
- Delete `scripts/mobile_jira_mapping.json` (temporary)
- Commit any repo changes

---

## Part G — Rollback Plan

### Confluence Rollback
- Each Confluence page can be deleted individually
- Parent page deletion prompts to move children first
- No data loss risk — pages are self-contained

### Jira Rollback
- Bulk delete via JQL: `project = CIRCLE AND labels = mobile-arch`
- Jira Cloud allows bulk delete from the issue navigator
- Issue links are automatically removed when issues are deleted
- No impact on existing CIRCLE issues (CIRCLE-1 through CIRCLE-358)

### Repo Rollback
- No repo files are modified during this execution
- Only temporary scripts are created and deleted
- `git status` should show no changes after execution

---

## Part H — Evidence & Verification

After execution, verify:
1. **Confluence:** 14 new pages exist under FO space, parented to P-100
2. **Jira:** 180 new issues exist (CIRCLE-359 through CIRCLE-540), all labeled `devin-chain` + `mobile-arch`
3. **Links:** 16 issue links exist (6 Blocks + 10 Relates)
4. **Cross-links:** Confluence pages reference Jira keys, Jira descriptions reference Confluence URLs
5. **To-dos:** P-112 has Confluence task lists with checkboxes
6. **Homepage:** ForgeCircle Home (426094) links to P-100

Verification JQL:
```jql
project = CIRCLE AND labels = mobile-arch ORDER BY key ASC
```
Expected: 180 issues

Verification CQL:
```
space = FO AND ancestor = "P-100"
```
Expected: 13 child pages

---

*Generated: 2026-07-23 | Pending Ashwin's approval before execution*
