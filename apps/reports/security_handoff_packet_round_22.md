# ForgeCircle Security Handoff Packet — Round 22

**Date:** 2026-07-23
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`
**Previous:** Round 21 (commit `aacc599d`)

---

## Summary

Round 22 addressed findings from two comprehensive parallel security audits covering file uploads, WebSocket/Realtime, SSRF, XSS, race conditions, Android security, error disclosure, and age-based access control. All P1 findings were fixed, plus key P2 items.

---

## Chunks Completed

### P1 Fixes

**R22a — News Image Magic Bytes Validation:**
- `apps/web/src/api/news.js`: `validateNewsImage()` now async, calls `validateImageFile()` for magic bytes check
- `apps/web/src/pages/AdminNewsPage.jsx`: Updated `handleImageChange` and `handleDrop` to async
- `apps/web/src/components/Groups/GroupAnnouncementsTab.jsx`: Updated `handleImageChange` to async
- Removed SVG from UI text (already blocked in blockedExtensions.js)

**R22b — Jobs Realtime Tenant Filter:**
- `apps/web/src/hooks/useJobsRealtime.js`: Added `tenantId` parameter and `tenant_id=eq.${tenantId}` filter
- `apps/web/src/components/Jobs/JobListingsPage.js`: Pass `profile?.tenant_id` to hook

**R22c — SSRF URL Validation:**
- `supabase/functions/_shared/llmProxy.ts`: Added `ALLOWED_LLM_DOMAINS` allowlist + `validateLlmEndpoint()` function
- Validates endpoint before every fetch call (groq, openrouter, cerebras)
- `supabase/functions/google-calendar-integration/index.ts`: Added `ALLOWED_GOOGLE_DOMAINS` + `validateGoogleUrl()`
- Validates both OAuth token endpoint and Calendar API endpoint

**R22d — href XSS Prevention:**
- Created `apps/web/src/components/shared/SafeLink.jsx` — wraps `<a>` with `sanitizeUrl()` from existing utils
- Applied to `AdminCompanyDetailPage.jsx` — replaced 6 `<a href={userInput}>` with `<SafeLink>`
- Invalid/dangerous URLs (javascript:, data:, vbscript:) render as plain text

**R22e — Error Disclosure Fix:**
- `supabase/functions/set-role/index.ts`: Replaced `rpcErr.message` with `safeErrorMessage(rpcErr, "set-role")`
- Prevents raw Postgres error messages from leaking to clients

### P2 Fixes

**R22f — Resume Primary Race Condition:**
- Created `set_primary_resume(uuid, uuid)` RPC — atomic transaction with row locking
- Updated `ProfileResume.js` to use RPC instead of two-step update

**R22g — iframe Security:**
- `OfferLetterView.jsx`: Added `referrerPolicy="no-referrer"` to PDF iframe
- `EmailTemplatePreview.jsx`: Sanitized HTML with `sanitizeRichContent()` before rendering in iframe

**R22h — Android Hardening:**
- `AndroidManifest.xml`: Changed `windowSoftInputMode` from `adjustResize` to `adjustPan|stateHidden`
- `OAuthCallbackActivity.kt`: Added calling package validation with trusted browser allowlist

### DB Layer

**R22j — Age-Based RLS Policies:**
- Created `has_parental_consent(uuid)` function
- Added WITH CHECK policies on `job_applications`, `mentorship_requests`, `event_attendees`
- Minors (under 18) cannot apply for jobs, request mentorship, or join events without parental consent
- Updated `db_health_check.sql`: `multiple_permissive` expected 53 → 54

---

## DB Health Check

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| anon_executable_non_sd | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| auth_rls_initplan | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| multiple_permissive | 54 | 54 | PASS |
| no_primary_key | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |

**10/10 PASS**

---

## DB Migrations Applied (3)

1. `security_round22_age_based_rls_final` — has_parental_consent + age-based RLS policies
2. `security_round22_set_primary_resume` — atomic resume primary RPC
3. Updated `db_health_check.sql` — expected count update

---

## Files Modified (15)

| File | Change |
|------|--------|
| `apps/web/src/api/news.js` | Magic bytes validation, import fix |
| `apps/web/src/pages/AdminNewsPage.jsx` | Async image handlers, SVG text fix |
| `apps/web/src/components/Groups/GroupAnnouncementsTab.jsx` | Async image handler |
| `apps/web/src/hooks/useJobsRealtime.js` | Tenant filter |
| `apps/web/src/components/Jobs/JobListingsPage.js` | Pass tenantId to hook |
| `apps/web/src/components/shared/SafeLink.jsx` | NEW: Safe link component |
| `apps/web/src/components/Admin/placement/AdminCompanyDetailPage.jsx` | SafeLink for 6 hrefs |
| `apps/web/src/components/Auth/ProfileResume.js` | Atomic RPC for primary resume |
| `apps/web/src/components/Jobs/OfferLetterView.jsx` | iframe referrerPolicy |
| `apps/web/src/components/Admin/email/EmailTemplatePreview.jsx` | HTML sanitization |
| `apps/web/src/components/Auth/Login.js` | check_account_lockout RPC |
| `supabase/functions/_shared/llmProxy.ts` | SSRF URL validation |
| `supabase/functions/google-calendar-integration/index.ts` | SSRF URL validation |
| `supabase/functions/set-role/index.ts` | Safe error messages |
| `ForgeCircle-Android/app/src/main/AndroidManifest.xml` | windowSoftInputMode fix |
| `ForgeCircle-Android/app/src/main/java/.../OAuthCallbackActivity.kt` | Package validation |
| `supabase/scripts/db_health_check.sql` | Expected count update |

---

## Remaining Items (from audits, not yet fixed)

### P2 (carry-forward)
1. **Presence channel tenant scoping** — Add tenant prefix to presence channels
2. **Group resources file validation** — Verify/add magic bytes validation
3. **innerHTML in sanitize.js** — Replace with proper HTML entity decoder
4. **Edge function default values in Android BuildConfig** — Remove hardcoded fallbacks
5. **Edge function console.error with raw errors** — Use safeErrorMessage consistently

### P3 (carry-forward)
1. **Virus/malware scanning** — Add server-side scanning for uploads
2. **CSV import transaction wrapping** — Wrap batch inserts in transactions
3. **Resource download count** — Remove optimistic update, use refetch

### From Earlier Rounds
1. **Plaintext column cleanup** — Drop original plaintext OAuth/SMTP columns
2. **Parental consent workflow UI** — Build frontend UI
3. **DPA verification workflow** — Admin UI for DPA document upload
4. **External penetration test** — Engage third-party pen test
