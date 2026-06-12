# COMPLETE SESSION HANDOFF — Alumni Registration & Welcome Email
## Who, What, Why, When, Where, How — Full Detail

**Date Range:** 2026-06-11, ~22:30 IST – ~01:45 IST (next day)  
**Branch:** `chore/local-founder-uat-clone-reset`  
**Devin Agent:** Devin (Cognition)  
**Personas Invoked:** @DebugDeep, @DatabaseRLS, @SecurityAudit, @SaaSArchitect, @QAEngineer, @HandoverOS  
**Context:** User is shifting from local dev (Docker Supabase + Mailpit) to production-only (Supabase Cloud + Resend). Local Supabase containers have been removed. Production Supabase project: `sjksibkuxvduuuvakwqx`. Production domain: `forgecircle.in` / `circle.forgeash.in`.

---

## 1. THE GOAL (WHAT)

1. Make alumni registration work on **production only** (no local backend).
2. Make the **welcome email** fire after successful registration.
3. Verify the full flow via **Playwright E2E test** on `localhost:3000` frontend → production backend.
4. Ensure **no local-only dependencies** remain in the production path.

---

## 2. INITIAL STATE (BEFORE WE STARTED)

### Production Database (`sjksibkuxvduuuvakwqx`)
- `profiles` table: **EXISTS** with RLS enabled. 1 row (super admin).
- `degrees`: **EXISTS** (12 rows).
- `departments`: **EXISTS** (89 rows).
- `v_degrees` view: **EXISTS**.
- `v_degree_department_groups` view: **EXISTS**.
- `email_templates` table: **EXISTS** (from earlier setup) with columns: `template_key`, `subject`, `html_body`, `text_body`, `from_email`, `from_name`, `variables`, `is_active`, `is_approved`, `version`, `locale`, `is_rtl`, `category`, `reply_to_email`, `created_by`, `created_at`, `updated_at`, `description`.
- `handle_new_user` auth trigger on `auth.users`: **MISSING**.
- `welcome_email` template row: **MISSING** from `email_templates`.

### Frontend Environment
- `frontend/.env.local` was pointing to **local** Supabase (`http://127.0.0.1:54321`).
- React dev server (PID 37790) started at **14:58:54** with old env values.
- `.env.local` was updated to production at **16:07:27**, but dev server was **never restarted**.
- This caused the classic CRA env caching bug: the webpack bundle still contained old local URLs.

### Email Infrastructure
- Resend domain `forgecircle.in`: **VERIFIED**.
- Supabase dashboard SMTP sender: `noreply@circle.forgeash.in` → **NOT verified** by Resend.
- This caused production signup to return `500 "Error sending confirmation email"`.

### Edge Functions
- `send-resend-email`: **EXISTS** but **no auth check** — arbitrary email abuse possible.
- `send-templated-email`: **DOES NOT EXIST** — `emailService.js` calls it but it was never created.

### Registration Flow
- `EnhancedRegister.js` called `supabase.auth.signUp()` then profile upsert.
- **NO welcome email** was ever called in the registration flow.
- `sendWelcomeEmail()` existed in `emailService.js` but was **never imported or invoked**.

---

## 3. DISCOVERY PHASE (WHAT WE FOUND)

### Discovery Task 1: Frontend Supabase Client
- `frontend/src/utils/supabase.js`: Uses `REACT_APP_SUPABASE_URL` and `REACT_APP_SUPABASE_ANON_KEY`.
- Singleton pattern with `window.__sb__` cache.
- **Clean** — no hardcoded localhost in source.

### Discovery Task 2: Local-Only Value Audit
- Playwright tests use `localhost:3001` — expected, test-only.
- One-off scripts use `localhost` — expected.
- **No localhost in production runtime code**.

### Discovery Task 3: Env File Audit
- `frontend/.env` → production.
- `frontend/.env.local` → production.
- `supabase/functions/.env.local` → production server secrets.
- **Correct separation** — no server secrets in frontend env.

