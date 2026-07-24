"""Data definitions for 180 ForgeCircle Mobile Architecture Jira issues.

Structure: 7 epics, 34 stories, 133 sub-tasks, 6 tasks = 180 total.
All issues labeled: devin-chain, mobile-arch
Project: CIRCLE (ID 10005)
Issue type IDs (Forgecircle project):
  Epic:    10000
  Story:   10008
  Task:    10013
  Sub-task: 10014
"""

# Issue type IDs
EPIC = "10000"
STORY = "10008"
TASK = "10013"
SUBTASK = "10014"

# Phase 0 — Foundation & Scaffolding
PHASE_0 = {
    "epic": {
        "summary": "Phase 0 — Foundation & Scaffolding",
        "description": "Bootstrap Flutter project, Supabase client, encrypted Drift database, design system, and l10n. All foundation work before any feature module.",
    },
    "stories": [
        {
            "summary": "Bootstrap Flutter project with Riverpod + GoRouter",
            "subtasks": [
                "Configure pubspec.yaml dependencies (flutter_riverpod, go_router, drift, supabase_flutter, dio)",
                "Set up folder structure (core/, features/, l10n/, config/)",
                "Configure analysis_options.yaml with strict lint rules",
                "Set up GitHub Actions CI/CD pipeline for Flutter (analyze + test + build)",
            ],
        },
        {
            "summary": "Set up Supabase Flutter client",
            "subtasks": [
                "Configure supabase_flutter dependency and initialization",
                "Implement auth state listener with Riverpod provider",
                "Set up environment config (dev/staging/prod) via --dart-define",
            ],
        },
        {
            "summary": "Implement Drift encrypted database",
            "subtasks": [
                "Add sqlcipher_flutter_libs + flutter_secure_storage dependencies",
                "Create ForgeCircleDatabase class with WAL mode + PRAGMAs",
                "Implement secure storage for 256-bit encryption key",
                "Create base table mixins (sync metadata: version, syncStatus, deleted_at)",
            ],
        },
        {
            "summary": "Set up design system tokens + l10n",
            "subtasks": [
                "Define color tokens (#111b2e sidebar, role accent colors)",
                "Define typography scale + spacing tokens + ThemeData",
                "Set up flutter_localizations + create en.arb base file",
                "Configure l10n.yaml for code generation",
            ],
        },
    ],
    "tasks": [
        "Phase 0 architecture review gate",
    ],
}

# Phase 1 — Core Auth & Navigation
PHASE_1 = {
    "epic": {
        "summary": "Phase 1 — Core Auth & Navigation",
        "description": "Email/password auth, OAuth (Google + Apple), role-based routing, biometric auth, session management.",
    },
    "stories": [
        {
            "summary": "Email/password authentication",
            "subtasks": [
                "Create login screen UI with email/password fields",
                "Implement login logic with Supabase auth",
                "Create signup screen UI with role selection",
                "Implement signup logic + email verification",
                "Add form validation (email format, password strength)",
            ],
        },
        {
            "summary": "OAuth — Google + Apple Sign-In",
            "subtasks": [
                "Configure Google Sign-In for Android + iOS",
                "Configure Apple Sign-In for iOS",
                "Handle OAuth callback + token exchange with Supabase",
                "Implement account linking for existing email users",
            ],
        },
        {
            "summary": "Role-based routing with GoRouter",
            "subtasks": [
                "Create GoRouter configuration with all routes",
                "Define role-based route guards (6 roles)",
                "Implement splash screen + auth state redirect",
                "Create 404 / unauthorized access screen",
            ],
        },
        {
            "summary": "Biometric auth + session management",
            "subtasks": [
                "Add local_auth dependency + create BiometricService",
                "Implement opt-in biometric enable in settings",
                "Implement 15-minute session timeout + lock screen",
                "Create lock screen UI with biometric + PIN fallback",
            ],
        },
    ],
    "tasks": [
        "Phase 1 auth flow E2E test",
    ],
}

