# ForgeCircle Mobile Architecture — Part 1: Overview, Tech Stack & PWA Strategy

**Date:** 2026-07-23
**Decision:** Flutter for native iOS + Android, PWA for web-mobile
**Personas consulted:** FounderCTO, FlutterEngineer, ProductManager, MVPScopeDefiner, AppArchitectureSelectionFramework

---

## 1. Strategic Context

### What ForgeCircle Is Today

ForgeCircle is an **alumni-student-employer placement platform** for educational institutions. The web app (React/Vite) is feature-complete with 10+ modules, 6 user roles, 30+ Supabase tables, 15 edge functions, and 29 realtime subscriptions.

**Current state:**
- Web app: ~72% complete (React + Vite + Supabase) — core features functional, gaps in mentorship (46%), compliance (40%), analytics (50%). See README.md for module-by-module status. Not yet production-ready.
- Android app: Kotlin skeleton (empty, unused Room DB, online-only) — to be deprecated
- iOS app: Does not exist
- PWA: Does not exist (has push notification service worker only)
- Backend: Supabase (Postgres + Auth + Realtime + Storage + Edge Functions)

### Why Mobile Matters

ForgeCircle's core users — students and alumni — are mobile-first. They need:
- Push notifications for job alerts, mentorship requests, placement drives
- Quick access to messages and directory on the go
- Event registration and calendar integration
- Resume updates and job applications from anywhere

Employers and placement officers need mobile for:
- Candidate pipeline management on the go
- Interview scheduling and feedback
- Drive management and applicant tracking

Admin functions (content moderation, analytics, user management) remain primarily desktop — but key approval actions should be mobile-accessible.

---

## 2. Architecture Decision: Three-Tier Mobile Strategy

### Tier 1: Flutter Native App (iOS + Android)

```
┌─────────────────────────────────────────────────┐
│              Flutter App (Dart)                  │
│  Single codebase → iOS + Android binaries        │
├─────────────────────────────────────────────────┤
│  Presentation: Flutter widgets + Material 3      │
│  State: Riverpod (type-safe, testable)           │
│  Navigation: GoRouter (deep linking, web support)│
│  Local DB: Drift (encrypted, reactive, offline)  │
│  Auth: Supabase Auth + local_auth (biometric)    │
│  Network: Supabase SDK + dio (REST fallback)     │
│  Realtime: Supabase Realtime + push (FCM/APNs)   │
│  Storage: Supabase Storage + local caching       │
├─────────────────────────────────────────────────┤
│              Supabase Backend                    │
│  Postgres + RLS + Edge Functions + Realtime      │
└─────────────────────────────────────────────────┘
```

**Why Flutter over React Native:**
- Better performance (compiled to native ARM, no JS bridge)
- Superior offline support (Drift is more mature than WatermelonDB)
- Consistent UI across platforms (Material 3 + Cupertino)
- Strong typing (Dart sound null safety)
- Better animation support (important for dashboards/cards)
- Google backing, stable release cycle
- Single language (Dart) vs JS/TS + native bridging

**Why not keep Kotlin + add Swift:**
- Two codebases = 2x development cost
- Two teams or one team splitting time
- Slower feature parity between platforms
- The current Kotlin app is an empty skeleton — no sunk cost

### Tier 2: PWA (Progressive Web App)

```
┌─────────────────────────────────────────────────┐
│              PWA (React + Vite)                  │
│  Same web app + manifest + service worker        │
├─────────────────────────────────────────────────┤
│  Shell: Existing React app (no rewrite)          │
│  Offline: Workbox (cache API + background sync)  │
│  Install: Web App Manifest (installable)         │
│  Push: Existing FCM service worker               │
│  Storage: IndexedDB (via Dexie or idb-keyval)    │
├─────────────────────────────────────────────────┤
│              Supabase Backend                    │
│  Same backend — shared with Flutter + web        │
└─────────────────────────────────────────────────┘
```

**PWA serves as:**
1. **Zero-install fallback** — users who don't want to download an app
2. **Low-end device access** — users on older phones with limited storage
3. **Shareable links** — open a profile/job/event directly in browser
4. **Admin desktop** — admin functions stay on the PWA/web (not in Flutter app)

### Tier 3: Web Desktop (Existing)

