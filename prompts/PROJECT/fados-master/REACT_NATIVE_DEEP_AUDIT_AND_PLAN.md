# React Native Migration — Deep Audit & Implementation Plan
**Project:** Forgecircle Alumni Platform
**Date:** 2026-06-16
**Auditor:** FADOS V4 Council (@SaaSArchitect + @SecurityAudit + @QAEngineer + @DebugDeep)
**Scope:** Full architectural, dependency, security, and feasibility audit for migrating the React 18 web frontend to React Native (iOS + Android).

---

## 0. Executive Summary

| Dimension | Finding | Risk |
|-----------|---------|------|
| **Codebase Size** | 613 JS/JSX/TS/TSX files, 46 component directories, 79 hooks | **P0** |
| **UI Rewrite Surface** | 100% of presentational layer (Tailwind + MUI + Radix + Headless UI) | **P0** |
| **Business Logic Reuse** | ~60-70% reusable (Supabase calls, TanStack Query hooks, auth logic) | **P1** |
| **Dependency Blockers** | 12 major web-only libraries requiring RN replacements | **P0** |
| **Auth Migration** | Supabase Auth RN-compatible; OAuth deep-linking requires native config | **P1** |
| **Realtime/Chat** | Supabase Realtime works in RN; messaging UI is a full rewrite | **P1** |
| **Payments** | Manual/mock only; no Stripe/ Razorpay SDK to migrate | **P2** |
| **Notifications** | No FCM/OneSignal/Expo Push exists; must build from scratch | **P0** |
| **Security** | No cert pinning, no biometric auth, no secure storage; all must be added | **P0** |
| **Testing** | 47+ unit tests exist for web; all need RN equivalents + detox/maestro E2E | **P1** |

**Verdict:** This is a **high-effort, high-risk rewrite of the presentation layer** with moderate backend/API compatibility. Estimated timeline: **4-7 months** for a feature-parity v1 with 2-3 senior React Native engineers.

---

## 1. Current Stack Architecture (Evidence)

### 1.1 Core Framework
- **React:** 18.3.1 (CRA-based, not Next.js)
- **Router:** react-router-dom v7.5.1 (BrowserRouter, Routes, Route, useNavigate)
- **State/Data:** TanStack Query v5.80.7 (35+ files use useQuery/useMutation)
- **Auth:** Supabase Auth JS v2.50.0 with custom `window.__sb__` singleton pattern
- **Realtime:** Supabase Realtime with custom channel registry (`_channelRegistry` on `window`)
- **Styling:** Tailwind CSS v3.4.17 + @tailwindcss/forms + @tailwindcss/typography
- **UI Libraries:** MUI v5.18.0, @radix-ui primitives, @headlessui/react, lucide-react, @heroicons/react

### 1.2 Module Inventory (Route-Level Features)
Based on `App.js` route mapping and component directories:

| Module | Route Prefix | Files | Complexity |
|--------|-------------|-------|------------|
| Auth / Onboarding | `/login`, `/register`, `/complete-profile` | 15+ | High (OAuth, OTP, approval flows) |
| Dashboard | `/dashboard` | 2 | Medium |
| Directory | `/directory`, `/alumni/:id` | 5+ | Medium |
| Events | `/events/*` | 10+ | High (payments, registrations, feedback, moderation) |
| Jobs | `/jobs/*` | 15+ | High (applications, tracking, alerts, employer flows) |
| Mentorship | `/mentorship/*` | 30+ | **Very High** (scheduling, calendar, requests, chat) |
| Messaging | `/messages` | 8+ | High (realtime, attachments, conversations) |
| Groups | `/groups/*` | 10+ | High (posts, polls, resources, announcements) |
| Alumni Giving | `/giving/*` | 8+ | High (payments, campaigns, recurring, leaderboard) |
| News | `/news/*` | 4+ | Low |
| Admin | `/admin/*` | 25+ | **Very High** (tables, charts, exports, queues) |
| Notifications | `/settings/notifications` | 4+ | Medium |
| Support | `/support` | 5+ | Medium |
| Profile / Settings | `/profile`, `/profile/security` | 8+ | Medium |

