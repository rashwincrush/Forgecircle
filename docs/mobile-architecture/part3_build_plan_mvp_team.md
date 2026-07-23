# ForgeCircle Mobile Architecture — Part 3: Phased Build Plan, MVP Scope & Team Structure

**Date:** 2026-07-23
**Personas consulted:** FounderCTO, FlutterEngineer, ProductManager, MVPScopeDefiner

---

## 1. MVP Scope Definition

### MVP Principle: Mobile-First Users Get Full Value First

The MVP focuses on the **student and alumni experience** — the roles that benefit most from mobile. Employers and placement officers get core functionality. Admins get approval-only access (full admin stays on web).

### MVP Feature Set (Phase 1)

| Module | MVP Features | Deferred to Phase 2+ |
|--------|-------------|---------------------|
| **Auth** | Login, OTP, biometric, password reset | OAuth (Google), signup wizard |
| **Dashboard** | Role-specific dashboard with 3-4 key widgets | All 15+ widgets, customization |
| **Jobs** | Browse, search, detail, apply, saved jobs, my applications | Job alerts, AI fit score, post job, pipeline |
| **Events** | Browse, detail, register, my registrations | Create event, calendar sync, feedback |
| **Groups** | Browse, join, view feed, post text | Announcements, polls, resources, create group |
| **Mentorship** | Browse mentors, request mentorship, my mentors | AI matching, video sessions, become mentor |
| **Messaging** | Conversation list, chat, send message, read receipts | Group chat, file attachments, search |
| **Directory** | Search alumni, view profile | Filters, map view, share profile |
| **Notifications** | Push, in-app list, mark as read | Smart grouping, rich notifications |
| **Profile** | View profile, edit basic fields, resume upload | Privacy settings, data export |
| **News** | Browse, read articles | Comments, bookmarks |
| **Placement** | Browse drives, view detail, eligibility check | Full drive management, reports |
| **Admin** | Worklist quick approvals only | Everything else (use web) |

### What's NOT in MVP
- Employer job posting + candidate pipeline (Phase 2)
- Placement officer drive management (Phase 2)
- Alumni contributions/giving (Phase 3)
- Company profile management (Phase 2)
- Offline mode (Phase 3 — online-only in MVP)
- Video sessions (Phase 3)
- QR check-in (Phase 4)

---

## 2. Phased Build Plan

### Phase 1: MVP (Weeks 1-8)

**Goal:** Student + alumni app with core features, App Store + Play Store ready.

#### Sprint 1 (Weeks 1-2): Foundation
- [ ] Flutter project setup (pubspec, folder structure, theme)
- [ ] Supabase SDK integration (auth, database, realtime, storage)
- [ ] Riverpod state management setup
- [ ] GoRouter navigation with role-based routing
- [ ] Authentication flow (login, OTP, session management)
- [ ] Core design system (colors, typography, components)
- [ ] API layer (Supabase repository implementations)
- [ ] CI/CD pipeline (Codemagic: build + test + deploy)

**Deliverable:** App with login working, role detection, empty dashboard shell.

#### Sprint 2 (Weeks 3-4): Core User Features
- [ ] Student/Alumni dashboard with key widgets
- [ ] Job listings + job detail + apply flow
- [ ] Events browse + register
- [ ] Directory search + profile view
- [ ] Profile view + edit
- [ ] Push notification setup (FCM + APNs)
- [ ] Notification list screen

**Deliverable:** Usable app for students/alumni — browse jobs, events, directory.

#### Sprint 3 (Weeks 5-6): Social + Communication
- [ ] Messaging (conversation list, chat, realtime)
- [ ] Groups (browse, join, feed, post)
- [ ] Mentorship (browse mentors, request, my mentors)
- [ ] News (browse, read)
- [ ] Deep linking (universal links + app links)

**Deliverable:** Full social experience — message, join groups, find mentors.

#### Sprint 4 (Weeks 7-8): Polish + Launch
- [ ] Biometric authentication setup
- [ ] Placement drives (browse + detail for students)
- [ ] Admin worklist (quick approvals)
- [ ] Error handling, empty states, loading states
- [ ] App Store + Play Store assets (screenshots, descriptions)
- [ ] Beta testing (TestFlight + Internal Testing track)
- [ ] Bug fixes + performance optimization
- [ ] App Store + Play Store submission