The existing React web app remains the primary interface for:
- Admin console (all admin/super_admin functions)
- Content moderation worklist
- Analytics dashboards
- Data tools (CSV import/export, data verification)
- Email template editor
- Platform settings

---

## 3. Tech Stack Detail

### Flutter App

| Layer | Technology | Why |
|-------|-----------|-----|
| **Framework** | Flutter 3.x (stable channel) | Cross-platform, compiled, Google-backed |
| **Language** | Dart 3.x | Sound null safety, AOT compilation, strong typing |
| **State Management** | Riverpod 2.x | Compile-safe, testable, no BuildContext dependency |
| **Navigation** | GoRouter | Declarative routing, deep linking, web support |
| **Local Database** | Drift (formerly Moor) | Type-safe SQLite, reactive streams, encrypted via SQLCipher |
| **HTTP Client** | Dio + Supabase Flutter SDK | Supabase for auth/realtime/DB, Dio for edge functions |
| **Authentication** | Supabase Auth + local_auth | Email/password, OAuth, biometric unlock |
| **Push Notifications** | firebase_messaging + apns | FCM for Android, APNs for iOS |
| **Local Storage** | flutter_secure_storage | Encrypted key-value (tokens, biometric keys) |
| **Image Loading** | cached_network_image | Memory-efficient image caching |
| **Calendar** | device_calendar + table_calendar | Native calendar sync, in-app calendar view |
| **File Picking** | file_picker + image_picker | Resume upload, profile photo, attachments |
| **PDF Viewing** | syncfusion_flutter_pdfviewer | Offer letters, resources |
| **Video Calls** | jitsi_meet_flutter_sdk | Mentorship sessions (embedded Jitsi) |
| **Charts** | fl_chart + syncfusion_charts | Dashboards, analytics, placement reports |
| **Testing** | flutter_test + integration_test | Unit, widget, integration tests |
| **CI/CD** | Codemagic or GitHub Actions | Auto-build, sign, deploy to App Store + Play Store |

### PWA Additions (to existing React app)

| Layer | Technology | Why |
|-------|-----------|-----|
| **Manifest** | vite-plugin-pwa | Auto-generate manifest + service worker |
| **Offline Cache** | Workbox (via vite-plugin-pwa) | Runtime caching, background sync |
| **Install Prompt** | beforeinstallprompt event | Add to home screen |
| **Push** | Existing FCM service worker | Already implemented |
| **Local Storage** | IndexedDB (via idb-keyval) | Offline data persistence |
| **Responsive** | Existing Tailwind CSS + responsive breakpoints | Already mobile-responsive |

---

## 4. PWA Strategy Per Role

The PWA is a **single app** with role-based routing — not separate PWAs per role. The same `/login` → role detection → role-specific dashboard flow works for all roles.

### PWA Feature Access by Role

| Role | PWA Access Level | Key PWA Features |
|------|-----------------|------------------|
| **Student** | Full | Dashboard, jobs, events, mentorship, messages, groups, notifications |
| **Alumni** | Full | Dashboard, directory, jobs (refer), mentorship (mentor), messages, groups, contributions |
| **Employer** | Full | Dashboard, job postings, candidate pipeline, messages, events, company profile |
| **Placement Officer** | Full | Dashboard, drives, companies, applicants, reports, messages |
| **Admin** | Limited | Dashboard, worklist approvals, user management (basic), notifications |
| **Super Admin** | Limited | Dashboard, access control, feature flags, support tickets, notifications |

**Admin/Super Admin PWA is intentionally limited** — heavy admin functions (analytics, data tools, email templates, platform settings) remain desktop-only. The PWA gives admins mobile access to **time-sensitive approvals** only.

---

## 5. Shared Backend (No Changes Needed)

The Supabase backend serves all three tiers identically:

```
                    ┌──────────────┐
                    │   Supabase   │
                    │  (Postgres)  │
                    └──────┬───────┘
                           │
           ┌───────────────┼───────────────┐
           │               │               │
    ┌──────┴──────┐ ┌──────┴──────┐ ┌──────┴──────┐
    │  Flutter    │ │    PWA      │ │  Web Desktop│
    │  (iOS+Android)│ │  (React)   │ │  (React)    │
    └─────────────┘ └─────────────┘ └─────────────┘
```