**Total routes in App.js:** ~60 distinct routes with role-based and feature-flag gating.

### 1.3 Auth & Authorization Architecture
- **AuthProvider** (`contexts/AuthContext.js`) manages session, profile, and permissions.
- **Permission Model:** `BASE_PERMISSIONS` object maps roles (alumni, student, employer, admin, super_admin) to string permissions.
- **Approval Workflow:** Profiles can be `pending`, `approved`, `rejected`, or `read-only`.
- **ProtectedRoute** component gates access by both authentication and permission strings.
- **Feature Flags:** `useFeatureFlag` + `useFeatureFlagChecker` hooks gate routes by `TIER_GATES` (starter/plus/enterprise/employer_pro).

**RN Impact:** AuthContext logic is ~80% reusable. The `window.__sb__` singleton and `window.ALUMNI_AUTH` patterns must be replaced with React Native-compatible secure storage (AsyncStorage + encrypted storage).

---

## 2. Dependency Inventory & React Native Compatibility

### 2.1 Web-Only / High-Replacement-Cost Libraries

| Library | Usage Intensity | RN Status | RN Alternative / Strategy | Effort |
|---------|----------------|-----------|---------------------------|--------|
| **@mui/material** | 36 import sites | **Web-only** | React Native Paper, @rneui/themed, or custom design system | **Very High** |
| **@mui/icons-material** | 14 import sites | **Web-only** | lucide-react-native, @expo/vector-icons, or Phosphor | Medium |
| **Tailwind CSS** | Entire codebase | **Web-only** | NativeWind (Tailwind for RN), or rewrite with StyleSheet | **Very High** |
| **tailwind-merge / clsx / cva** | 20 import sites | **Web-only** | Replace with NativeWind variants or custom logic | Medium |
| **@radix-ui/react-*** | 5 import sites | **Web-only** | RN doesn't need Radix (built-in a11y). Replace with RN primitives + custom modals | Medium |
| **@headlessui/react** | 8 import sites | **Web-only** | Replace with React Native built-ins or react-native-reanimated | Medium |
| **@tiptap/react + starter-kit + placeholder** | 3 import sites | **Web-only** | **WebView** with TipTap, or `react-native-pell-rich-editor`, or plain TextInput | **High** |
| **recharts** | 1 import site | **Web-only** | react-native-chart-kit, victory-native, or WebView | Medium |
| **react-big-calendar** | 8 import sites | **Web-only** | `react-native-calendars` or WebView wrapper | **High** |
| **jspdf** | 4 import sites | **Web-only** | `react-native-html-to-pdf` or server-side generation via API | Medium |
| **qrcode.react** | 3 import sites | **Web-only** | `react-native-qrcode-svg` | Low |
| **react-modal** | 1 import site | **Web-only** | `react-native-modal` or built-in Modal | Low |
| **dompurify** | 19 import sites | **Web-only** | `react-native-render-html` with allowed tags, or `insane` fork, or server-side sanitize | Medium |
| **@mui/x-date-pickers** | Low usage | **Web-only** | `@react-native-community/datetimepicker` | Medium |
| **moment** | 14 import sites | Legacy web | Replace with `date-fns` (already present) across all files | Medium |

### 2.2 Reusable / Compatible Libraries