**Deliverable:** MVP in App Store + Play Store.

---

### Phase 2: Employer + Placement (Weeks 9-14)

**Goal:** Full employer and placement officer experience.

#### Sprint 5 (Weeks 9-10): Employer Features
- [ ] Employer dashboard
- [ ] Post job (form + AI suggestions via edge function)
- [ ] My job postings (manage, pause/activate)
- [ ] Candidate pipeline (Kanban board)
- [ ] Applicant detail + status update
- [ ] Company profile (view/edit)
- [ ] Company team management

#### Sprint 6 (Weeks 11-12): Placement Features
- [ ] Placement officer dashboard
- [ ] Drive management (create, edit, eligibility rules)
- [ ] Drive applicants (view, shortlist, reject)
- [ ] Interview scheduling + calendar sync
- [ ] Offer management
- [ ] Companies CRM
- [ ] Placement reports (NAAC, NIRF) — read-only on mobile

#### Sprint 7 (Weeks 13-14): Enhanced Features
- [ ] Job alerts (create/manage)
- [ ] AI fit score on job cards
- [ ] Offer letter generation
- [ ] Alumni referrals
- [ ] Event creation (employer/admin)
- [ ] Event feedback
- [ ] Group creation + management
- [ ] Group announcements + polls + resources

**Deliverable:** Full employer + placement officer app.

---

### Phase 3: Offline + Advanced (Weeks 15-20)

**Goal:** Offline support, advanced features, performance optimization.

#### Sprint 8 (Weeks 15-16): Offline Foundation
- [ ] Drift database setup (encrypted with SQLCipher)
- [ ] Repository cache layer (online-first with offline fallback)
- [ ] Sync queue for offline writes
- [ ] Conflict resolution (last-write-wins, server-wins for applications)
- [ ] Offline indicator UI
- [ ] Cache management (size limits, eviction)

#### Sprint 9 (Weeks 17-18): Advanced Features
- [ ] Mentorship video sessions (Jitsi Meet embedded)
- [ ] AI mentor matching (edge function integration)
- [ ] Become mentor flow (alumni)
- [ ] Alumni contributions/giving module
- [ ] Campaign integration with groups
- [ ] Message search
- [ ] Group chat in messaging
- [ ] File attachments in messaging

#### Sprint 10 (Weeks 19-20): Polish + Performance
- [ ] Performance profiling + optimization
- [ ] Memory leak fixes
- [ ] Image caching optimization
- [ ] Lazy loading for large lists
- [ ] Background fetch for notifications
- [ ] Widget tests (80%+ coverage)
- [ ] Integration tests (critical paths)
- [ ] Accessibility audit (TalkBack, VoiceOver)

**Deliverable:** Offline-capable app with advanced features.

---

### Phase 4: PWA + Enterprise (Weeks 21-26)

**Goal:** PWA implementation, enterprise features, scale.

#### Sprint 11 (Weeks 21-22): PWA Implementation
- [ ] Add `vite-plugin-pwa` to web app
- [ ] Web App Manifest (name, icons, theme color, display: standalone)
- [ ] Service worker (Workbox — runtime caching for API + images)
- [ ] Offline fallback page
- [ ] Install prompt UI ("Install ForgeCircle" banner)
- [ ] Push notification integration (existing FCM service worker)
- [ ] IndexedDB offline cache (Dexie or idb-keyval)
- [ ] Background sync for queued writes

#### Sprint 12 (Weeks 23-24): Enterprise + Security
- [ ] Screenshot prevention on sensitive screens
- [ ] Root/jailbreak detection
- [ ] Certificate pinning (optional, configurable)
- [ ] Data export (GDPR/DPDP compliance)
- [ ] Account deletion flow
- [ ] Two-person approval workflow (mobile)
- [ ] Session management UI (mobile)
- [ ] Password history enforcement (mobile)

#### Sprint 13 (Weeks 25-26): Localization + Launch
- [ ] Localization setup (en, hi — initial languages)
- [ ] RTL support (for future Arabic/Urdu)
- [ ] App Store Optimization (ASO)
- [ ] Play Store listing optimization
- [ ] Production launch
- [ ] Monitoring + crash reporting (Sentry/Firebase Crashlytics)
- [ ] Analytics (Firebase Analytics / Amplitude)