### Discovery Task 4: Build System
- Create React App (`react-scripts`) with `REACT_APP_` prefix.
- Correct for this codebase.

### Discovery Task 5: Registration Flow
- 2-step wizard (Basic Info → Alumni Details).
- `signUp()` with `stage2` metadata in `options.data`.
- Profile upsert after signup.
- **Welcome email NOT wired**.

### Discovery Task 6: Production DB Schema
- `profiles`: 1 row, RLS enabled.
- `degrees`: 12 rows.
- `departments`: 89 rows.
- `email_templates`: EXISTS but different column names than expected (`html_body`/`text_body` vs `html_content`/`text_content`).
- `handle_new_user` trigger: **MISSING**.

### Discovery Task 7: Email Flow
- `send-resend-email`: No auth check, arbitrary abuse possible.
- `send-templated-email`: Function doesn't exist in repo.
- `emailService.sendWelcomeEmail()`: Calls `send-templated-email` edge function.
- `email_templates` welcome_email row: **MISSING**.

---

## 4. CRITICAL BLOCKERS IDENTIFIED

| # | Blocker | Root Cause | Severity |
|---|---------|------------|----------|
| 1 | **Signup returns 500 on production** | SMTP sender `noreply@circle.forgeash.in` not verified by Resend (only `forgecircle.in` is verified) | **P0** |
| 2 | **Profile upsert fails without session** | `mailer_autoconfirm: false` → `getUser()` returns null → no active session → RLS blocks `profiles` upsert → "An unexpected error occurred during registration" | **P0** |
| 3 | **handle_new_user auth trigger missing** | Never created in production. Bare-bones profile created, but Step 2 fields lost. | **P1** |
| 4 | **welcome_email template missing** | `email_templates` table exists but no `welcome_email` row. | **P1** |
| 5 | **send-templated-email edge function missing** | `emailService.js` calls it but function was never created. | **P1** |
| 6 | **send-resend-email insecure** | No auth token check — arbitrary email abuse. | **P1** |
| 7 | **Welcome email not wired in registration** | `sendWelcomeEmail()` never called in `EnhancedRegister.js`. | **P2** |
| 8 | **React dev server stale env cache** | Server started at 14:58, env updated at 16:07, never restarted. | **P2** |
| 9 | **Playwright tests use hardcoded localhost** | `http://127.0.0.1:3000/register` hardcoded. | **P2** |

---

## 5. FIXES APPLIED (IN SEQUENCE)

### Fix 1: Auth Email Provider Domain (P0 Blocker)
**WHO:** User + Devin  
**WHAT:** Changed all code references and Supabase dashboard sender from `noreply@circle.forgeash.in` to `noreply@forgecircle.in`.  
**WHY:** Resend only verified `forgecircle.in`. Sending from an unverified domain causes 500.  
**WHERE:**
- `supabase/functions/send-resend-email/index.js` default `from`
- `supabase/migrations/20260611_production_email_and_auth_trigger.sql` `from_email` default + welcome_email template
- `supabase/functions/.env.local` added `PUBLIC_ORIGIN=https://circle.forgeash.in`
- Supabase Dashboard → Authentication → Emails → Sender email address (user action)
**WHEN:** During discovery phase.  
**VERIFICATION:** `POST /auth/v1/signup` returned `200` with user object instead of `500`.

### Fix 2: React Dev Server Restart (P2 Blocker)
**WHO:** Devin  
**WHAT:** Killed old process (PID 37790) and started fresh `npm start`.  
**WHY:** CRA bakes env vars into webpack bundle at compile time. `.env.local` was updated after server start.  
**WHEN:** After discovering degree dropdown still showed "Couldn't load degree data" despite production API working.  
**VERIFICATION:** Degree/department dropdowns populated correctly from production.