| Library | RN Status | Notes |
|---------|-----------|-------|
| **react / react-dom** | Replace with `react-native` | JSX transforms change |
| **react-router-dom** | Replace with `@react-navigation/native` | Deepest architectural change |
| **@tanstack/react-query** | **Compatible** | `@tanstack/react-query` works in RN with AsyncStorage persister |
| **@supabase/supabase-js** | **Compatible** | Works in RN; requires `react-native-url-polyfill` and `AsyncStorage` for auth persistence |
| **axios** | **Compatible** | Already works in RN |
| **date-fns / date-fns-tz** | **Compatible** | Works in RN |
| **lucide-react** | Replace with `lucide-react-native` | Minor API changes |
| **@sentry/react** | Replace with `@sentry/react-native` | Configuration changes |
| **@vercel/analytics / speed-insights** | **Remove / Replace** | Vercel doesn't work in RN. Replace with PostHog, Mixpanel, or Amplitude |
| **recharts** | Replace with victory-native or chart-kit | Data shape reuse possible |

### 2.3 Styling Migration Strategy
The entire app uses **Tailwind CSS utility classes**. Migration options:

1. **NativeWind** (Recommended for speed): Use Tailwind classes in RN. Limited support for complex responsive breakpoints.
2. **StyleSheet + Design Tokens** (Recommended for quality): Extract colors/spacing from Tailwind config into a RN theme object. Rewrite all className strings.
3. **Tamagui / Dripsy** (Overkill): Full UI kit rewrite.

**Evidence:** Search found `tailwind-merge`, `class-variance-authority`, and `clsx` used in 20+ files. These are fundamentally web-class-string utilities.

---

## 3. Supabase & Backend Compatibility Deep Dive

### 3.1 Auth (`@supabase/supabase-js`)
- **Web pattern:** `window.__sb__` singleton with `detectSessionInUrl: true` (for OAuth callbacks).
- **RN pattern:** Must use `react-native-url-polyfill`, `@supabase/auth-helpers-react-native`, and `AsyncStorage` or `expo-secure-store` for session persistence.
- **OAuth / Deep Linking:** OAuth providers (Google, etc.) require `Linking` API + custom URL scheme (`forgecircle://auth/callback`).
- **OTP / Magic Link:** Email links must be handled via Universal Links / App Links, not `window.location`.

### 3.2 Realtime & Messaging
- **Current:** Custom `RealtimeProvider` with `_channelRegistry` on `window`. Uses `onPostgresChangesOnce`, `ensureChannelSubscribed`.
- **RN Status:** Supabase Realtime works in RN identically. The channel registry logic is reusable but `window` references must be abstracted to a module-level singleton.
- **Messaging:** `Messages` component uses realtime for DMs. In RN, this needs `@react-native-community/netinfo` for connection awareness + background notification handling.

### 3.3 Storage (File Uploads)
- **Current:** `supabase.storage.from('avatars').upload()` and similar for resumes, event images, news images, support attachments.
- **RN Status:** Supabase Storage JS client works in RN. File objects change from `File` / `Blob` to `react-native-image-picker` / `expo-document-picker` response objects.
- **Upload Patterns:**
  - Avatar uploads: `Profile.js`, `CreateGroup.js`, `NewsDetailPage.jsx`
  - Resume/CV: `JobApplyForm.js`, `ApplicationTracking.js`, `ManageJobApplications.js`
  - Event images: `EditEvent.js`, `CreateEvent.js`
  - Support attachments: `supportAttachments.js`

### 3.4 RLS & Security
- **Current:** All data access goes through Supabase RLS policies. Frontend uses `.rpc()` for admin bypass operations.
- **RN Status:** No changes needed on backend. RLS policies are client-agnostic.
- **Mobile Security Gap:** No certificate pinning, no root/jailbreak detection, no obfuscation. See Section 7.

---

## 4. Feature-by-Feature Migration Complexity

### 4.1 Auth & Onboarding — **Complexity: HIGH**
- Screens: Login, Register (EnhancedRegister), ForgotPassword, UpdatePassword, ProfileCompletion, VerifyEmail, PendingApproval, RejectionPage, AuthCallback.
- **Challenges:**
  - OAuth flows need native deep linking.
  - `AuthListener` uses browser-based session detection.
  - `window.ALUMNI_AUTH` global state must be replaced with MMKV / AsyncStorage.
  - Role selection and approval flow UI is MUI-heavy.