**Deliverable:** PWA live, enterprise-ready mobile app, production launch.

---

## 3. PWA Implementation Plan

The PWA is built on top of the **existing React web app** — no rewrite needed. It's an enhancement, not a separate app.

### PWA Configuration

```javascript
// vite.config.js (addition)
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  plugins: [
    react(),
    svgr(),
    VitePWA({
      registerType: 'auto-update',
      includeAssets: ['favicon.ico', 'apple-touch-icon.png'],
      manifest: {
        name: 'ForgeCircle',
        short_name: 'ForgeCircle',
        description: 'Alumni-student-employer placement platform',
        theme_color: '#111b2e',
        background_color: '#111b2e',
        display: 'standalone',
        orientation: 'portrait',
        start_url: '/',
        icons: [
          { src: 'pwa-192x192.png', sizes: '192x192', type: 'image/png' },
          { src: 'pwa-512x512.png', sizes: '512x512', type: 'image/png' },
          { src: 'pwa-512x512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' }
        ]
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,ico,png,svg,woff2}'],
        runtimeCaching: [
          {
            urlPattern: /^https:\/\/.*\.supabase\.co\/rest\/v1\//,
            handler: 'NetworkFirst',
            options: {
              cacheName: 'api-cache',
              expiration: { maxEntries: 100, maxAgeSeconds: 300 } // 5 min
            }
          },
          {
            urlPattern: /^https:\/\/.*\.supabase\.co\/storage\/v1\//,
            handler: 'CacheFirst',
            options: {
              cacheName: 'image-cache',
              expiration: { maxEntries: 200, maxAgeSeconds: 86400 } // 24 hours
            }
          }
        ]
      }
    })
  ]
})
```

### PWA vs Flutter Feature Parity

| Feature | Flutter | PWA | Notes |
|---------|---------|-----|-------|
| Login + OTP | Yes | Yes | Same Supabase Auth |
| Biometric | Yes | No | Browser limitation |
| Push notifications | Yes (FCM/APNs) | Yes (FCM) | Existing service worker |
| Offline mode | Yes (Drift) | Yes (IndexedDB) | Different impl, same UX |
| Deep linking | Yes (Universal Links) | Yes (URL routing) | Automatic |
| Camera/file picker | Yes (native) | Yes (input type=file) | Native is smoother |
| Calendar sync | Yes (device_calendar) | Limited (Web Calendar API) | Native is better |
| Realtime | Yes (Supabase SDK) | Yes (Supabase SDK) | Same |
| Background sync | Yes (Workmanager) | Yes (Service Worker) | Different impl |
| App install | App Store / Play Store | Add to Home Screen | PWA is zero-install |

---

## 4. Team Structure

### Option A: Solo Flutter Developer (Lean)

```
Founder/CTO
    └── 1x Flutter Developer (full-stack mobile)
            ├── Flutter app development
            ├── Supabase integration
            ├── PWA enhancement
            └── App Store / Play Store deployment
```

**Timeline:** Phase 1 in 10-12 weeks (vs 8 with more devs)
**Cost:** Lowest
**Risk:** Single point of failure, slower delivery

### Option B: Small Team (Recommended)

```
Founder/CTO
    ├── 1x Senior Flutter Developer (lead)
    │       ├── Flutter architecture
    │       ├── Core features
    │       └── Code review
    ├── 1x Flutter Developer (mid-level)
    │       ├── Feature implementation
    │       ├── Widget tests
    │       └── Bug fixes
    └── 1x Backend/Integration Developer (part-time)
            ├── Supabase edge functions
            ├── PWA enhancement
            └── Push notification setup
```

**Timeline:** Phase 1 in 8 weeks, Phase 2 in 6 weeks
**Cost:** Moderate
**Risk:** Low — parallel development, code review

### Option C: Agency + In-House (Fastest)

```
Founder/CTO
    ├── Mobile Agency (2-3 devs)
    │       ├── Flutter app (all phases)
    │       └── App Store / Play Store
    └── In-House Developer (1x)
            ├── Supabase backend changes
            ├── PWA enhancement
            └── Knowledge transfer (becomes maintainer)
```

