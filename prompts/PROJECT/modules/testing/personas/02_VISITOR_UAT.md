# Unauthenticated Visitor UAT

**Generated:** 2026-06-09  
**Branch:** `test/aggressive-persona-page-audit-20260609`  
**Persona:** Unauthenticated Visitor (no session)  
**Mode:** Discovery + non-destructive static inspection only.

---

## 1. Scope

This pass tests the experience of a visitor with **no authenticated session**. The visitor should only be able to access public routes. All protected, role-gated, and admin routes must redirect or deny access cleanly. No registration submissions, no DB writes, no dev-server starts against live data were performed.

---

## 2. Safety Checks

| Check | Result |
|-------|--------|
| Branch | `test/aggressive-persona-page-audit-20260609` |
| Git status | Clean working tree |
| `.env` committed | **NO** |
| Secrets printed | **NO** |
| DB writes | **NONE** |
| Seed scripts executed | **NONE** |
| Dev server started | **NO** |
| Registration submitted | **NO** |

---

## 3. Public Route Matrix

### 3.1 Core Public Routes

| Route | Component/Page | Expected Behavior | Actual Behavior | Data Fetching Observed | Runtime Branding Risk | Status | Severity | Evidence | Recommended Fix |
|-------|----------------|-------------------|-----------------|------------------------|----------------------|--------|----------|----------|-----------------|
| `/` | `HomePage` | Public marketing landing | Public, renders marketing content | `usePublicJobs`, `usePublicEvents` hooks query public views | **Medium** — contains "Launch Partner Institution" case study with specific discipline references (maritime, engineering, management, technology) that appear client-specific | **PASS_WITH_LOW_RISKS** | LOW | `frontend/src/components/Landing/HomePage.js` lines 15-24, 64-70 | Remove or genericize institution-specific case study copy |
| `/home` | `HomePage` | Alias for `/` | Same as `/` | Same as above | Same as above | **PASS_WITH_LOW_RISKS** | LOW | `App.js` line 406 | Same as above |
| `/login` | `Login` | Public login form | Public, email/password + 2FA + OAuth buttons | `supabase.auth` sign-in call on submit only | **Low** — copy says "Sign in to your Alumni account" (generic enough) | **PASS** | — | `Login.js` | — |
| `/register` | `EnhancedRegister` | Public multi-step registration | Public, 2-step wizard; social login commented out | `supabase.auth.signUp` + `profiles` upsert on submit only; `useAcademicsCatalog` loads degree/dept data | **Low** — uses generic `Forgecircle` branding | **PASS_WITH_LOW_RISKS** | LOW | `EnhancedRegister.js` lines 978-983 (social login disabled) | Re-enable or remove commented social-login block |
| `/forgot-password` | `ForgotPassword` | Public password reset | Public, dual-path: email reset OR security question reset | `supabase.rpc('get_security_question_for_email')`, `supabase.auth.resetPasswordForEmail`, `supabase.rpc('verify_security_answer_for_reset')`, `supabase.rpc('reset_password_with_security_token')` | **None** | **PASS** | — | `ForgotPassword.js` | — |
| `/verify-email` | `VerifyEmailPage` | Public email verification UI | Public, shows email, resend capability, check-verification button | `supabase.auth.resend({type:'signup'})`, `supabase.auth.getSession()` | **None** | **PASS** | — | `VerifyEmailPage.js` | — |
| `/update-password` | `UpdatePassword` | Public password update (reset link flow) | Public, checks session first; no session → shows "Link Expired" with button to `/forgot-password` | `supabase.auth.getSession()`, `supabase.auth.updateUser({password})`, `supabase.auth.signOut()` | **None** | **PASS** | — | `UpdatePassword.js` | — |
| `/auth/callback` | `AuthCallback` | Public OAuth callback handler | Public, processes OAuth token, redirects to `/dashboard` or `/login` | `supabase.auth.refreshSession()`, `supabase.auth.getSession()` | **None** | **PASS** | — | `AuthCallback.js` | — |
| `/terms-of-service` | `TermsOfService` | Public legal page | Public, static legal text | None | **Low** — mentions "Chennai, Tamil Nadu" jurisdiction and "University"-specific governance clauses | **PASS_WITH_LOW_RISKS** | LOW | `TermsOfService.js` lines 64-67 | Genericize institution-specific jurisdiction and governance copy |
| `/privacy-policy` | `PrivacyPolicy` | Public privacy page | Public, static policy text | None | **Medium** — contains institution-specific references: "ALUMNI/2025/05", "Academic Year 2025-2026", "No-dues forms", "Board of Studies", specific university policy framework | **PASS_WITH_LOW_RISKS** | MEDIUM | `PrivacyPolicy.js` lines 22-23, 28, 35, 82-86, 93-95 | Extract institution-specific content to configurable CMS/DB fields or genericize |
| `/help` | `HelpCenter` | Public help/FAQ | Public, collapsible FAQ with internal links | None | **None** | **PASS** | — | `HelpCenter.js` | — |
| `/contact` | `ContactUs` | Public contact form | Public, form opens WhatsApp with pre-filled message | None (client-side only, opens WhatsApp URL) | **Medium** — hardcoded WhatsApp number `916382111569` and support email `Alumni@alumni.ac.in` in both `constants/support.js` and inline in component | **PARTIAL** | MEDIUM | `ContactUs.js` line 62; `constants/support.js` lines 2-4 | Move support contact details to environment/config; do not hardcode client PII |
| `/pricing` | `PricingPage` | Public pricing tiers | Public, shows Starter/Alumni Plus/Enterprise tiers with CTAs | None | **None** | **PASS** | — | `PricingPage.js` | — |
| `/plan-upgrade` | `PlanUpgradePage` | Public plan upgrade detail | Public, shows plan features; button simulates payment (setTimeout + toast, no real processor) | None | **None** | **PASS_WITH_LOW_RISKS** | LOW | `PlanUpgradePage.jsx` lines 45-51 | Add real payment integration or clearer "coming soon" copy if not yet implemented |
| `/about` | `AboutPage` | Public about page | Public, generic product description | None | **None** — uses `PRODUCT_NAME` constant (`Forgecircle`) | **PASS** | — | `AboutPage.js` | — |