**What's shared:**
- Postgres tables + RLS policies (all 30+ tables)
- Edge functions (all 15 functions)
- Realtime subscriptions (all 29 channels)
- Auth (Supabase Auth — same JWT works everywhere)
- Storage (Supabase Storage — same buckets)
- Push notifications (FCM tokens registered per device)

**What's different per tier:**
- Local caching strategy (Drift vs IndexedDB vs none)
- UI components (Flutter widgets vs React components)
- Navigation pattern (GoRouter vs React Router)
- Biometric auth (Flutter only — `local_auth`)

---

## 6. Repository Structure

```
forgecircle/
├── apps/
│   ├── web/              ← Existing React app (becomes PWA + desktop)
│   ├── landing/          ← Existing Next.js landing page
│   └── reports/          ← Evidence/report output
├── mobile/               ← NEW: Flutter app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart                    ← App shell + router config
│   │   ├── core/
│   │   │   ├── config/                 ← Environment config
│   │   │   ├── constants/              ← App constants
│   │   │   ├── errors/                 ← Error handling
│   │   │   ├── network/                ← Supabase client, dio
│   │   │   ├── storage/                ← Drift database, secure storage
│   │   │   ├── auth/                   ← Auth state, biometric, session
│   │   │   ├── theme/                  ← Material 3 theme, dark mode
│   │   │   └── utils/                  ← Shared utilities
│   │   ├── features/
│   │   │   ├── auth/                   ← Login, signup, OTP, biometric
│   │   │   ├── dashboard/              ← Role-specific dashboards
│   │   │   ├── directory/              ← Alumni directory
│   │   │   ├── jobs/                   ← Job listings, applications, pipeline
│   │   │   ├── events/                 ← Events, registrations, calendar
│   │   │   ├── groups/                 ← Groups, posts, announcements
│   │   │   ├── mentorship/             ← Mentor matching, sessions
│   │   │   ├── messaging/              ← DM, group chat, realtime
│   │   │   ├── placement/              ← Drives, companies, applicants
│   │   │   ├── news/                   ← News feed, articles
│   │   │   ├── profile/                ← Profile, resume, settings
│   │   │   ├── notifications/          ← Push, in-app notifications
│   │   │   ├── contributions/          ← Alumni giving, campaigns
│   │   │   └── company/                ← Employer company profile
│   │   ├── shared/
│   │   │   ├── widgets/                ← Reusable widgets (cards, lists, etc.)
│   │   │   ├── layouts/                ← Scaffold, drawer, bottom nav
│   │   │   └── models/                 ← Shared data models
│   │   └── l10n/                       ← Localization (en, hi, etc.)
│   ├── test/                           ← Unit + widget tests
│   ├── integration_test/               ← Integration tests
│   ├── android/                        ← Android-specific config
│   ├── ios/                            ← iOS-specific config
│   ├── pubspec.yaml                    ← Flutter dependencies
│   └── README.md
├── packages/             ← Shared packages (future)
├── supabase/             ← Shared backend (existing)
├── pnpm-workspace.yaml
├── turbo.json
└── package.json
```

**Key principle:** Feature-first folder structure. Each feature is self-contained with its own data, domain, and presentation layers. This enables parallel development by multiple engineers.

---

## 7. Flutter App Architecture (Clean Architecture + Feature-First)

```
┌──────────────────────────────────────────────────────┐
│                  Presentation Layer                   │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐    │
│  │ Widgets │ │ Screens │ │ Dialogs │ │ Sheets  │    │
│  └────┬────┘ └────┬────┘ └────┬────┘ └────┬────┘    │
│       └───────────┴───────────┴───────────┘          │
│                      │                               │
│              ┌───────┴───────┐                       │
│              │  Controllers   │                       │
│              │  (Riverpod     │                       │
│              │  Notifiers)    │                       │
│              └───────┬───────┘                       │
├──────────────────────┼───────────────────────────────┤
│              Domain Layer                             │
│              ┌───────┴───────┐                       │
│              │  Repositories  │                       │
│              │  (Interfaces)  │                       │
│              └───────┬───────┘                       │
│              ┌───────┴───────┐                       │
│              │    Models      │                       │
│              │  (Entities)    │                       │
│              └───────┬───────┘                       │
├──────────────────────┼───────────────────────────────┤
│              Data Layer                               │
│              ┌───────┴───────┐                       │
│              │  Repository    │                       │
│              │  Impls         │                       │
│              └───────┬───────┘                       │
│         ┌────────────┼────────────┐                  │
│    ┌────┴────┐  ┌────┴────┐  ┌────┴────┐            │
│    │ Supabase│  │  Drift  │  │  Dio    │            │
│    │  (API)  │  │ (Local) │  │ (Edge)  │            │
│    └─────────┘  └─────────┘  └─────────┘            │
└──────────────────────────────────────────────────────┘
```