**Timeline:** Phase 1 in 6 weeks, Phase 2 in 4 weeks
**Cost:** Higher (agency rates)
**Risk:** Knowledge transfer gap — in-house dev must ramp up during agency work

### Recommendation: Option B

The small team approach gives the best balance of speed, cost, and knowledge retention. The senior Flutter dev sets the architecture and reviews code, the mid-level dev implements features in parallel, and the backend dev handles Supabase + PWA work.

---

## 5. Development Workflow

### Branch Strategy
```
main (production)
  ├── develop (staging)
  │     ├── feature/auth-biometric
  │     ├── feature/jobs-pipeline
  │     ├── feature/messaging-realtime
  │     └── ...
  └── hotfix/critical-bug
```

### CI/CD Pipeline (Codemagic)

```yaml
# codemagic.yaml
workflows:
  flutter-ios:
    name: iOS Build
    instance_type: mac_mini_m1
    environment:
      flutter: stable
      ios_signing:
        distribution_type: app_store
        bundle_identifier: com.forgecircle.app
    scripts:
      - flutter pub get
      - flutter analyze
      - flutter test
      - flutter build ipa --release
    artifacts:
      - build/ios/ipa/*.ipa
    publishing:
      app_store_connect:
        apple_id: $APPLE_ID
        password: $APP_STORE_CONNECT_PASSWORD
```

### Testing Strategy

| Test Type | Coverage Target | Tool |
|-----------|----------------|------|
| Unit tests | 80%+ | flutter_test |
| Widget tests | All screens | flutter_test |
| Integration tests | Critical paths | integration_test |
| Golden tests | Key components | flutter_test (matchesGoldenFile) |
| Performance tests | Dashboard, messaging | integration_test + timeline |
| Static analysis | 0 warnings | flutter analyze |
| E2E (PWA) | Smoke tests | Playwright (existing) |

### Code Quality Gates
1. `flutter analyze` — 0 warnings/errors
2. `dart format --set-exit-if-changed .` — formatted code
3. `flutter test` — all tests pass
4. Code review — at least 1 approval
5. No new linting issues

---

## 6. Budget Estimate (Option B)

### One-Time Costs

| Item | Cost |
|------|------|
| Apple Developer Program (annual) | $99/year |
| Google Play Console (one-time) | $25 |
| Codemagic CI/CD (annual) | $2,400/year |
| Firebase (Spark plan — free) | $0 |
| Sentry (Developer plan) | $26/month |
| App Store assets (design) | $500-1,000 |
| **Total one-time + year 1** | ~$4,200 |

### Development Costs (Option B — 3 devs)

| Role | Rate (India) | Rate (US) | Duration |
|------|-------------|-----------|----------|
| Senior Flutter Dev | $3-5K/mo | $8-12K/mo | 6 months (Phase 1-3) |
| Mid Flutter Dev | $2-3K/mo | $5-8K/mo | 6 months |
| Backend/Integration (part-time) | $1.5-2.5K/mo | $4-6K/mo | 6 months |

**India team (6 months):** $39-63K
**US team (6 months):** $102-156K
**Hybrid (senior US + 2 India):** $66-90K

### Ongoing (Post-Launch)

| Item | Monthly Cost |
|------|-------------|
| Supabase (existing) | Already paid |
| Codemagic | $200/month |
| Sentry | $26/month |
| Firebase | $0 (free tier) |
| Maintenance (1 dev, part-time) | $1-3K/month |

---

## 7. Risk Assessment

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| Flutter breaking changes | Low | Medium | Pin Flutter version, test before upgrading |
| Supabase SDK Flutter issues | Low | High | Maintain REST fallback via dio |
| App Store rejection | Medium | High | Follow guidelines, no hidden features, proper privacy policy |
| Play Store rejection | Low | Medium | Follow guidelines, proper data safety form |
| Performance on low-end devices | Medium | High | Profile on $100 Android phones, optimize images |
| Offline sync conflicts | Medium | Medium | Last-write-wins + server-wins for critical data |
| Push notification delivery | Low | Medium | FCM + APNs with fallback to in-app notifications |
| Team ramp-up time | Medium | Low | Senior dev sets architecture first, mid dev follows patterns |

---

## 8. Success Metrics