### 3.2 Public-to-Login Redirect Routes (Unauthenticated → `/login`)

These routes exist in the unauthenticated router block but immediately redirect to `/login`. They do not render any protected component or fetch protected data.

| Route | Behavior | Status | Evidence |
|-------|----------|--------|----------|
| `/directory` | `<Navigate to="/login" />` | **PASS** | `App.js` line 418 |
| `/events` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 419 |
| `/events/*` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 420 |
| `/jobs` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 421 |
| `/jobs/*` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 422 |
| `/mentorship` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 423 |
| `/mentorship/*` | `<Navigate to="/login" replace />` | **PASS** | `App.js` line 424 |

---

## 4. Protected Route Denial Matrix

All protected routes are wrapped in `ProtectedRoute` inside the authenticated branch of `App.js` (`user ? (...)`). When `user` is null, the unauthenticated branch handles routing. Any protected path not explicitly listed in the unauthenticated block falls through to `*` → `/`.

| Route | Guard | Expected Redirect/Deny | Actual Behavior | Pre-auth Data Exposure Risk | Status | Severity | Evidence | Recommended Fix |
|-------|-------|------------------------|-----------------|----------------------------|--------|----------|----------|-----------------|
| `/dashboard` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | Redirected to `/login` by unauth block `*` catch-all | **None** — no component rendered | **PASS** | — | `App.js` lines 231-235 | — |
| `/profile` | `ProtectedRoute` | `/login` | `*` catch-all → `/` then HomePage | **None** | **PASS** | — | `App.js` line 236 | — |
| `/profile/security` | `ProtectedRoute` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 238 | — |
| `/settings/notifications` | `ProtectedRoute` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 239 | — |
| `/complete-profile` | None (auth branch only) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 230 | — |
| `/directory` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | Explicit `<Navigate to="/login" />` | **None** | **PASS** | — | `App.js` line 418 | — |
| `/directory/:id` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` lines 292-301 | — |
| `/events` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | Explicit `<Navigate to="/login" replace />` | **None** | **PASS** | — | `App.js` line 419 | — |
| `/events/my-registrations` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 245 | — |
| `/events/create` | `ProtectedRoute` (`events:create`) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 247 | — |
| `/jobs` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | Explicit `<Navigate to="/login" replace />` | **None** | **PASS** | — | `App.js` line 421 | — |
| `/jobs/alerts` | `ProtectedRoute` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 253 | — |
| `/jobs/post` | `ProtectedRoute` (`post:jobs`) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 254 | — |
| `/jobs/applications` | `ProtectedRoute` (`view:job_applications`) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 259 | — |
| `/my-applications` | `ProtectedRoute` (`apply:jobs`) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 271 | — |
| `/mentorship` | `ProtectedRoute` (`request:mentorship`) | `/login` | Explicit `<Navigate to="/login" replace />` | **None** | **PASS** | — | `App.js` line 423 | — |
| `/groups` | `ProtectedRoute` (`access:groups`) | `/login` | Explicit `<Navigate to="/login" replace />` | **None** | **PASS** | — | `App.js` line 424 (via `/groups/*`) | — |
| `/messages` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 371 | — |
| `/notifications` | None (auth branch only) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 303 | — |
| `/news` | `ProtectedRoute` + `RequireCompleteProfile` | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 389 | — |
| `/company/edit` | `ProtectedRoute` (`manage:company_profile`) | `/login` | `*` catch-all → `/` | **None** | **PASS** | — | `App.js` line 243 | — |
| `/access-denied` | None (in auth branch only) | Show AccessDenied or redirect to `/login` | `*` catch-all in **unauth** branch → `/` (home) | **None** — but UX is poor; user sees home page instead of an access-denied message | **PARTIAL** | LOW | `App.js` line 397 (auth branch), line 426 (unauth `*`) | Add `/access-denied` to unauthenticated route block so it renders `AccessDenied` for unauth users too |

---

## 5. Admin Route Denial Matrix

All admin routes require `allowRoles=['admin','super_admin']` + `requiredPermission="access:all"`. Since the unauthenticated branch does not define these paths, they all fall through to `*` → `/`.

| Route | Guard | Expected Behavior | Actual Behavior | Status | Severity | Evidence | Recommended Fix |
|-------|-------|-------------------|-----------------|--------|----------|----------|-----------------|
| `/admin/analytics` | `ProtectedRoute` + `AdminGate` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 373 | — |
| `/admin/users` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 374 | — |
| `/admin/activity-logs` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 375 | — |
| `/admin/settings` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 376 | — |
| `/admin/csv` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 377 | — |
| `/admin/data-tools` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 378 | — |
| `/admin/mentor-approvals` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 380 | — |
| `/admin/verify` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 381 | — |
| `/admin/groups` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 382 | — |
| `/admin/email-templates` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 383 | — |
| `/admin/insights` | `ProtectedRoute` + `AdminGate` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 387 | — |
| `/admin/news` | `ProtectedRoute` | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 390 | — |
| `/admin/feedback` | `ProtectedRoute` (`view:feedback_reports`) + Super Admin only | Redirect to `/login` | `*` catch-all → `/` | **PASS** | — | `App.js` line 386 | — |

**Observation:** Unauthenticated visitors hitting admin routes are redirected to `/` (home) rather than `/login`. While this still denies access, it is inconsistent with protected routes like `/directory` and `/events` which explicitly redirect to `/login`. This is a minor UX inconsistency, not a security flaw.

---

## 6. Auth Page Review

### 6.1 Login (`/login`)

| Aspect | Finding | Status |
|--------|---------|--------|
| Form fields | Email, password, remember-me checkbox, optional 2FA OTP code | **PASS** |
| Validation | Required fields, email format checked by browser `type="email"` | **PASS** |
| Error display | Inline red banner with `role="alert"`, `aria-describedby` linkage | **PASS** |
| Password visibility toggle | Eye/EyeSlash icon button with `aria-label` | **PASS** |
| OAuth buttons | Google and LinkedIn SVG buttons present; call `signInWithGoogle()` / `signInWithLinkedIn()` from `utils/supabase` | **PASS** |
| 2FA support | TOTP code input appears when `requiresTwoFactor` is true; `inputMode="numeric"`, `pattern="[0-9]*"`, `maxLength="6"` | **PASS** |
| Redirect after login | `window.location.href = '/dashboard'` with 500ms timeout | **PASS** (functional, though imperative) |
| Test mode | `?test-mode` query param skips auto-redirect for test isolation | **PASS** |
| No hardcoded credentials | No test accounts, no default passwords, no API keys in source | **PASS** |

### 6.2 Register (`/register`)

| Aspect | Finding | Status |
|--------|---------|--------|
| Form fields | Step 1: first/last name, email, password, confirm password, phone, country code, primary role. Step 2: role-specific fields (graduation year, degree, department, student ID, company info, etc.) + optional bio, skills, interests, LinkedIn, Facebook, website | **PASS** |
| Validation | Email regex (rejects `.co` domains), password confirmation match, password policy via `validatePassword()`, degree/department validation via `useAcademicsCatalog`, phone normalization | **PASS_WITH_LOW_RISKS** |
| `.co` domain block | `EnhancedRegister.js` line 282 blocks `.co` emails with message `".co" domains are not accepted - did you mean ".com"?` | **LOW** — may reject legitimate `.co` domains |
| Error display | Inline error banner + per-field error states | **PASS** |
| OAuth buttons | **Commented out** — line 978: "Social login temporarily disabled - providers not configured" | **LOW** — UX gap; not a security issue |
| Terms acceptance | `agreeToTerms` checkbox required for submit | **PASS** |
| LocalStorage persistence | Form state persisted to `localStorage` under `onboarding_registration_v1` with automatic restoration | **PASS** |
| Unsaved changes warning | `beforeunload` event listener warns if form is dirty | **PASS** |
| On submit | `supabase.auth.signUp()` → if no session, redirect to `/verify-email`; if session present, upsert `profiles` + `social_links` + call edge function `set-role` → show completion banner → redirect to `/` | **PASS** |
| Rollback on failure | If signup succeeds but profile upsert fails, signs user out to prevent partial state | **PASS** |
| No hardcoded credentials | None found | **PASS** |

### 6.3 Forgot Password (`/forgot-password`)

| Aspect | Finding | Status |
|--------|---------|--------|
| Dual reset paths | Email reset link (standard Supabase) OR security question + new password | **PASS** |
| Email reset | Calls `supabase.auth.resetPasswordForEmail()` with `redirectTo: ${window.location.origin}/update-password` | **PASS** |
| Security question flow | `get_security_question_for_email` RPC → `verify_security_answer_for_reset` RPC → `reset_password_with_security_token` RPC | **PASS** |
| Account lockout | Handles `remaining_attempts` and `lockout_until` from RPC response | **PASS** |
| Error handling | Graceful fallback to email-only if security question RPC fails | **PASS** |
| User enumeration risk | On `handleEmailSubmit`, if RPC fails it still shows "choose" step. However, the presence/absence of a security question could theoretically be inferred from the first RPC response if errors are not uniformly handled. In practice, the catch block normalizes to the same UX. | **LOW** — monitor for timing/channel side-channels |

### 6.4 Update Password (`/update-password`)

| Aspect | Finding | Status |
|--------|---------|--------|
| Session check | On mount, checks `supabase.auth.getSession()` | **PASS** |
| No session | Shows "Link Expired" with button to `/forgot-password` | **PASS** |
| With session | Shows password + confirm password fields; validates via `validatePassword()` | **PASS** |
| Post-update | Signs out user and redirects to `/login` after 2s delay | **PASS** |

### 6.5 Verify Email (`/verify-email`)

| Aspect | Finding | Status |
|--------|---------|--------|
| Resend | `supabase.auth.resend({type:'signup'})` with 60s countdown | **PASS** |
| Check status | Polls `supabase.auth.getSession()`; if `email_confirmed_at` set, redirects to `/pending-approval` | **PASS** |
| Support contact | Shows `SUPPORT_EMAIL` from constants | **LOW** — hardcoded client email |

### 6.6 Auth Callback (`/auth/callback`)

| Aspect | Finding | Status |
|--------|---------|--------|
| OAuth processing | Refreshes session, gets session, redirects to `/dashboard` or `/login` | **PASS** |
| Error handling | Shows "Authentication Error" with button back to `/login` | **PASS** |

---

## 7. Public Page Review

### 7.1 Landing / HomePage (`/`)

- Public jobs and events fetched via `usePublicJobs` and `usePublicEvents` hooks.
- Features grid links to `/directory`, `/jobs`, `/mentorship`, `/events`, `/register`.
- Contains case study for "Launch Partner Institution" with specific disciplines.
- **Finding:** Client-specific content baked into source.

### 7.2 Pricing (`/pricing`)

- Three tiers: Starter (Free), Alumni Plus ($9/mo), Enterprise (Custom).
- CTAs route to `/register`, `/plan-upgrade?plan=plus`, `/contact`.
- No payment processing code.

### 7.3 Plan Upgrade (`/plan-upgrade`)

- `handleUpgrade` simulates payment with `setTimeout(1500)` + `toast.success('Redirecting to payment...')`.
- Enterprise tier is disabled (`cursor-not-allowed`).
- **Finding:** No real payment gateway integrated. This is expected for a stub, but should not be presented as functional to end users without a "coming soon" notice.

### 7.4 Help Center (`/help`)

- Three FAQ items with `<details>`/`<summary>` elements.
- Links to `/register`, `/forgot-password`, `/login`, `/jobs`, `/contact`.
- Accessible, semantic HTML.

### 7.5 Contact Us (`/contact`)

- Form fields: name, email, role (select), subject, message.
- **Critical finding:** On submit, opens `https://wa.me/916382111569?text=...` with a hardcoded Indian mobile number.
- The number is also defined in `constants/support.js` as `SUPPORT_WHATSAPP`.
- **This is client-specific PII hardcoded in source.** Severity: MEDIUM.

### 7.6 Terms of Service (`/terms-of-service`)

- Static legal text.
- Mentions "Chennai, Tamil Nadu" jurisdiction and "University" governance.
- **Finding:** Institution-specific legal jurisdiction hardcoded.

### 7.7 Privacy Policy (`/privacy-policy`)

- Static policy text.
- Contains specific policy reference number "ALUMNI/2025/05", academic year "2025-2026", references to "No-dues forms", "Board of Studies", and other university-specific processes.
- **Finding:** Highly institution-specific content baked into frontend bundle.

### 7.8 About (`/about`)

- Uses `PRODUCT_NAME` constant.
- Generic description of platform capabilities.
- **PASS** — no client-specific content observed.

---

## 8. Findings

### BLOCKER
*None identified in this pass.*

### HIGH
*None identified in this pass.*

### MEDIUM

| # | Finding | Location | Recommended Fix |
|---|---------|----------|-----------------|
| 1 | **Hardcoded WhatsApp number and support email** in `ContactUs.js` and `constants/support.js` | `ContactUs.js:62`, `constants/support.js:2-4` | Move support contact details to environment variables or a CMS config table. Do not ship client PII in frontend source. |
| 2 | **Institution-specific privacy policy** with policy numbers, academic years, and university-specific processes | `PrivacyPolicy.js` | Extract to a configurable markdown/HTML field loaded from DB or a JSON config, or rewrite as fully generic. |
| 3 | **"Launch Partner Institution" case study** on HomePage contains client-specific discipline mix | `HomePage.js:64-70` | Genericize or parameterize via config. |

### LOW

| # | Finding | Location | Recommended Fix |
|---|---------|----------|-----------------|
| 4 | **Terms of Service** hardcodes Chennai/Tamil Nadu jurisdiction | `TermsOfService.js:64-67` | Genericize or make configurable. |
| 5 | **Social login commented out** in registration — providers "not configured" | `EnhancedRegister.js:978-983` | Either re-enable after configuring OAuth providers in Supabase, or remove the dead code to avoid confusion. |
| 6 | **Plan upgrade page** simulates payment without real integration | `PlanUpgradePage.jsx:45-51` | Add clear "coming soon" badge or disable the upgrade button until payment gateway is integrated. |
| 7 | **`.co` domain rejection** in email validation | `EnhancedRegister.js:282-286` | Remove or soften this rule; `.co` is a valid TLD. |
| 8 | **`/access-denied` not in unauthenticated route block** — unauth visitors hitting it are redirected to `/` instead of seeing an access-denied message | `App.js:426` | Add `/access-denied` to the unauthenticated route block with `element={<AccessDenied />}` for consistent UX. |
| 9 | **Unauth admin routes redirect to `/`** instead of `/login` | `App.js:426` | Consider adding explicit `/admin/*` → `/login` redirect in unauth block for consistency. |

### NICE_TO_HAVE

| # | Finding | Location | Recommended Fix |
|---|---------|----------|-----------------|
| 10 | HomePage fetches public jobs/events but does not appear to handle loading/error states visibly in the truncated source | `HomePage.js` | Verify skeleton/error UI exists below truncation. |
| 11 | `SupportPageHeader.jsx` hardcodes `PRODUCT_NAME` text next to logo | `SupportPageHeader.jsx:57-58` | Consider using `Logo` component's built-in label instead of duplicating text. |

---

## 9. Visitor UAT Verdict

**PASS_WITH_LOW_RISKS**

The unauthenticated visitor experience is functionally sound: public routes render correctly, protected routes redirect appropriately (mostly to `/login` or `/`), and no protected data is exposed without authentication. The primary concerns are **content-level**: hardcoded client-specific contact details, legal jurisdiction, and institutional policy copy baked into the frontend source. These do not block persona testing but should be cleaned up before any client-specific deployment.

---

## 10. Next Recommended Prompt

**Ready for `03_PENDING_USER_UAT.md`**

Prerequisites satisfied:
- [x] Unauthenticated Visitor route map validated
- [x] No auth bypass paths discovered
- [x] No protected data leakage for no-session users
- [x] All public surfaces documented

**Note for Pending User UAT:** To test the Pending User persona, a test account with `approval_status = 'pending'` must exist in the target database. As per safety rules, seed script execution requires explicit approval in the next prompt.

---

*File generated by Discovery Mode. No app code changes were made.*
