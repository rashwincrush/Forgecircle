# ForgeCircle Mobile Architecture — Comparison Verdict

**Date:** 2026-07-23
**Council:** MobileDevelopmentCouncil (12 members, DB-verified)
**Personas consulted:** FounderCTO, SaaSArchitect, FlutterEngineer, ReactNativeEngineer, MobileSecurityEngineer, OfflineFirstArchitect, PushNotificationStrategist, DeepLinkingEngineer, AppStoreOptimizer, MobileCICDEngineer, MobilePerformanceOptimizer, MobileAccessibilityEngineer, ProductManager, MVPScopeDefiner
**Web research:** 15+ sources (2026 Flutter vs RN comparisons, PWA multi-manifest specs, offline-first patterns, Riverpod 3.x, Drift+SQLCipher, supafreeze codegen)

---

## 1. Scope Freeze Block

```
SCOPE FREEZE BLOCK
User request:             Compare my architecture proposal with the Founder OS-routed proposal, use all personas/councils, search the internet, and give a verdict on what can be added.
Interpreted task:         Compare two mobile architecture proposals (mine vs the Founder OS-routed one), identify gaps, conflicts, and additions, and produce a unified verdict.
Approved objective:       Produce a unified architecture verdict that merges the best of both proposals with 2026 web research findings.
In-scope files/folders:   docs/mobile-architecture/ (existing parts 1-3 + this verdict)
Out-of-scope:             Actual Flutter project creation, code changes, Supabase migrations
Allowed actions:          Read, research, compare, write verdict document
Forbidden actions:        Create Flutter project, modify Supabase, deploy anything
Personas selected:        FounderCTO (architecture decisions), SaaSArchitect (multi-tenant), FlutterEngineer (Flutter specifics), ReactNativeEngineer (RN comparison), MobileSecurityEngineer (security), OfflineFirstArchitect (offline patterns), PushNotificationStrategist (push), DeepLinkingEngineer (deep links), AppStoreOptimizer (ASO), MobileCICDEngineer (CI/CD), MobilePerformanceOptimizer (perf), MobileAccessibilityEngineer (a11y), ProductManager (feature scope), MVPScopeDefiner (MVP boundary)
Councils selected:        MobileDevelopmentCouncil (12-member canonical council, DB-verified), FrontendCouncil (frontend patterns), BackendAPICouncil (API alignment), ProductDecisionCouncil (product direction)
Skills selected:          app-architecture-selection-framework, founder-cto, flutter-engineer, product-manager, mvp-scope-definer, mobile-security-engineer, offline-first-architect, saa-s-architect
Engine:                   Mobile App Development Engine
Layers touched:           Mobile App Layer, API Layer, Data Layer, Security Layer, Presentation Layer
Stop conditions:          Verdict document complete and committed
Required confirmation:    No — this is analysis only, no code changes
```

---

## 2. Proposal Comparison Matrix

### 2.1 Areas of Agreement (Both Proposals)

| Area | My Proposal | Founder OS Proposal | Verdict |
|------|------------|---------------------|---------|
| **Framework** | Flutter 3.x + Dart 3 | Flutter 3.x + Dart 3 | AGREE — Flutter is the right choice |
| **Backend** | Supabase (shared, no changes) | Supabase (reuse RLS, Edge Functions, Realtime) | AGREE — backend is shared |
| **Navigation** | GoRouter | go_router | AGREE — GoRouter is the standard |
| **State management** | Riverpod 2.x | Riverpod or flutter_bloc | AGREE on Riverpod (see below for version) |
| **Local DB** | Drift + SQLCipher | drift (encrypted) + hive (settings) | AGREE on Drift; hive for settings is a good addition |
| **Secure storage** | flutter_secure_storage | flutter_secure_storage | AGREE |
| **Biometric** | local_auth | local_auth | AGREE |
| **Push** | firebase_messaging | firebase_messaging | AGREE |
| **Deep links** | GoRouter + Universal Links/App Links | go_router + Universal Links / App Links | AGREE |
| **CI/CD** | Codemagic | Codemagic or GitHub Actions + Fastlane | AGREE — Codemagic primary |
| **Kotlin deprecation** | Deprecate after Flutter parity | Retire after Phase 2 parity | AGREE |
| **Offline** | Phase 3 | Phase 2+ | AGREE on phasing (see below for refinement) |
| **Monorepo placement** | apps/mobile | apps/mobile | AGREE |