# Phase 2 — Module Migration (Read-Only)
PHASE_2 = {
    "epic": {
        "summary": "Phase 2 — Module Migration (Read-Only)",
        "description": "Migrate all web modules to Flutter as read-only. Drift cache for offline reads. No write operations yet.",
    },
    "stories": [
        {
            "summary": "Dashboard module",
            "subtasks": [
                "Create dashboard screen scaffold with role-scoped content",
                "Implement quick stats widgets (jobs, events, messages count)",
                "Implement pull-to-refresh + Drift cache integration",
                "Add role-specific dashboard layouts (alumni/student/employer/admin)",
            ],
        },
        {
            "summary": "Directory module",
            "subtasks": [
                "Create directory list screen with search + filter",
                "Create profile detail screen with all fields",
                "Implement infinite scroll pagination",
                "Implement Drift offline cache for profiles",
            ],
        },
        {
            "summary": "Jobs module",
            "subtasks": [
                "Create jobs list screen with search + filter",
                "Create job detail screen with full description",
                "Implement bookmark/save job (local only)",
                "Implement Drift offline cache for jobs",
            ],
        },
        {
            "summary": "Events module",
            "subtasks": [
                "Create events list screen with date filter",
                "Create event detail screen with RSVP count",
                "Implement calendar view (month/week)",
                "Implement Drift offline cache for events",
            ],
        },
        {
            "summary": "Groups module",
            "subtasks": [
                "Create groups list screen",
                "Create group detail screen with post feed",
                "Create post card UI (read-only)",
                "Implement Drift offline cache for groups + posts",
            ],
        },
        {
            "summary": "Profile module",
            "subtasks": [
                "Create own profile screen with all sections",
                "Create edit profile screen (UI only, no sync yet)",
                "Implement profile photo upload to Supabase Storage",
                "Implement Drift offline cache for own profile",
            ],
        },
    ],
    "tasks": [
        "Phase 2 module migration review gate",
    ],
}

# Phase 3 — Write Operations & Sync
PHASE_3 = {
    "epic": {
        "summary": "Phase 3 — Write Operations & Sync",
        "description": "SyncEngine, SyncQueue, conflict resolution, Workmanager background sync, Realtime-as-invalidation, enable all write operations.",
    },
    "stories": [
        {
            "summary": "SyncEngine core implementation",
            "subtasks": [
                "Create SyncEngine class with syncAll/syncEntity/processQueue methods",
                "Implement per-entity sync methods (profiles, jobs, events, groups, messages)",
                "Implement enqueue + retry logic with exponential backoff",
                "Add SyncEngine Riverpod provider integration",
            ],
        },
        {
            "summary": "SyncQueue + conflict resolution",
            "subtasks": [
                "Create SyncQueueEntries Drift table (id, entityType, entityId, operation, payload, status, retryCount)",
                "Create SyncConflicts Drift table for manual resolution",
                "Add indexes (status, nextRunAt, entityType+entityId) + cleanup logic",
                "Implement conflict detection by version comparison",
                "Implement 4 conflict strategies (last-write-wins, server-wins, merge, manual)",
            ],
        },
        {
            "summary": "Workmanager background sync",
            "subtasks": [
                "Configure Workmanager with callbackDispatcher",
                "Register periodic sync task (every 15 min, network connected)",
                "Register on-demand queue processing task",
                "Configure exponential backoff (30s to 5min)",
            ],
        },
        {
            "summary": "Realtime-as-invalidation subscriptions",
            "subtasks": [
                "Create RealtimeSubscriber class",
                "Subscribe to profiles/jobs/events/groups changes",
                "Implement Drift cache invalidation on realtime events",
                "Implement reconnect + full sync on realtime reconnection",
            ],
        },
        {
            "summary": "Enable write operations per module",
            "subtasks": [
                "Job applications (queue + sync, server-wins conflict)",
                "Event RSVPs (queue + sync, server-wins conflict)",
                "Group posts (queue + sync, last-write-wins conflict)",
                "Profile edits (queue + sync, merge conflict strategy)",
                "Messages (queue + sync, last-write-wins conflict)",
            ],
        },
    ],
    "tasks": [
        "Phase 3 sync engine integration test",
    ],
}