### 4.2 Dashboard — **Complexity: MEDIUM**
- `AlumniDashboard` and `AdminDashboard`.
- **Challenges:** Admin dashboard has charts (`recharts`), tables (`@tanstack/react-table`), and CSV exports. Tables do not exist in RN — must use flat-list with custom rows or WebView for complex tables.

### 4.3 Directory — **Complexity: MEDIUM**
- Search, filters, profile cards, public profile view.
- **Challenges:** `DirectoryPage` uses responsive grid layouts. In RN, this becomes FlatList/SectionList with filters in a bottom sheet.

### 4.4 Events — **Complexity: VERY HIGH**
- Calendar views (`react-big-calendar`), event creation with rich forms, payment integration, RSVP, waitlist, feedback.
- **Challenges:**
  - Calendar is the biggest blocker. `react-big-calendar` has no RN equivalent with the same feature set.
  - Event payments are manual/mock (no Stripe), but proof upload flow needs camera/photo library access.
  - Event creation/editing uses many MUI form components.

### 4.5 Jobs — **Complexity: VERY HIGH**
- Job listings, posting, applications, tracking, alerts, employer flows.
- **Challenges:**
  - Resume upload/download is critical and must use native file pickers.
  - `ApplicationTracking` and `ManageJobApplications` are dense data tables.
  - Job alerts and email-like notifications need background processing.

### 4.6 Mentorship — **Complexity: VERY HIGH**
- Largest module: 30+ files. Mentor directory, registration, scheduling, calendar, chat, requests, status banners.
- **Challenges:**
  - `SessionsCalendar.js` and `MentorshipCalendar.jsx` use `react-big-calendar`.
  - Scheduling UI with time slots is complex MUI.
  - Mentorship chat overlaps with messaging module but has its own logic.

### 4.7 Messaging — **Complexity: VERY HIGH**
- Conversation list, chat window, new conversation modal, attachments, realtime updates.
- **Challenges:**
  - Chat UI must be rebuilt with `react-native-gifted-chat` or similar.
  - Image/file attachments need camera roll and document picker.
  - Realtime presence/typing indicators need native websocket resilience.
  - Push notifications for new messages are **mandatory** for a good mobile experience and do not exist today.

### 4.8 Groups — **Complexity: HIGH**
- Group creation, detail, posts, polls, resources, announcements, member management.
- **Challenges:**
  - `GroupDetail.js` is massive (45 file upload references alone).
  - `CreateGroup.js` has avatar upload and form validation.
  - Polls and announcements need rich UI equivalents.

### 4.9 Alumni Giving — **Complexity: HIGH**
- Campaigns, contributions, recurring schedules, leaderboard, payment verification.
- **Challenges:**
  - `AdminAlumniGivingPage.js` is extremely dense with tables and modals.
  - Payment verification queue needs secure handling of PII in mobile context.
  - Leaderboard needs charting library.

### 4.10 Admin Console — **Complexity: EXTREME**
- 25+ files. User management, role management, content approval, CSV import/export, analytics, activity logs, security checks, data verification, payment verification, campaign review, email templates, support queue.
- **Challenges:**
  - Most admin features are data-heavy tables. RN is poor at tables.
  - CSV import/export is file-system heavy.
  - Analytics uses charts (`recharts`).
  - Email template editor uses TipTap rich text.
  - **Recommendation:** Do not build admin in RN. Keep admin as web-only or responsive web app. This alone cuts scope by ~25%.

---

## 5. Mobile-Native Capabilities Gap Analysis

### 5.1 Push Notifications
- **Current State:** Feature flag `news_push_notifications_enabled` exists but no FCM/OneSignal/Expo Push integration found.
- **RN Requirement:**
  - iOS: APNS via Firebase Cloud Messaging or OneSignal.
  - Android: FCM.
  - Must integrate with Supabase database to store device tokens.
  - Must handle token refresh and user-to-device mapping.
- **Backend Dependency:** Needs new Supabase tables/functions for device token management.