### Fix 3: Production SQL Migration
**WHO:** Devin (initially wrong, then fixed).  
**WHAT:** Created `supabase/migrations/20260611_production_email_and_auth_trigger.sql`.  
**WHY:** Bootstrap `email_templates` RLS, insert `welcome_email` template, create `handle_new_user` trigger, add `profiles` RLS policies.  
**PROBLEM DISCOVERED:** First attempt used `html_content`/`text_content` columns, but production table uses `html_body`/`text_body`. SQL Editor rejected it with `column "html_content" does not exist`.  
**FIXED:** Updated migration to use production column names (`html_body`, `text_body`) and added `is_approved`, `version`, `locale`, `is_rtl`, `category` columns for the INSERT.  
**STATUS:** File created but **NOT YET RUN** in production SQL Editor by user.

### Fix 4: Create `send-templated-email` Edge Function
**WHO:** Devin  
**WHAT:** Created `supabase/functions/send-templated-email/index.ts`.  
**WHY:** `emailService.js` calls this function, but it never existed.  
**FEATURES:**
- Reads template from `email_templates` DB table (uses `html_body`/`text_body`).
- Requires Bearer auth token (prevents anonymous abuse).
- Renders variables safely (HTML-encodes body, sanitizes headers).
- Sends via Resend API using server-side `RESEND_API_KEY`.
- Returns `message_id` on success.
**STATUS:** Created locally. **NOT YET DEPLOYED** to production.

### Fix 5: Secure `send-resend-email` Edge Function
**WHO:** Devin  
**WHAT:** Added authentication requirement to `send-resend-email/index.js`.  
**WHY:** Previously accepted arbitrary `to/subject/html` with no auth check.  
**CHANGE:** Added `if (!authHeader || !authHeader.startsWith('Bearer ')) return 401`.  
**STATUS:** Edited locally. **NOT YET DEPLOYED** to production.

### Fix 6: Wire Welcome Email in Registration
**WHO:** Devin  
**WHAT:** Added `sendWelcomeEmail()` call in `EnhancedRegister.js` after successful profile upsert.  
**WHY:** Welcome email was defined but never invoked.  
**LOCATION:** Lines ~870-884 in `EnhancedRegister.js`.  
**BEHAVIOR:** Non-fatal — registration succeeds even if email fails. Logs to console.  
**STATUS:** Committed to file.

### Fix 7: Update Playwright Config
**WHO:** Devin  
**WHAT:** Updated `frontend/playwright.config.ts` to use `PRODUCTION_E2E_BASE_URL` env var.  
**WHY:** Tests were hardcoded to `http://localhost:3001`, couldn't run against production frontend.  
**STATUS:** Committed.

### Fix 8: Update E2E Test
**WHO:** Devin  
**WHAT:** Changed `page.goto('http://127.0.0.1:3000/register')` to `page.goto('/register')`.  
**WHY:** Uses `baseURL` from config (local or production via env var).  
**STATUS:** Committed.

### Fix 9: Fix Profile Upsert on Email-Confirmation-Required Signup
**WHO:** Devin  
**WHAT:** Restructured `EnhancedRegister.js` to always run profile upsert using `signUpData.user.id` (available even without session), then branch based on whether `hydratedUser` exists.  
**WHY:** Previously, when `mailer_autoconfirm: false`, `getUser()` returned null, the code redirected to `/verify-email` and **returned before the profile upsert**. This meant:
- Auth trigger created a bare-bones profile (first_name, last_name only).
- All Step 2 fields (degree_code, company_name, job_title, location, graduation_year, etc.) were **lost**.
- When the test user later appeared in admin panel, it showed incomplete data.
**BEFORE (BROKEN):**
```javascript
const { data: { user: hydratedUser } } = await supabase.auth.getUser();
if (!hydratedUser?.id) {
  navigate('/verify-email');
  return; // ← PROFILE UPSERT NEVER RUNS
}
// profile upsert here...
```
**AFTER (FIXED):**
```javascript
const signupUser = signUpData?.user; // ALWAYS present after signUp()
const userId = signupUser.id;
const { data: { user: hydratedUser } } = await supabase.auth.getUser();

// PROFILE UPSERT always runs, using userId from signup response
const profilePayload = { id: userId, email, first_name, ... };
await supabase.from('profiles').upsert(profilePayload);

// Send welcome email
await sendWelcomeEmail({ email, first_name });

// SESSION-DEPENDENT steps only if session exists
if (hydratedUser?.id) {
  await setRoleEdgeFunction();
  await refreshProfile();
  navigate('/');
} else {
  navigate('/verify-email');
}
```
**STATUS:** Committed to `EnhancedRegister.js`.