# Phase 4 — Polish, Security & Release
PHASE_4 = {
    "epic": {
        "summary": "Phase 4 — Polish, Security & Release",
        "description": "Push notifications, deep linking, rich notifications, security hardening, compliance, App Store/Play Store preparation, performance optimization.",
    },
    "stories": [
        {
            "summary": "Push notifications (FCM + APNs)",
            "subtasks": [
                "Configure firebase_messaging + Firebase initialization",
                "Implement 10 notification types with deep link payloads",
                "Set up Android notification channels (default, messages, jobs, events, admin)",
                "Configure APNs for iOS + foreground notification presentation",
                "Implement notification preferences (per-type toggles + quiet hours)",
            ],
        },
        {
            "summary": "Deep linking (Universal Links + App Links)",
            "subtasks": [
                "Create apple-app-site-association file in .well-known/",
                "Create assetlinks.json file in .well-known/",
                "Implement GoRouter deep link handler for all 10 route patterns",
                "Handle initial notification deep link (app opened from terminated)",
            ],
        },
        {
            "summary": "Rich notifications",
            "subtasks": [
                "Create iOS Notification Service Extension for image loading",
                "Implement Android BigPictureStyle + action buttons",
                "Add image URLs to notification payloads (avatars, logos)",
            ],
        },
        {
            "summary": "Security hardening",
            "subtasks": [
                "Implement certificate pinning (Dio + SecurityContext, fail-closed)",
                "Implement screenshot prevention on sensitive screens (FLAG_SECURE / isSecureTextEntry)",
                "Implement jailbreak/root detection with graceful degradation",
                "Security audit + penetration test",
            ],
        },
        {
            "summary": "Compliance + content moderation",
            "subtasks": [
                "Implement GDPR data export (Settings → Download my data → JSON)",
                "Implement GDPR data deletion (soft delete + hard delete after 30 days)",
                "Implement consent management (granular toggles, withdrawable)",
                "Implement content moderation (report user/post/message + block user + admin queue)",
            ],
        },
        {
            "summary": "App Store / Play Store preparation",
            "subtasks": [
                "Create App Store + Play Store listings (title, description, keywords)",
                "Generate screenshots for all device sizes (iPhone, iPad, Android phone, tablet)",
                "Write privacy policy + terms of service (hosted on web)",
                "Configure age rating (17+ for UGC)",
                "Submit for App Store + Play Store review",
            ],
        },
    ],
    "tasks": [
        "Phase 4 release readiness review",
    ],
}

# Validation & Testing
VALIDATION = {
    "epic": {
        "summary": "Validation & Testing",
        "description": "Unit tests, widget tests, integration tests, E2E tests for all mobile architecture components.",
    },
    "stories": [
        {
            "summary": "Unit tests — core logic",
            "subtasks": [
                "Test SyncEngine (syncAll, processQueue, retry logic)",
                "Test conflict resolution (all 4 strategies)",
                "Test auth flows (login, signup, OAuth, biometric)",
                "Test Drift database migrations + CRUD operations",
            ],
        },
        {
            "summary": "Widget tests — UI components",
            "subtasks": [
                "Test login + signup screens",
                "Test dashboard + role-scoped layouts",
                "Test directory list + profile detail",
                "Test job detail + event detail screens",
            ],
        },
        {
            "summary": "Integration tests — cross-component",
            "subtasks": [
                "Test offline → online sync flow end-to-end",
                "Test push notification delivery + deep link routing",
                "Test biometric auth + session timeout flow",
                "Test Realtime subscription → Drift invalidation → UI update",
            ],
        },
        {
            "summary": "E2E tests — full user journeys",
            "subtasks": [
                "Test full auth → dashboard → module navigation flow",
                "Test offline write → reconnect → sync → conflict resolution flow",
                "Test role-based routing enforcement for all 6 roles",
            ],
        },
    ],
    "tasks": [],
}

# PWA Enhancement
PWA = {
    "epic": {
        "summary": "PWA Enhancement",
        "description": "Role-scoped PWA manifests, service worker caching, install prompt UX, offline fallback, PWA testing.",
    },
    "stories": [
        {
            "summary": "Role-scoped PWA manifests",
            "subtasks": [
                "Create 6 role-scoped .webmanifest files (alumni, student, employer, admin, placement, super-admin)",
                "Implement manifest selection logic based on JWT role claim",
                "Generate role-specific icons (192px, 512px, 512px maskable) for all 6 roles",
            ],
        },
        {
            "summary": "Service worker configuration",
            "subtasks": [
                "Set up vite-plugin-pwa with Workbox runtime caching",
                "Configure caching strategies (SWR for profiles, NetworkFirst for jobs/events, CacheFirst for images)",
                "Implement role-scoped cache namespaces to prevent cross-role data leakage",
            ],
        },
        {
            "summary": "Install prompt UX",
            "subtasks": [
                "Create InstallPrompt React component with role-specific messaging",
                "Create iOS install instructions (Share → Add to Home Screen)",
                "Implement dismissal logic (7-day cooldown via localStorage)",
            ],
        },
        {
            "summary": "Offline fallback page",
            "subtasks": [
                "Create offline.html with queue indicator",
                "Configure service worker navigation fallback to offline.html",
                "Add pending sync count display from IndexedDB",
            ],
        },
        {
            "summary": "PWA testing",
            "subtasks": [
                "Test PWA install on Android Chrome + Samsung Internet",
                "Test PWA install on iOS Safari (manual Add to Home Screen)",
                "Test offline mode + cache invalidation across all roles",
            ],
        },
    ],
    "tasks": [
        "PWA audit + Lighthouse validation",
    ],
}

ALL_PHASES = [PHASE_0, PHASE_1, PHASE_2, PHASE_3, PHASE_4, VALIDATION, PWA]