### Phase 1 (MVP) Success Criteria
- [ ] App approved by App Store + Play Store
- [ ] Student can: login, browse jobs, apply, message, view directory
- [ ] Alumni can: login, browse jobs, refer, mentorship, message, directory
- [ ] Push notifications working on both platforms
- [ ] Crash-free sessions > 99%
- [ ] App launch time < 3 seconds
- [ ] 100+ active users in first month

### Phase 2 Success Criteria
- [ ] Employer can: post job, manage pipeline, update applicant status
- [ ] Placement officer can: create drive, manage applicants, schedule interviews
- [ ] 500+ active users
- [ ] 4.0+ star rating on both stores

### Phase 3 Success Criteria
- [ ] Offline mode working (browse cached data when offline)
- [ ] Video mentorship sessions working
- [ ] 1000+ active users
- [ ] 4.5+ star rating

### Phase 4 Success Criteria
- [ ] PWA installable and working offline
- [ ] Localization (English + Hindi)
- [ ] Enterprise security features (screenshot prevention, root detection)
- [ ] 5000+ active users
- [ ] 4.5+ star rating sustained

---

## 9. Kotlin App Deprecation Plan

The existing Kotlin app at `ForgeCircle-Android/` will be deprecated:

1. **Phase 1 launch:** Remove Kotlin app from Play Store (unpublish, not delete)
2. **Code archival:** Keep repo as reference, add `DEPRECATED.md` with pointer to Flutter app
3. **User migration:** Push notification to existing Kotlin app users: "ForgeCircle has a new app! Download the new version."
4. **Data migration:** No local data to migrate (Room DB was unused)
5. **Security findings closure:** All Kotlin-specific security findings (SQLCipher, biometric, network security config) are closed by deprecation — they'll be reimplemented in Flutter

---

## 10. Technology Decisions Summary

| Decision | Choice | Alternatives Considered | Rationale |
|----------|--------|------------------------|-----------|
| Mobile framework | Flutter | React Native, Kotlin+Swift, Ionic | Best performance, single codebase, strong typing, offline support |
| State management | Riverpod | Bloc, Provider,GetX | Compile-safe, testable, no BuildContext dependency |
| Navigation | GoRouter | auto_route, Navigator 2.0 | Declarative, deep linking, web support |
| Local DB | Drift + SQLCipher | Hive, Isar, shared_preferences | Type-safe, reactive, encrypted, SQLite-compatible |
| HTTP | Dio + Supabase SDK | http, retrofit | Supabase for DB/auth/realtime, Dio for edge functions |
| Push | firebase_messaging | onesignal, local notifications | FCM is free, widely supported, existing setup |
| Biometric | local_auth | flutter_biometric | Official Flutter plugin, Face ID + fingerprint |
| Charts | fl_chart + syncfusion | charts_flutter, mp_chart | fl_chart is free, syncfusion has free community license |
| Video | jitsi_meet_flutter_sdk | agora, twilio | Jitsi is open-source, self-hostable, no per-minute cost |
| CI/CD | Codemagic | GitHub Actions, Bitrise | Flutter-native, free tier, App Store + Play Store auto-deploy |
| PWA | vite-plugin-pwa | Workbox (manual) | Auto-generates manifest + service worker, Vite-native |

---

## 11. Open Questions for Ashwin

1. **Video calls:** Jitsi (self-hosted, free) vs Agora (paid, better quality) vs Zoom SDK (paid, familiar)?
2. **Analytics:** Firebase Analytics (free, Google) vs Amplitude (free tier, better product analytics)?
3. **Crash reporting:** Sentry (cross-platform) vs Firebase Crashlytics (Google ecosystem)?
4. **Localization:** English + Hindi for launch, or English only? Other languages for Phase 4?
5. **Payments:** Are event payments / alumni contributions handled via existing web payment flow, or do we need in-app purchases (Apple's 30% cut)?
6. **Team:** Option B (small team) recommended — do you want to hire in India, US, or hybrid?
7. **Timeline:** Is the 8-week MVP timeline acceptable, or do you need faster?

---

*This document is the third and final part of the ForgeCircle Mobile Architecture proposal. See Part 1 for overview/tech stack/PWA strategy and Part 2 for module-by-module feature mapping.*