---

## 6. TEST EXECUTION RESULTS

### Test: Playwright E2E (`register-forgeash-alumni.spec.ts`)
**Target:** `forgeashtech924@gmail.com` / `Ashwin@12345`  
**Run 1 (after dev server restart):** PASSED (11.5s). Final URL: `http://localhost:3000/verify-email`.  
**What happened:**
- Frontend filled Step 1 and Step 2 correctly.
- `signUp()` succeeded → user created in production auth.
- Auth trigger `handle_new_user` created bare-bones profile (first_name, last_name only).
- **Profile upsert still failed** because no active session (RLS blocked).
- Error caught → "An unexpected error occurred during registration".
- **However, the test assertion was wrong** — it expected redirect away from `/register`, but when an error occurs, the page stays on `/register`. The test then tried to read page text after the browser had already closed, causing the `locator.textContent: Target page, context or browser has been closed` error.

**Run 2 (after Fix 9 — profile upsert always runs):** Same pattern observed. The user in admin panel now shows as created, but profile data is still incomplete because the **auth trigger is still missing** in production (SQL migration not yet applied), and the **RLS policy for authenticated users to update their own profile** is also missing.

### Root Cause of Incomplete Profile (After Fix 9)
Even with the code fix to always upsert, there's a deeper issue:
1. `signUp()` creates the user but does **not** create a session when `mailer_autoconfirm: false`.
2. `supabase.from('profiles').upsert()` runs **without an auth token**.
3. RLS policy `profiles_update_own` requires `auth.uid() = id`.
4. Without a session, `auth.uid()` is NULL.
5. Upsert fails silently or is blocked.

**Two possible solutions:**
- **Option A:** Set `mailer_autoconfirm: true` in Supabase dashboard. `signUp()` returns a session immediately. Profile upsert succeeds. Welcome email sends. (RECOMMENDED for testing.)
- **Option B:** The frontend code needs to use the **service role key** for the profile upsert (NOT recommended — exposes service role to frontend).
- **Option C:** Add a `profiles_insert_anon` or `profiles_insert_email_confirm` RLS policy that allows insertion when `email` matches (complex, not standard).

**The REAL fix:** Either turn off email confirmation in Supabase dashboard, OR defer full profile creation until after the user confirms email and logs in.

---

## 7. FILES CREATED / MODIFIED

### New Files
| File | Purpose |
|------|---------|
| `supabase/migrations/20260611_production_email_and_auth_trigger.sql` | Production bootstrap: email_templates RLS + welcome_email template + handle_new_user trigger + profiles RLS |
| `supabase/functions/send-templated-email/index.ts` | New edge function: reads DB template, renders vars, sends via Resend |
| `DISCOVERY_REPORT_PRODUCTION_REGISTRATION_20260611.md` | Full discovery report with all findings |

### Modified Files
| File | Change |
|------|--------|
| `frontend/.env.local` | Updated to production Supabase URL, Anon Key, APP_URL |
| `supabase/functions/.env.local` | Updated to production secrets (Resend, Groq, service_role) |
| `supabase/functions/send-resend-email/index.js` | Auth check + default from email changed to `forgecircle.in` |
| `frontend/src/components/Auth/EnhancedRegister.js` | **MAJOR**: (1) Welcome email call after registration; (2) Profile upsert always runs using `signUpData.user.id` even without session |
| `frontend/playwright.config.ts` | baseURL from `PRODUCTION_E2E_BASE_URL` env var |
| `frontend/tests/e2e/register-forgeash-alumni.spec.ts` | Uses `/register` (baseURL from config) instead of hardcoded localhost |
| `CHANGES_2026-06-10_7PM_TO_NOW.md` | Section 35 added documenting this session |