**Data flow pattern: Online-first with offline cache**

```
User action → Controller → Repository
                              ↓
                    ┌─── Is online? ───┐
                    │                   │
                   YES                  NO
                    │                   │
              Supabase API         Drift (local)
                    │                   │
              Save to Drift        Return cached
              Return data          Show "offline" badge
```

This pattern means:
- **Online:** Always fetches fresh data from Supabase, caches to Drift
- **Offline:** Falls back to Drift cache, shows offline indicator
- **Sync:** When back online, pushes any queued writes to Supabase
- **No offline-only mode** — the app always prefers fresh data

---

## 8. Security Architecture (Carried Forward from Web)

All security hardening from rounds 16-28 applies to the Flutter app:

| Security Feature | Flutter Implementation |
|-----------------|----------------------|
| RLS policies | Supabase SDK respects RLS — same JWT-based access |
| Edge function validation | All 9 functions already validate requests |
| Biometric auth | `local_auth` package — Face ID / fingerprint unlock |
| Encrypted local DB | Drift + SQLCipher — key in Android Keystore / iOS Keychain |
| Secure token storage | `flutter_secure_storage` — OS keychain backed |
| Push notification security | FCM token registered per device, validated server-side |
| Deep linking security | GoRouter with validated URL schemes |
| Certificate pinning | dio HTTP client with certificate pinning (optional) |
| Screenshot prevention | `flutter_windowsecure` — block screenshots on sensitive screens |
| Jailbreak/root detection | `root_jailbreak_sniffer` — warn on rooted/jailbroken devices |

---

## 9. Deep Linking Strategy

Deep links allow sharing ForgeCircle content that opens directly in the app:

| Link Pattern | App Destination | PWA Fallback |
|--------------|----------------|--------------|
| `forgecircle://profile/:userId` | Profile screen | `/directory/:id` |
| `forgecircle://jobs/:jobId` | Job detail screen | `/jobs/:id` |
| `forgecircle://events/:eventId` | Event detail screen | `/events/:id` |
| `forgecircle://groups/:groupId` | Group detail screen | `/groups/:id` |
| `forgecircle://mentorship/:requestId` | Mentorship request | `/mentorship` |
| `forgecircle://messages/:threadId` | Chat screen | `/messages/:id` |

**Universal Links (iOS) + App Links (Android):**
- `https://app.forgecircle.com/profile/:id` → opens app if installed, PWA if not
- Handled by GoRouter's web support + `app_links` package

---

## 10. Push Notification Strategy

| Notification Type | Trigger | Target Roles | Deep Link |
|------------------|---------|-------------|-----------|
| New job matching profile | Job posted matching skills | student, alumni | Job detail |
| Mentorship request received | New mentorship request | alumni (mentors) | Mentorship hub |
| Mentorship request accepted | Request accepted | student, alumni | Mentorship hub |
| New placement drive | Drive published | student | Drive detail |
| Event reminder | 1 hour before event | All registered | Event detail |
| New message | DM received | All | Chat thread |
| Group announcement | Announcement posted | Group members | Group detail |
| Application status change | Employer updates status | student, alumni | Application detail |
| Admin approval needed | Content pending approval | admin, super_admin | Worklist |
| News published | New news article | All | News article |

**Implementation:**
- FCM (Android) + APNs (iOS) via `firebase_messaging`
- Notification preferences respected (from `notification_preferences` table)
- Silent pushes for data sync (e.g., refresh job cache when new job posted)
- Rich notifications with images (job company logo, event banner)

---

*Next: Part 2 covers the module-by-module feature mapping for all 6 user roles.*