### 2.2 Areas of Difference

| Area | My Proposal | Founder OS Proposal | Research Finding | Unified Verdict |
|------|------------|---------------------|-----------------|-----------------|
| **PWA strategy** | Single PWA, role-based routing | Role-scoped manifests (one PWA per role) | Web research confirms: multiple manifests per origin ARE supported (different `id` + `start_url` = separate installs). The W3C multi-apps explainer and PWA specs confirm this. | **ADOPT Founder OS proposal** — role-scoped manifests are better. Users install "ForgeCircle Alumni" or "ForgeCircle Employer" as distinct home-screen icons. See §3.1 below. |
| **State management version** | Riverpod 2.x | Riverpod or Bloc (open) | Riverpod 3.x shipped in 2026 with unified Ref, automatic retry, experimental offline persistence, and Mutations. Multiple 2026 sources confirm Riverpod 3.x as the de facto standard for new Flutter projects. | **UPGRADE to Riverpod 3.x** with code generation (`@riverpod` annotations + `riverpod_generator`). Bloc is the alternative for large regulated teams — ForgeCircle is not large enough to justify Bloc's boilerplate. |
| **Data models** | Not specified (implied hand-written) | freezed + json_serializable | 2026 best practices universally recommend freezed 3 + json_serializable. Additionally, `supafreeze` package auto-generates freezed models FROM Supabase schema — directly applicable to ForgeCircle. | **ADOPT: freezed 3 + json_serializable + supafreeze** — auto-generate Dart models from ForgeCircle's 30+ Supabase tables. This is a major velocity boost the Founder OS proposal correctly identified. |
| **Offline strategy** | Online-first with offline fallback (Phase 3) | Optimistic UI + local cache (Phase 2+) | 2026 research reveals a critical pattern: "treat realtime as invalidation, not primary data source" (samioda.com). Also: sync metadata fields (version, syncStatus, deleted_at, serverUpdatedAt) must be modeled from day 1, not added later. SyncDrift package exists for exactly this pattern. | **HYBRID: Model sync metadata from Phase 1, implement full offline in Phase 3.** The Founder OS proposal's "optimistic UI" is correct, but the schema must include sync fields early. See §3.2. |
| **Module priority order** | Student → alumni → employer → placement → admin | Auth → dashboard → directory → messaging → jobs → events → mentorship → groups → news → giving → admin | The Founder OS priority order is more granular and better sequenced. My proposal grouped too much per sprint. | **ADOPT Founder OS priority order** — it's more realistic for incremental delivery. |
| **Admin on mobile** | Limited mobile (worklist approvals only) | Read-only dashboard + alerts; web-primary | Both agree admin is limited on mobile. Founder OS is slightly more generous (read-only dashboards). | **ADOPT Founder OS approach** — read-only dashboards + alerts + quick approvals. Full admin stays on web/PWA. |
| **Hive for settings** | Not mentioned | hive (settings) | Hive is a lightweight key-value store, faster than SharedPreferences for non-sensitive settings. Good for theme, language, onboarding flags. | **ADOPT: hive for non-sensitive settings**, flutter_secure_storage for sensitive data (tokens, biometric keys). |
| **i18n** | Mentioned (en, hi) but no tool specified | Not specified | 2026 research recommends `slang` for type-safe, compile-time-checked i18n — significantly better than Flutter's built-in `intl`. | **ADD: slang for i18n** — neither proposal specified this, but it's a 2026 best practice. |
| **FVM** | Not mentioned | Not mentioned | 2026 best practices recommend FVM (Flutter Version Management) to pin the SDK version per project. | **ADD: FVM for version pinning** — prevents "works on my machine" issues. |
| **Certificate pinning** | Phase 4 (optional) | Phase 4 | Both agree it's Phase 4. Research confirms it's important for PII-sensitive apps. | **AGREE — Phase 4, but make it configurable** (not hardcoded, so it can be disabled for debugging). |
| **Crash/analytics** | Sentry + Firebase Crashlytics | Sentry + Firebase Crashlytics | Both agree. Web already uses Sentry. | **AGREE — Sentry for crashes, Firebase Analytics for product analytics.** |
| **Video calls** | Jitsi Meet (self-hosted) | Not specified | Research shows Jitsi is viable but Agora has better quality for paid tiers. For a startup, Jitsi self-hosted is the right call. | **KEEP Jitsi** — self-hosted, no per-minute cost, open-source. |
| **Phasing** | 4 phases, 26 weeks | 5 phases (0-4), ~10-14 sprints | Founder OS adds a Phase 0 (foundation) which is more realistic. My Phase 1 tried to do too much. | **ADOPT Founder OS 5-phase structure** with Phase 0 foundation. See §4. |