### 5.2 Deep Linking / Universal Links
- **Current State:** None. OAuth callback uses `window.location`.
- **RN Requirement:**
  - Configure `forgecircle://` URL scheme.
  - iOS Universal Links (`applinks:forgecircle.com`).
  - Android App Links.
  - Map routes: `/jobs/:id`, `/events/:id`, `/messages/:conversationId`, `/directory/:userId`.

### 5.3 Offline Support
- **Current State:** TanStack Query has 5-minute staleTime, but no offline persistence.
- **RN Requirement:**
  - `@tanstack/react-query-persist-client` with `AsyncStorage` or MMKV.
  - Background sync for messages, form submissions.
  - `NetInfo` integration for connectivity-aware UI.

### 5.4 Biometric Authentication
- **Current State:** None.
- **RN Requirement:** `react-native-biometrics` or `expo-local-authentication` for app lock / sensitive action confirmation (admin operations, payment approvals).

### 5.5 Camera / Photo / Document Access
- **Current State:** File inputs (`<input type="file">`) for web.
- **RN Requirement:**
  - `react-native-image-picker` or `expo-image-picker` for avatars, event images, proof uploads.
  - `expo-document-picker` for resumes, support attachments.
  - Permissions handling (iOS photo library, Android storage scopes).

### 5.6 Background Processing
- **Current State:** Web app runs in foreground only.
- **RN Requirement:**
  - Background push notification handling.
  - Background message sync (Supabase realtime reconnect).
  - Background fetch for job alerts, event reminders.

---

## 6. Security & Privacy Audit for Mobile

### 6.1 Current Web Security (Evidence-Based)
- **Secrets:** No hardcoded API keys found in source (uses `process.env.REACT_APP_SUPABASE_URL/ANON_KEY`).
- **Auth:** Session tokens managed by Supabase with auto-refresh.
- **Storage:** No localStorage usage for sensitive data found (custom `window.ALUMNI_AUTH` is runtime-only).
- **Sanitization:** `DOMPurify` used in 19 files for HTML rendering.
- **RLS:** Heavy reliance on Supabase RLS (verified via schema.sql and API usage).

### 6.2 Mobile-Specific Risks (New)
| Risk | Severity | Mitigation |
|------|----------|------------|
| **JWT in AsyncStorage** | **P0** | Use `expo-secure-store` (iOS Keychain / Android Keystore) or `react-native-mmkv` encrypted |
| **Certificate Pinning** | **P1** | Implement `react-native-ssl-pinning` or TrustKit wrapper |
| **Screenshot / Screen Recording** | **P2** | iOS `UIApplication.shared.isIdleTimerDisabled` / Android `FLAG_SECURE` for sensitive screens |
| **Jailbreak / Root Detection** | **P2** | Integrate `jail-monkey` or similar |
| **Biometric Fallback** | **P1** | Require biometric for admin actions, payment approvals, profile edits |
| **Push Token Hijacking** | **P1** | Secure device token storage, bind tokens to user_id + device_id |
| **File Upload Validation** | **P1** | Reuse server-side `fileValidation.js` logic; add client-side mime-type checks |
| **Deep Link Hijacking** | **P1** | Verify signature on Android App Links; use HTTPS-only Universal Links on iOS |

---

## 7. Testing Strategy

### 7.1 Current Test Infrastructure
- **Unit:** Jest + React Testing Library (CRA default). 47+ unit tests exist across mentorship, admin, support, feature flags.
- **E2E:** Playwright (tests/e2e/). 20+ E2E specs including messaging, visual regression, smoke tests.
- **Mocks:** MSW (Mock Service Worker) configured.

### 7.2 RN Testing Requirements
| Layer | Tool | Effort |
|-------|------|--------|
| **Unit** | Jest + `@testing-library/react-native` | Medium (rewrite render calls) |
| **Integration** | Jest + MSW (still valid) | Low (API layer unchanged) |
| **E2E** | Maestro or Detox | **High** (rewrite all Playwright specs) |
| **Visual Regression** | Storybook RN or Chromatic (limited) | High |