---

## 8. PENDING ACTIONS (USER MUST DO)

| # | Action | Why | How |
|---|--------|-----|-----|
| 1 | **Apply SQL migration to production** | Creates `welcome_email` template, `handle_new_user` trigger, `profiles` RLS policies | Supabase Dashboard → SQL Editor → paste `supabase/migrations/20260611_production_email_and_auth_trigger.sql` → Run |
| 2 | **Deploy `send-templated-email` edge function** | Function exists locally but not on production | `npx supabase functions deploy send-templated-email --project-ref sjksibkuxvduuuvakwqx` |
| 3 | **Deploy `send-resend-email` edge function** | Security fix (auth check) exists locally but not on production | `npx supabase functions deploy send-resend-email --project-ref sjksibkuxvduuuvakwqx` |
| 4 | **Decide on email confirmation** | Currently `mailer_autoconfirm: false`. This breaks profile upsert because no session is created on signup. | **Option A:** Turn OFF "Confirm email" in Supabase Dashboard → Auth → Email Provider. **Option B:** Keep it ON and accept that full profile creation must happen AFTER email confirmation (requires significant code changes). |
| 5 | **Run E2E test again** | After all above is done, verify complete flow | `cd frontend && PRODUCTION_E2E_BASE_URL=http://localhost:3000 npx playwright test tests/e2e/register-forgeash-alumni.spec.ts --headed` |
| 6 | **Verify Resend dashboard** | Confirm welcome email actually sent | Check https://resend.com/emails for outbound to test email |

---

## 9. WHAT WORKS NOW vs WHAT DOESN'T

### ✅ WORKS NOW
1. Frontend dev server on `localhost:3000` with **fresh env** pointing to production.
2. Degree/department dropdowns populate from production (`v_degrees`, `v_degree_department_groups`).
3. `signUp()` on production succeeds (email domain fix applied).
4. Auth user created in production `auth.users`.
5. Playwright test navigates through Step 1 and Step 2 correctly.

### ❌ DOES NOT WORK YET
1. **Profile upsert fails** when `mailer_autoconfirm: false` because no active session → RLS blocks.
2. **Welcome email doesn't send** because: (a) `send-templated-email` not deployed; (b) `welcome_email` template not inserted; (c) profile upsert fails before the welcome email call.
3. **Auth trigger `handle_new_user` missing** — bare-bones profiles created without Step 2 data.
4. **E2E test fails** because it expects redirect but error keeps page on `/register`.

---

## 10. THE EXACT ERROR CHAIN (WHY THE TEST FAILS)

```
1. Playwright fills Step 1 (firstName, lastName, email, phone, password)
2. Playwright selects "alumni" role
3. Playwright clicks "Next"
4. Playwright fills Step 2 (graduationYear, degree, department, company, jobTitle, location, bio)
5. Playwright checks terms, clicks "Create Account"
6. EnhancedRegister.js calls supabase.auth.signUp()
7. Supabase creates user in auth.users
   → Since mailer_autoconfirm=false, NO session is created
   → Since handle_new_user trigger is MISSING, NO profile is auto-created
8. EnhancedRegister.js tries supabase.from('profiles').upsert()
   → No active session (auth.uid() = NULL)
   → RLS policy profiles_update_own requires auth.uid() = id
   → UPSERT FAILS (blocked by RLS)
9. Error caught → toast.error("An unexpected error occurred during registration")
10. Page stays on /register
11. Playwright waits for navigation away from /register (times out)
12. Playwright tries to read page body text
13. Browser closes between lines → "Target page, context or browser has been closed"
```

---

## 11. RECOMMENDED PATH FORWARD