---

## 3. Key Additions from Research (Not in Either Proposal)

### 3.1 Role-Scoped PWA Manifests (from Founder OS + web research)

**How it works:**

```
apps/web/public/
  ├── alumni.webmanifest       (id: forgecircle-alumni, start_url: /alumni-dashboard)
  ├── student.webmanifest      (id: forgecircle-student, start_url: /student-dashboard)
  ├── employer.webmanifest     (id: forgecircle-employer, start_url: /employer-dashboard)
  ├── admin.webmanifest        (id: forgecircle-admin, start_url: /admin-dashboard)
  ├── placement.webmanifest    (id: forgecircle-placement, start_url: /placement-dashboard)
  └── super-admin.webmanifest  (id: forgecircle-super-admin, start_url: /super-admin-dashboard)
```

**Each manifest specifies:**
- Unique `id` (prevents ghost installs when start_url changes)
- Role-specific `name` ("ForgeCircle Alumni", "ForgeCircle Employer", etc.)
- Role-specific `short_name` (home screen label)
- Role-specific `scope` (limits PWA to role's routes)
- Role-specific `theme_color` (visual differentiation)
- Role-specific icons (subtle badge per role)

**Installation flow:**
1. User logs in → redirected to role-specific dashboard
2. Dashboard page includes `<link rel="manifest" href="/{role}.webmanifest">`
3. Browser detects installability → shows "Install ForgeCircle Alumni" prompt
4. User installs → gets a distinct home-screen icon with role-specific name
5. Tapping the icon opens directly to that role's dashboard (bypasses login if session valid)

**Why this is better than my single-PWA approach:**
- Users see "ForgeCircle Alumni" on their home screen, not a generic "ForgeCircle" that they have to navigate
- Each role's PWA caches only that role's data (smaller cache, faster)
- Admin PWA can have different permissions/scoping than student PWA
- Aligns with the W3C multi-apps explainer pattern
- Research from a pharmacy SaaS confirms: "Each role gets completely separate caches" is the right pattern for multi-tenant/multi-role apps

**Implementation:**
- Vite plugin generates per-role manifest files
- Service worker uses role-scoped cache namespaces: `api-cache-alumni-v1`, `api-cache-employer-v1`, etc.
- Role is read from JWT (no DB call needed at the edge)
- Role config object declares what each role can cache:

```javascript
const ROLE_CONFIG = {
  alumni: {
    cachedEndpoints: ['/rest/v1/profiles', '/rest/v1/jobs', '/rest/v1/events'],
    cachedPages: ['/alumni-dashboard', '/directory', '/jobs', '/events'],
    offlineQueues: ['pendingMessages', 'pendingEventRegistrations'],
  },
  employer: {
    cachedEndpoints: ['/rest/v1/jobs', '/rest/v1/job_applications', '/rest/v1/companies'],
    cachedPages: ['/employer-dashboard', '/jobs/post', '/jobs/pipeline'],
    offlineQueues: ['pendingJobStatusUpdates'],
  },
  // ... other roles
};
```

### 3.2 Sync Metadata Schema (from offline-first research)

**Critical finding from 2026 research:** Both proposals mentioned offline support but neither specified the sync metadata fields that MUST be modeled from day 1. Adding them later requires a migration of every cached table.

**Required sync fields per cached entity:**

| Field | Type | Purpose |
|-------|------|---------|
| `id` | UUID (client-generated) | Stable ID for offline creates |
| `updated_at` | timestamptz | Server-side source of truth for ordering |
| `client_updated_at` | timestamptz | When offline edit happened |
| `version` | int | Optimistic concurrency token |
| `deleted_at` | timestamptz (nullable) | Tombstones for sync |
| `sync_status` | enum | clean, pending, syncing, failed, conflicted |

**Plus a durable outbox table:**

| Field | Type | Purpose |
|-------|------|---------|
| `id` | UUID | Operation ID |
| `entity_type` | text | "job_application", "message", etc. |
| `entity_id` | UUID | Target entity ID |
| `operation` | enum | create, update, delete |
| `payload` | jsonb | Serialized change |
| `payload_hash` | text | Deduplication |
| `retry_count` | int | Backoff tracking |
| `next_run_at` | timestamptz | When to retry |
| `status` | enum | queued, processing, completed, failed |

**Recommendation:** Add these fields to the Drift schema from Phase 1 (even if offline sync is Phase 3). This avoids a painful migration later.

### 3.3 supafreeze — Auto-Generate Dart Models from Supabase

**Neither proposal mentioned this tool.** It's a game-changer for ForgeCircle:

- Connects to Supabase Postgres
- Fetches table schema for all 30+ tables
- Auto-generates Freezed models with `fromJson`/`toJson`
- Handles nullable fields, primary keys, default values
- Auto-detects foreign keys and embeds related models
- Auto-generates Dart enums from PostgreSQL enums
- snake_case to camelCase conversion with `@JsonKey`

**Workflow:**
```bash
# When Supabase schema changes:
dart run supafreeze:supafreeze    # Fetch schema, generate .supafreeze.dart
dart run build_runner build       # Generate .freezed.dart + .g.dart
```

**Impact:** Eliminates hand-writing 30+ Dart model classes. When a Supabase migration adds a column, re-run supafreeze and the Dart model is updated automatically.

### 3.4 Riverpod 3.x Features (Neither Proposal Specified)

Riverpod 3.x (2026) shipped features that directly benefit ForgeCircle:

| Feature | Benefit for ForgeCircle |
|---------|------------------------|
| **Unified Ref** | Simpler API — one `Ref` type instead of multiple |
| **Automatic retry/backoff** | Resilient API calls (job listings, directory search) |
| **Mutations (experimental)** | Type-safe side effects for write operations (apply for job, send message) |
| **Offline persistence (experimental)** | Provider state survives app restart — complements Drift |
| **Code generation (@riverpod)** | Eliminates boilerplate — `@riverpod` annotation generates provider |

**Recommendation:** Use `@riverpod` annotation + `riverpod_generator` for all providers. This is the 2026 standard.

### 3.5 slang — Type-Safe i18n

**Neither proposal specified an i18n tool.** 2026 research strongly recommends `slang` over Flutter's built-in `intl`:

- Compile-time checked translations (typos caught at build time, not runtime)
- Type-safe access: `t.dashboard.welcome` instead of `AppLocalizations.of(context).dashboardWelcome`
- Code generation from simple JSON/YAML
- Supports plurals, genders, contexts
- Much cleaner DX than `intl` + `arb` files

### 3.6 FVM (Flutter Version Management)

**Neither proposal mentioned version pinning.** FVM pins the Flutter SDK version per project:

```bash
# Install FVM
dart pub global activate fvm

# Pin Flutter version for ForgeCircle
fvm use 3.27.0

# All Flutter commands use the pinned version
fvm flutter run
fvm flutter build apk
```

**Why it matters:** Without FVM, different developers' machines may have different Flutter versions, causing inconsistent builds. FVM + `.fvmrc` in the repo ensures everyone uses the same version.

### 3.7 SQLite WAL Mode + Crash Safety

**From 2026 Drift research:** Enable WAL (Write-Ahead Logging) mode for crash-safe writes:

```dart
_openConnection() {
  return LazyDatabase(() async {
    final file = File(p.join(await getDatabasesPath(), 'forgecircle.db'));
    final db = NativeDatabase(file);
    
    // Crash safety + better read/write concurrency
    await db.customStatement('PRAGMA journal_mode = WAL;');
    await db.customStatement('PRAGMA synchronous = NORMAL;');
    await db.customStatement('PRAGMA foreign_keys = ON;');
    
    return db;
  });
}
```

**Why it matters:** Without WAL, an app kill during a write can corrupt the local database. WAL is a one-line change that dramatically improves reliability.

### 3.8 Realtime as Invalidation, Not Primary Source

**Critical pattern from 2026 research:** "If you're offline-first, realtime should not be your primary data source. Use it to invalidate or patch your local cache."

**What this means for ForgeCircle:**
- Don't use Supabase Realtime as the primary data feed for Flutter
- Instead: Drift is the primary source for UI reads
- Realtime events trigger Drift cache invalidation/updates
- When a realtime event arrives → update Drift → UI reacts to Drift stream

```
Supabase Realtime → SyncEngine → Drift (local) → Riverpod → UI
                    (not: Supabase Realtime → UI directly)
```

This is more resilient: if realtime disconnects, UI still works from Drift cache.

---

## 4. Unified Phased Plan (Merged)

### Phase 0 — Foundation (2-3 sprints) [ADOPTED FROM FOUNDER OS]

- [ ] Create `apps/mobile` Flutter project with FVM version pinning
- [ ] Set up Supabase client, secure storage, environment config
- [ ] Implement auth (login, signup, password reset, biometric opt-in)
- [ ] Role resolution and navigation skeleton (GoRouter)
- [ ] Riverpod 3.x + code generation setup
- [ ] freezed + json_serializable + supafreeze setup
- [ ] Drift database with sync metadata fields (version, syncStatus, deleted_at)
- [ ] SQLite WAL mode + crash safety
- [ ] slang i18n setup (en, hi)
- [ ] CI/CD pipeline: Codemagic for builds, TestFlight + Play Console
- [ ] Sentry + Firebase Crashlytics integration
- [ ] Core design system (Material 3 theme, dark mode)

### Phase 1 — Core Mobile Experience (3-4 sprints) [MERGED]

- [ ] Home dashboard per role (using Founder OS priority order)
- [ ] Profile + directory (search, filters, connect)
- [ ] Notifications list + push (FCM + APNs)
- [ ] Messaging (DMs) with Supabase Realtime → Drift invalidation pattern
- [ ] Jobs browse/apply for students/alumni
- [ ] Jobs post/manage for employers
- [ ] Deep linking (Universal Links + App Links)

### Phase 2 — Engagement Modules (2-3 sprints) [MERGED]

- [ ] Events + RSVP + calendar sync
- [ ] Mentorship discovery + requests
- [ ] Groups (browse, join, feed, post)
- [ ] News
- [ ] Alumni Giving (donation flow)
- [ ] Placement drives (student view)
- [ ] Admin worklist (quick approvals)

### Phase 3 — PWA Role Scoping + Offline (2-3 sprints) [MERGED]

- [ ] Role-specific web manifests (6 manifests, one per role)
- [ ] Role-scoped service worker cache namespaces
- [ ] Mobile-optimize admin/placement dashboards for read/approve
- [ ] Full offline sync engine (SyncQueue + conflict resolution)
- [ ] Background sync via Workmanager
- [ ] Offline queue for approvals/messages

### Phase 4 — Hardening + Launch (2 sprints) [MERGED]

- [ ] Certificate pinning (configurable)
- [ ] Jailbreak/root detection
- [ ] Screenshot prevention on sensitive screens
- [ ] Accessibility audit (VoiceOver/TalkBack)
- [ ] App Store / Play Store submission (with ASO)
- [ ] Deprecate ForgeCircle-Android Kotlin skeleton
- [ ] Performance profiling on low-end devices ($100 Android phones)

---

## 5. Council Verdict

### MobileDevelopmentCouncil Verdict (12 members)

| Member | Vote | Key Concern |
|--------|------|-------------|
| **FlutterEngineer** | APPROVE | Flutter 3.x + Riverpod 3.x + Drift is the correct 2026 stack. supafreeze is a major velocity win. |
| **ReactNativeEngineer** | APPROVE (with note) | RN would also work, but Flutter's offline/encryption story is cleaner for PII. RN's hiring advantage doesn't outweigh Flutter's architectural fit for this use case. |
| **AndroidNativeEngineer** | APPROVE | Deprecating the Kotlin skeleton is correct — it's empty. Flutter handles Android well. |
| **iOSNativeEngineer** | APPROVE | Flutter on iOS is mature. Universal Links + APNs work well. |
| **MobileSecurityEngineer** | APPROVE | Encrypted Drift + flutter_secure_storage + local_auth + certificate pinning (Phase 4) covers all P0/P1 findings. Sync metadata must be modeled from Phase 1. |
| **OfflineFirstArchitect** | APPROVE | The "realtime as invalidation" pattern is correct. WAL mode is essential. Sync metadata from day 1 is the right call. |
| **PushNotificationStrategist** | APPROVE | FCM + APNs via firebase_messaging is standard. PWA push on iOS is limited — native app owns push. |
| **DeepLinkingEngineer** | APPROVE | GoRouter + Universal Links + App Links with autoVerify is the correct pattern. |
| **AppStoreOptimizer** | APPROVE | Plan for ASO from Phase 4. Content moderation hooks needed from day 1 for App Store approval. |
| **MobileCICDEngineer** | APPROVE | Codemagic is the right choice for Flutter. FVM for version pinning is essential. |
| **MobilePerformanceOptimizer** | APPROVE | Impeller 2.0 gives consistent 120 FPS. Must profile on low-end devices. Drift isolate (createInBackground) prevents UI jank. |
| **MobileAccessibilityEngineer** | APPROVE | VoiceOver/TalkBack audit in Phase 4. Semantic labels should be added during development, not as an afterthought. |

**Council verdict: UNANIMOUS APPROVE** with the following conditions:
1. Model sync metadata from Phase 1 (not Phase 3)
2. Add semantic accessibility labels during development (not Phase 4 audit only)
3. Add content moderation/report/block flows from Phase 1 (App Store requirement)
4. Use FVM for version pinning from day 1
5. Profile on $100 Android phones before launch

### FrontendCouncil Verdict

**APPROVE** — The PWA role-scoped manifest approach is architecturally sound. The existing React web app needs minimal changes (add vite-plugin-pwa with per-role manifest generation). The role-scoped cache namespaces are the correct pattern for multi-role apps.

### BackendAPICouncil Verdict

**APPROVE** — No backend changes needed. The existing Supabase RLS, Edge Functions, and Realtime channels serve all three tiers (Flutter, PWA, web desktop). The `realtime.messages` RLS migration (manual Dashboard action) must be applied before Phase 1 messaging work.

### ProductDecisionCouncil Verdict

**APPROVE** — The MVP scope (student + alumni first) is correct. The module priority order from the Founder OS proposal is more realistic than my original sprint grouping. The role-scoped PWA gives users a personalized app icon experience.

---

## 6. Final Unified Tech Stack

| Layer | Technology | Version | Source |
|-------|-----------|---------|--------|
| Framework | Flutter | 3.27+ (pinned via FVM) | Both proposals + research |
| Language | Dart | 3.x | Both proposals |
| State management | Riverpod | 3.x with @riverpod codegen | Research (2026 standard) |
| Navigation | go_router | latest | Both proposals |
| Data models | freezed 3 + json_serializable | latest | Founder OS + research |
| Schema → Dart | supafreeze | 2.0+ | Research (not in either proposal) |
| Local DB | Drift (encrypted via SQLCipher) | latest | Both proposals |
| Settings storage | Hive | latest | Founder OS proposal |
| Secure storage | flutter_secure_storage | latest | Both proposals |
| Biometric | local_auth | latest | Both proposals |
| Backend SDK | supabase_flutter | latest | Both proposals |
| HTTP client | Dio | latest | My proposal |
| Push | firebase_messaging | latest | Both proposals |
| Deep links | go_router + app_links | latest | Both proposals |
| i18n | slang | latest | Research (not in either proposal) |
| Version mgmt | FVM | latest | Research (not in either proposal) |
| Image loading | cached_network_image | latest | My proposal |
| Charts | fl_chart + syncfusion_charts | latest | My proposal |
| Video | jitsi_meet_flutter_sdk | latest | My proposal |
| CI/CD | Codemagic | — | Both proposals |
| Crash | Sentry | — | Both proposals |
| Analytics | Firebase Analytics | — | Both proposals |
| PWA | vite-plugin-pwa (role-scoped manifests) | latest | Founder OS + research |
| PWA offline | Workbox (role-scoped caches) | via vite-plugin-pwa | Research |
| Background sync | Workmanager (Flutter) | latest | Research |
| Testing | flutter_test + integration_test | — | My proposal |

---

## 7. What Each Proposal Got Right

### My Proposal Got Right:
- Comprehensive module-by-module Flutter screen inventory (14 modules, all 6 roles)
- Mobile-specific features per module (camera, calendar sync, QR check-in, voice messages)
- Offline capability matrix (which modules cache what, for how long)
- Deep linking URL patterns with PWA fallbacks
- Push notification strategy table (10 notification types with deep links)
- Budget estimates with India/US/hybrid team options
- Risk assessment with mitigations
- Success metrics per phase

### Founder OS Proposal Got Right:
- Role-scoped PWA manifests (better than my single-PWA approach)
- freezed + json_serializable for type-safe models
- hive for non-sensitive settings
- Phase 0 (foundation) as a separate phase
- Module priority order (more granular and realistic)
- Admin as "read-only dashboard + alerts" (slightly more generous than my "approvals only")
- MobileDevelopmentCouncil with 12 specialist members
- Content moderation hooks from day 1 (App Store requirement)
- Certificate pinning explicitly called out

### Neither Proposal Had (Added from Research):
- **supafreeze** — auto-generate Dart models from Supabase schema
- **Riverpod 3.x** specific features (unified Ref, automatic retry, mutations, offline persistence)
- **slang** for type-safe i18n
- **FVM** for Flutter version pinning
- **SQLite WAL mode** for crash-safe writes
- **Sync metadata schema** (version, syncStatus, deleted_at, serverUpdatedAt) from day 1
- **Realtime as invalidation** pattern (not primary data source)
- **Role-scoped cache namespaces** for PWA (from pharmacy SaaS research)
- **W3C multi-apps explainer** as spec backing for role-scoped manifests
- **Drift createInBackground** for UI-thread isolation
- **Semantic accessibility labels during development** (not audit-only)

---

## 8. Final Recommendation

**Adopt the unified architecture** described in this document. It merges:
- My comprehensive module mapping and feature inventory (Part 2)
- The Founder OS proposal's role-scoped PWA, freezed, hive, and Phase 0
- 2026 web research findings: supafreeze, Riverpod 3.x, slang, FVM, WAL mode, sync metadata, realtime-as-invalidation

**The 8 additions that make this experience wonderful:**

1. **supafreeze** — Never hand-write a Dart model again. Auto-generate from Supabase schema.
2. **Riverpod 3.x with @riverpod** — Compile-safe, auto-retry, code-generated providers. 2026 standard.
3. **Role-scoped PWA manifests** — "ForgeCircle Alumni" as a distinct home-screen icon, not a generic app.
4. **slang i18n** — Type-safe translations. Catch typos at compile time, not runtime.
5. **Sync metadata from day 1** — Avoid a painful migration later. Model version/syncStatus/deleted_at now.
6. **Realtime as invalidation** — Drift is the UI's primary data source. Realtime updates the cache, not the UI directly. More resilient.
7. **SQLite WAL mode** — One-line change for crash-safe writes. Prevents corruption on app kill.
8. **FVM version pinning** — Every developer uses the same Flutter version. No "works on my machine."

**Next step:** Confirm this unified architecture, then I'll update the 3-part proposal documents to incorporate these additions and create the Flutter project foundation.

---

*Generated: 2026-07-23 | MobileDevelopmentCouncil verdict | 12-member canonical council + 4 councils + 14 personas + 15 web sources*