### 7.3 Test Migration Notes
- All web-specific assertions (`getByRole`, `getByLabelText` with ARIA) must become `getByTestId` or RN-specific queries.
- Playwright fixtures (seed scripts) are Node-based and **reusable** for RN E2E with minor adaptation.
- Screenshot testing needs different baseline dimensions (iPhone 15, Pixel 8).

---

## 8. Phased Implementation Plan

### Phase 0: Foundation & Decision Gate (Weeks 1-2)
**Goal:** Prove technical feasibility before committing to full rewrite.

- [ ] **P0** Scaffold RN project with Expo or bare React Native CLI.
- [ ] **P0** Integrate `@supabase/supabase-js` with RN polyfills and secure storage.
- [ ] **P0** Implement Auth flow (login + OAuth deep link) in RN as a spike.
- [ ] **P0** Prove Supabase Realtime works in RN (simple chat channel test).
- [ ] **P0** Pick and validate UI strategy: NativeWind vs StyleSheet vs Tamagui.
- [ ] **P0** **GO/NO-GO decision gate.** If OAuth or Realtime fails, stop.

### Phase 1: Core Shell & Auth (Weeks 3-6)
**Goal:** Working app shell with auth, navigation, and profile.

- [ ] **P0** Set up `@react-navigation/native` with bottom tabs + stack navigators.
- [ ] **P0** Port `AuthContext` logic (exclude `window` dependencies).
- [ ] **P0** Port `useFeatureFlag` and `useFeatureFlagChecker` hooks.
- [ ] **P0** Implement Login, Register, ForgotPassword, UpdatePassword screens.
- [ ] **P0** Implement Profile view/edit (avatar upload via image picker).
- [ ] **P0** Dashboard shell with role-based routing.
- [ ] **P1** Deep linking configuration (`forgecircle://` + Universal Links).

### Phase 2: Directory & News (Weeks 7-9)
**Goal:** Low-complexity modules to build velocity.

- [ ] **P1** Directory search + filter (FlatList, debounced search).
- [ ] **P1** Alumni profile detail view.
- [ ] **P1** News list + detail.
- [ ] **P1** Notification bell + in-app notification list.
- [ ] **P2** Basic push notification setup (FCM + APNS) for news.

### Phase 3: Events & Groups (Weeks 10-14)
**Goal:** Medium-complexity social features.

- [ ] **P1** Events list + detail (no calendar yet).
- [ ] **P1** RSVP / registration flow.
- [ ] **P1** Group list + detail.
- [ ] **P1** Group posts + announcements.
- [ ] **P2** Event creation (admin) with image upload.
- [ ] **P2** Group creation with avatar upload.
- [ ] **P2** Event payments (manual proof upload with camera).

### Phase 4: Jobs & Mentorship (Weeks 15-20)
**Goal:** High-complexity modules.

- [ ] **P1** Job listings + search.
- [ ] **P1** Job detail + in-app apply (resume upload).
- [ ] **P1** Application tracking (simplified list view).
- [ ] **P1** Mentor directory.
- [ ] **P1** Mentorship request flow.
- [ ] **P2** Mentorship chat (react-native-gifted-chat + Supabase realtime).
- [ ] **P2** Session scheduling (simplified calendar view).
- [ ] **P2** Job alerts (background fetch).

### Phase 5: Messaging & Alumni Giving (Weeks 21-24)
**Goal:** Realtime and payment features.

- [ ] **P0** Messaging: Conversation list + chat window.
- [ ] **P0** Message attachments (camera / photo library / documents).
- [ ] **P1** Push notifications for DMs and mentorship messages.
- [ ] **P1** Alumni Giving campaigns list + detail.
- [ ] **P1** Contribution flow.
- [ ] **P2** Recurring schedules view.
- [ ] **P2** Giving leaderboard.