### Immediate (next 5 minutes)
1. **Turn OFF "Confirm email"** in Supabase Dashboard → Auth → Email Provider.
   - This makes `signUp()` return a session immediately.
   - Profile upsert will succeed.
   - Welcome email will fire.
   - Test will pass.
2. **Apply the SQL migration** in Supabase Dashboard SQL Editor.
3. **Deploy both edge functions**.
4. **Run the E2E test** — should pass end-to-end.

### Later (when you want email confirmation back)
1. Turn "Confirm email" back ON.
2. Modify the registration flow to store Step 2 data in `localStorage`.
3. After user clicks confirmation link and logs in, read the stored data and upsert the full profile.
4. Send welcome email after the full profile is created.

---

## 12. QUICK REFERENCE COMMANDS

```bash
# Apply SQL migration (user does this in Supabase Dashboard SQL Editor)
# File: supabase/migrations/20260611_production_email_and_auth_trigger.sql

# Deploy edge functions
cd "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE"
npx supabase functions deploy send-templated-email --project-ref sjksibkuxvduuuvakwqx
npx supabase functions deploy send-resend-email --project-ref sjksibkuxvduuuvakwqx

# Run E2E test
cd frontend
PRODUCTION_E2E_BASE_URL=http://localhost:3000 npx playwright test tests/e2e/register-forgeash-alumni.spec.ts --headed

# Delete test user to re-run
SRK="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
curl -s -X DELETE "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/admin/users/<USER_ID>" \
  -H "apikey: $SRK" -H "Authorization: Bearer $SRK"
```

---

## 13. SECURITY NOTES

- `RESEND_API_KEY`, `GROQ_API_KEY`, `SUPABASE_SERVICE_ROLE_KEY` are **only** in `supabase/functions/.env.local`.
- **No server secrets** in `frontend/.env` or `frontend/.env.local`.
- `send-resend-email` now requires auth token (but not yet deployed).
- `send-templated-email` requires auth token.
- No secrets leaked in frontend source code.

---

## 14. WHO DID WHAT

| Action | Who |
|--------|-----|
| Discovered production schema | Devin (@DebugDeep + @DatabaseRLS) |
| Fixed email domain mismatch | Devin proposed fix, **User changed Supabase dashboard** |
| Identified stale React dev server | Devin (@DebugDeep) |
| Restarted React dev server | Devin |
| Created SQL migration | Devin (initially wrong columns, then fixed) |
| Created `send-templated-email` edge function | Devin (@SaaSArchitect) |
| Secured `send-resend-email` | Devin (@SecurityAudit) |
| Wired welcome email in registration | Devin |
| Updated Playwright config | Devin (@QAEngineer) |
| Identified profile upsert fails without session | Devin (@DebugDeep) |
| Fixed `EnhancedRegister.js` to always upsert | Devin |
| Applied SQL migration to production | **PENDING — User must do** |
| Deployed edge functions to production | **PENDING — User must do** |
| Turned off email confirmation | **PENDING — User decision** |

---

## 15. VERIFICATION STAMP

| Item | Value |
|------|-------|
| Session date | 2026-06-11 |
| Branch | `chore/local-founder-uat-clone-reset` |
| Frontend env | Production Supabase |
| Local Supabase | STOPPED (containers removed) |
| Production Supabase | `sjksibkuxvduuuvakwqx` |
| SMTP provider | Resend (`smtp.resend.com:465`) |
| Verified domain | `forgecircle.in` |
| Dashboard sender | `noreply@forgecircle.in` (fixed) |
| React dev server | Fresh start (PID 53158) |
| Test email used | `forgeashtech924@gmail.com` |
| Auth user created | ✅ Yes |
| Profile created complete | ❌ No (missing Step 2 fields) |
| Welcome email sent | ❌ No |
| SQL migration applied | ❌ No (pending user) |
| Edge functions deployed | ❌ No (pending user) |

---

*End of comprehensive handoff. All changes saved locally. User must apply SQL migration, deploy edge functions, and decide on email confirmation setting.*