### Phase 6: Admin & Polish (Weeks 25-28)
**Goal:** Complete remaining features and ship.

- [ ] **P2** Simplified admin dashboard (charts with victory-native).
- [ ] **P2** User management (search + detail, not heavy tables).
- [ ] **P2** Content moderation queue.
- [ ] **P2** Analytics export (RPC calls, minimal UI).
- [ ] **P2** E2E test suite (Maestro covering critical paths).
- [ ] **P2** Beta TestFlight + Play Console Internal Testing.
- [ ] **P3** Performance optimization (list virtualization, image caching).
- [ ] **P3** Accessibility audit (screen reader, VoiceOver/TalkBack).

### Phase 7: Security Hardening (Weeks 29-30)
**Goal:** Enterprise-grade mobile security.

- [ ] **P1** Migrate session storage to encrypted storage.
- [ ] **P1** Certificate pinning.
- [ ] **P2** Jailbreak/root detection.
- [ ] **P2** Screenshot blocking on sensitive screens.
- [ ] **P2** Biometric lock for admin/payment flows.
- [ ] **P3** App attestation (DeviceCheck / SafetyNet).

---

## 9. Architectural Decisions (ADRs)

### ADR-1: Expo vs Bare React Native
**Decision:** Start with **Expo SDK 51+** (managed workflow) for speed.
**Rationale:**
- Deep linking, push notifications, image picker, and secure storage are all first-party Expo modules.
- EAS Build simplifies CI/CD for TestFlight/Play Console.
- If native modules are needed later (e.g., advanced TrustKit), eject to bare workflow.

### ADR-2: NativeWind vs StyleSheet
**Decision:** **NativeWind v4** for v1, with a migration path to StyleSheet for hot paths.
**Rationale:**
- Preserves Tailwind familiarity for the existing web team.
- Reduces initial rewrite time by ~30%.
- Accept performance trade-off on lists; optimize later with StyleSheet.

### ADR-3: Admin Console Scope
**Decision:** **Admin console is web-only in v1.**
**Rationale:**
- Admin features are table-heavy and used by a tiny user segment.
- Building admin in RN adds ~8 weeks with minimal user value.
- Admins can use the responsive web app on tablets.

### ADR-4: Navigation Strategy
**Decision:** `@react-navigation/native` v6+ with Bottom Tabs + Native Stack.
**Rationale:**
- `react-router-native` exists but is less mature and community is small.
- Bottom tabs map to main modules: Dashboard, Directory, Events, Jobs, Messages.
- Deep linking is well-supported.

### ADR-5: State Management
**Decision:** Keep **TanStack Query** + React Context. No Redux.
**Rationale:**
- TanStack Query is already the dominant pattern (35+ files).
- AuthContext logic ports directly.
- Adding Redux/Zustand is unnecessary complexity.

---

## 10. Risk Register

| ID | Risk | Probability | Impact | Mitigation |
|----|------|-------------|--------|------------|
| R1 | OAuth deep linking fails on iOS/Android | Medium | **Critical** | Phase 0 spike; test with real OAuth providers before committing |
| R2 | Calendar module (Events/Mentorship) too complex for RN | High | **Critical** | Use WebView for calendar in v1; replace with native in v2 |
| R3 | Team lacks React Native expertise | High | **High** | Hire 1 senior RN engineer; train existing team during Phase 0 |
| R4 | Realtime messaging unreliable in background | Medium | **High** | Implement push notifications as primary delivery; realtime as UI sync |
| R5 | Supabase storage upload patterns incompatible | Low | **Medium** | Phase 0 spike with image-picker + upload |
| R6 | MUI component rewrite takes 2x estimated time | High | **High** | Use NativeWind + prebuilt RN component libraries to accelerate |
| R7 | Admin users demand mobile admin | Medium | **Medium** | Explicitly scope admin out of v1; provide tablet-optimized web |
| R8 | Apple/Google reject app for IAP / payment policy | Medium | **Critical** | Use manual bank transfer/mock mode; do not process real payments in app |
| R9 | Performance issues with FlatList in Directory/Jobs | Medium | **Medium** | Use `react-native-reanimated` + FlashList (Shopify) for large lists |
| R10 | Secure storage migration breaks web auth | Low | **Medium** | Maintain separate auth persistence strategies for web and mobile |

---

## 11. Rollback & Parallel Strategy

### Parallel Web + Mobile
- **Do NOT discontinue the web app.** The web app is the primary revenue channel.
- The RN app is an **additional channel**.
- Backend (Supabase RLS, RPCs, tables) remains the single source of truth.

### Monorepo Option
Consider migrating to a monorepo with:
```
packages/
  shared/         # TanStack Query hooks, Supabase client config, types, utils
  web/            # Current CRA app (stripped of shared logic)
  mobile/         # Expo/React Native app
```
This allows shared business logic to be maintained in one place.

### Rollback Criteria
- If Phase 0 (supabase auth + realtime spike) takes > 3 weeks, reconsider Capacitor instead.
- If calendar/mentorship modules cannot be simplified by Week 18, cut scope and ship without them.

---

## 12. Resource Estimate

| Role | Count | Duration |
|------|-------|----------|
| Senior React Native Engineer | 1 | Full project (7 months) |
| React/React Native Engineer | 2 | Phases 2-6 (5 months) |
| Backend Engineer (Supabase) | 0.5 | Push notifications, deep link backend (2 months) |
| UI/UX Designer (Mobile) | 0.5 | Mobile-specific flows, bottom sheet patterns (3 months) |
| QA / E2E Engineer | 0.5 | Phases 5-7 (3 months) |

**Total Engineering Time:** ~14 person-months.
**Cost Estimate (US market):** $140k - $210k in contractor/freelancer costs, or ~$350k - $500k in fully-loaded US FTEs.

---

## 13. Evidence & Claims Reconciliation

### Proven Facts (Verified by Source Code)
1. The app uses `react-router-dom` v7 with BrowserRouter — incompatible with RN.
2. Tailwind CSS is the primary styling system — incompatible with RN.
3. MUI v5 is used heavily in forms and admin tables — incompatible with RN.
4. Supabase Auth and Realtime are used with `window` singletons — needs abstraction but JS SDK is RN-compatible.
5. There are **no existing native modules, no PWA manifest, no service worker, and no push notification integration**.
6. The payment system is manual/mock only (no Stripe/Razorpay SDK in frontend).
7. Feature flags and tier gates are pure JS logic — 100% reusable.
8. There are 613 source files in the frontend — this is a large application.

### Assumptions (Not Verified)
1. Backend can scale to mobile traffic (assumed true; same Supabase project).
2. Apple/Google will approve the app with manual payment flows (requires app store policy review).
3. Users actually want a native app vs. responsive web (no user research evidence found).

### Unknowns (Require Investigation)
1. Exact performance characteristics of NativeWind on low-end Android devices.
2. Whether `react-native-big-calendar` or `react-native-calendars` can satisfy Events/Mentorship requirements.
3. Apple App Store policy on alumni directory apps with user-generated content (moderation requirements).

---

## 14. Next Steps (Immediate Actions)

1. **Read** this audit with the team and decide on **GO / NO-GO** for React Native.
2. **If GO:** Run the Phase 0 spike (2 weeks). Success criteria:
   - Login with email/password works.
   - Google OAuth works with deep linking.
   - Realtime channel receives a test broadcast.
   - Avatar upload from camera roll succeeds.
3. **If NO-GO / Too Risky:** Consider **Capacitor** as a 4-week alternative to get App Store presence with existing code.
4. **Regardless:** Create a **monorepo branch** to extract shared hooks/utils into a `packages/shared` directory.

---

*Generated by FADOS V4 Deep Audit*
*Evidence before confidence. No claims of completeness without verification.*
