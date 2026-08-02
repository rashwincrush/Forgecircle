# Wave 2.1: Edge Function Security Audit Report

**Date:** 2026-07-31  
**Wave:** 2.1 — Backend Layer Edge Function Security Drill  
**Council:** SecurityArchitectureThreatCouncil  
**Persona:** APIRedTeamer  
**Rulebook:** API-002, API-003, API-004, INJ-008, LOG-008  

---

## Executive Summary

| Metric | Count |
|-------|-------|
| Edge functions audited | 4 |
| Security checks per function | 10 |
| Total checks | 40 |
| PASS | 34 |
| FAIL | 4 |
| WARN | 2 |

### Critical Findings

1. **LOG-008 VIOLATION (set-role):** `set-role/index.ts` does **not** log to `admin_actions` or `security_events`. Role changes are security-sensitive actions that must have an audit trail. The function relies entirely on the `set_own_role` RPC for internal logging, but the edge function layer has no audit logging. **Severity: High.**

2. **LOG-008 PARTIAL VIOLATION (configure-smtp):** `configure-smtp/index.ts` logs to `admin_actions` but does **not** log to `security_events`. SMTP configuration changes involve credentials and should be tracked in security events. **Severity: Medium.**

3. **LOG-008 RESILIENCE CONCERN (configure-smtp):** The audit log insert in `configure-smtp` is wrapped in a try/catch that silently swallows errors (`index.ts:231-233`). If the audit insert fails, the SMTP config change still succeeds with no alert. **Severity: Medium.**

4. **API-003 GAP (configure-smtp):** `from_email` and `reply_to_email` are not validated as email addresses — only checked for presence. A malformed email could be stored. `smtp_host` is not validated for hostname format. **Severity: Low.**

---

## Per-Function Security Checklist

### 1. provision-tenant-owner

**File:** `supabase/functions/provision-tenant-owner/index.ts`

| # | Check | Status | Evidence |
|---|-------|--------|----------|
| 1 | **Authentication** — JWT validated | PASS | `index.ts:75-89` — Bearer token extracted, `supabaseUser.auth.getUser()` verifies JWT via Supabase Auth |
| 2 | **Authorization** — Permission checked | PASS | `index.ts:92-98` — `getAppContext()` + `hasPermission(ctx, PERMISSIONS.platform.tenants)` checks `platform.tenants.manage` |
| 3 | **Rate Limiting** — API-002 | PASS | `index.ts:101-107` — `checkRateLimit('provision-tenant-owner', user.id, 5)` — 5 req/min/admin |
| 4 | **Input Validation** — API-003 | PASS | `index.ts:113-123` — `validateUUID(tenant_id)`, `validateEmail(owner_email)`, `sanitizeString()` for names; `validateRequest()` checks Content-Type + body size |
| 5 | **Output Encoding** — API-004 | PASS | `index.ts:184-189` — `JSON.stringify()` for all responses; `sanitizeString()` strips HTML from name inputs; `Content-Type: application/json` on all responses |
| 6 | **SSRF Prevention** — INJ-008 | PASS | No external HTTP calls from user input. Only calls Supabase Admin API (`inviteUserByEmail`) with sanitized email. `PUBLIC_ORIGIN` from env var, not user input. |
| 7 | **Audit Logging** — LOG-008 | PASS | `index.ts:165-173` — logs to `admin_actions` (action_type=`tenant_owner_invitation`); `index.ts:176-182` — logs to `security_events` (event_type=`tenant_owner_invitation`, severity=`medium`) |
| 8 | **Error Handling** | PASS | `index.ts:191-194` — catch block returns generic `"Internal error"`, no stack traces or DB details leaked. Full error logged server-side via `console.error`. |
| 9 | **CORS** | PASS | `index.ts:57-59` — OPTIONS preflight handled; `corsHeaders(req)` on all responses. `_shared/cors.ts:5-44` — explicit origin allowlist, no wildcard `*`, security headers (nosniff, DENY, HSTS, CSP, Permissions-Policy). |
| 10 | **Secrets** | PASS | `index.ts:22-25` — all secrets from `Deno.env.get()`. No hardcoded secrets. Missing env vars fail fast with 500. |

**Score: 10/10 PASS**

---

### 2. admin-invite-user

**File:** `supabase/functions/admin-invite-user/index.ts`

| # | Check | Status | Evidence |
|---|-------|--------|----------|
| 1 | **Authentication** — JWT validated | PASS | `index.ts:118-132` — Bearer token extracted, `supabaseUser.auth.getUser()` verifies JWT |
| 2 | **Authorization** — Permission checked | PASS | `index.ts:137-144` — `getAppContext()` + `hasPermission(ctx, PERMISSIONS.tenant.members)` checks `tenant.members.manage`; `index.ts:174-180` — `canAssignTenantRole()` prevents privilege escalation |
| 3 | **Rate Limiting** — API-002 | PASS | `index.ts:147-153` — `checkRateLimit('admin-invite-user', user.id, 10)` — 10 req/min/admin |
| 4 | **Input Validation** — API-003 | PASS | `index.ts:155-166` — email required, length ≤320, regex validated; `index.ts:73-94` — `sanitizeUserMetadata()` validates role against allowlist, strips HTML from full_name, enforces max 200 chars; `validateRequest()` checks Content-Type + body size |
| 5 | **Output Encoding** — API-004 | PASS | `index.ts:258` — `JSON.stringify()` for all responses; `index.ts:182-194` — only whitelisted fields (role, tenant_role, tenant_id, full_name) passed to auth metadata; `Content-Type: application/json` on all responses |
| 6 | **SSRF Prevention** — INJ-008 | PASS | No external HTTP calls from user input. Only calls Supabase Admin API (`inviteUserByEmail`) with sanitized email. `PUBLIC_ORIGIN` from env var. |
| 7 | **Audit Logging** — LOG-008 | PASS | `index.ts:238-246` — logs to `admin_actions` (action_type=`role_assignment`, target_type=`user_invitation`); `index.ts:249-255` — logs to `security_events` (event_type=`role_assignment`, severity=`medium`) |
| 8 | **Error Handling** | PASS | `index.ts:259-262` — catch block returns generic `"Internal error"`, no internal details leaked. Profile/membership insert errors are logged but not thrown (best-effort). |
| 9 | **CORS** | PASS | `index.ts:98-100` — OPTIONS preflight handled; `corsHeaders(req)` on all responses. Same shared CORS config. |
| 10 | **Secrets** | PASS | `index.ts:17-28` — all secrets from `Deno.env.get()`. No hardcoded secrets. Missing env vars fail fast with 500. |

**Score: 10/10 PASS**

---

### 3. set-role

**File:** `supabase/functions/set-role/index.ts`

| # | Check | Status | Evidence |
|---|-------|--------|----------|
| 1 | **Authentication** — JWT validated | PASS | `index.ts:51-75` — Bearer token extracted, `supabaseUser.auth.getUser()` verifies JWT |
| 2 | **Authorization** — Permission checked | PASS | Self-service role selection — any authenticated user can set own role to `alumni\|student\|employer`. No admin permission needed. The `set_own_role` RPC (SECURITY DEFINER) enforces tenant_role assignment server-side. Allowlist restricts to 3 low-privilege roles (`index.ts:20`). |
| 3 | **Rate Limiting** — API-002 | PASS | `index.ts:103-111` — `checkRateLimit('set-role', userId, 5)` — 5 req/min/user |
| 4 | **Input Validation** — API-003 | PASS | `index.ts:79-98` — JSON parse in try/catch → 400; role validated against `ALLOWED_ROLES` set (`alumni`, `student`, `employer` only); `validateRequest()` checks Content-Type + body size |
| 5 | **Output Encoding** — API-004 | PASS | `index.ts:134-139` — `safeErrorMessage()` strips DB internal patterns (schema/table/function names); `index.ts:142-147` — `JSON.stringify()` for all responses; `Content-Type: application/json` on all responses |
| 6 | **SSRF Prevention** — INJ-008 | PASS | No external HTTP calls. Only calls Supabase RPC (`set_own_role`) with validated role string. |
| 7 | **Audit Logging** — LOG-008 | **FAIL** | `index.ts:22-157` — **NO insert into `admin_actions` or `security_events`**. Role changes are security-sensitive. The edge function relies on the `set_own_role` RPC for any internal logging, but there is no audit trail at the edge function layer. **VIOLATION: LOG-008 (blocking).** |
| 8 | **Error Handling** | PASS | `index.ts:130-140` — RPC errors mapped to 403 (privilege) or 400 (other) with `safeErrorMessage()`; `index.ts:148-156` — catch block returns generic `"Internal error"` |
| 9 | **CORS** | PASS | `index.ts:24-27` — OPTIONS preflight handled; `addCorsHeaders()` on all responses. Same shared CORS config. |
| 10 | **Secrets** | PASS | `index.ts:12-14` — all secrets from `Deno.env.get()`. No hardcoded secrets. Missing env vars fail fast with 500. |

**Score: 9/10 PASS — 1 FAIL (LOG-008)**

---

### 4. configure-smtp

**File:** `supabase/functions/configure-smtp/index.ts`

| # | Check | Status | Evidence |
|---|-------|--------|----------|
| 1 | **Authentication** — JWT validated | PASS | `index.ts:30-50` — Bearer token extracted, `supabaseUser.auth.getUser()` verifies JWT |
| 2 | **Authorization** — Permission checked | PASS | `index.ts:53-59` — `hasAnyPermission(ctx, [PERMISSIONS.tenant.settings, PERMISSIONS.platform.tenants])` — requires `tenant.settings.manage` OR `platform.tenants.manage` |
| 3 | **Rate Limiting** — API-002 | PASS | `index.ts:98-104` — `checkRateLimit('configure-smtp', user.id, 5)` — 5 req/min/admin (POST only). GET is not rate-limited (read-only, acceptable). |
| 4 | **Input Validation** — API-003 | **WARN** | `index.ts:124-187` — smtp_port validated (integer 1-65535), provider_name validated against allowlist, required fields checked. **GAP:** `from_email` and `reply_to_email` are checked for presence but NOT validated as email addresses. `smtp_host` is not validated for hostname format. `daily_limit` and `rate_limit_per_second` are not range-validated. |
| 5 | **Output Encoding** — API-004 | PASS | `index.ts:235-245` — `JSON.stringify()` for all responses; `Content-Type: application/json` on all responses; audit log metadata excludes `api_key` and `smtp_password` from `changed_fields` (`index.ts:228`) |
| 6 | **SSRF Prevention** — INJ-008 | PASS | No external HTTP calls from user input. All operations go through Supabase RPC (`upsert_smtp_settings`, `get_active_smtp_settings`). The `smtp_host` field is stored in DB but not used for outbound connections from the edge function. |
| 7 | **Audit Logging** — LOG-008 | **FAIL** | `index.ts:218-230` — logs to `admin_actions` (action_type=`config_change`, target_type=`smtp_settings`). **GAP 1:** No `security_events` insert — SMTP credential changes should be security events. **GAP 2:** Audit log insert is in a try/catch that silently swallows errors (`index.ts:231-233`) — if audit fails, the operation succeeds with no alert. **PARTIAL VIOLATION: LOG-008.** |
| 8 | **Error Handling** | PASS | `index.ts:247-256` — catch block returns generic `"Failed to configure SMTP"`, no internal details leaked. RPC errors return generic message. |
| 9 | **CORS** | PASS | `index.ts:10-12` — `handleOptionsRequest(req)` for OPTIONS; `corsHeaders(req)` on all responses. Same shared CORS config. |
| 10 | **Secrets** | PASS | `index.ts:18-20` — all secrets from `Deno.env.get()`. No hardcoded secrets. User-provided secrets (api_key, smtp_password) forwarded to RPC, excluded from audit log. Missing env vars fail fast with 500. |

**Score: 8/10 PASS — 1 FAIL (LOG-008 partial), 1 WARN (API-003 gap)**

---

## CORS Configuration Audit

**File:** `supabase/functions/_shared/cors.ts`

| Check | Status | Evidence |
|-------|--------|----------|
| All allowed origins explicitly listed | PASS | `cors.ts:5-15` — `PRODUCTION_ORIGINS` (2 entries) + `DEV_ORIGINS` (3 entries), all explicit URLs |
| No wildcard (`*`) used | PASS | `cors.ts:23-27` — `getAllowedOrigin()` checks `ALLOWED_ORIGINS.includes(reqOrigin)`. If not found, returns `ALLOWED_ORIGINS[0]` (first production origin), never `*` |
| Localhost included for development | PASS | `cors.ts:11-15` — `DEV_ORIGINS` includes `localhost:3000`, `localhost:3001`, `localhost:5173` |
| Dev origins restricted to local | PASS | `cors.ts:17` — `isLocalDev = Deno.env.get('DENO_DEPLOYMENT_ID') === undefined`. Dev origins only included when `DENO_DEPLOYMENT_ID` is unset (local dev). |
| Security headers present | PASS | `cors.ts:35-43` — `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Strict-Transport-Security`, `X-XSS-Protection`, `Referrer-Policy`, `Content-Security-Policy`, `Permissions-Policy` |
| Allowed methods restricted | PASS | `cors.ts:31` — `POST, OPTIONS` only (no DELETE, PUT, PATCH) |
| Allowed headers restricted | PASS | `cors.ts:32` — `authorization, x-client-info, apikey, content-type` only |

**CORS Score: 7/7 PASS**

---

## Shared Module Audit

### rateLimit.ts (`_shared/rateLimit.ts`)

| Check | Status | Evidence |
|-------|--------|----------|
| DB-backed distributed rate limiting | PASS | `rateLimit.ts:94-114` — uses `check_rate_limit_db` RPC with token bucket (max_tokens, refill_seconds) |
| In-memory fallback | PASS | `rateLimit.ts:121-140` — per-instance sliding window fallback |
| Circuit breaker | PASS | `rateLimit.ts:25-54` — opens after 3 DB failures, 30s cooldown to half-open |
| Fail-closed for anonymous | PASS | `rateLimit.ts:142-148` — no userId → deny (fail-closed) |
| Clear function for testing | PASS | `rateLimit.ts:155-157` — `clearRateLimit()` for test cleanup |

### requestValidation.ts (`_shared/requestValidation.ts`)

| Check | Status | Evidence |
|-------|--------|----------|
| Content-Type validation | PASS | `requestValidation.ts:63-70` — POST/PUT/PATCH must have `application/json` |
| Body size validation | PASS | `requestValidation.ts:73-80` — max 1MB default, configurable |
| UUID validation | PASS | `requestValidation.ts:7,14-16` — regex validates UUID v1-v5 |
| GET/OPTIONS skip validation | PASS | `requestValidation.ts:57-60` — skips body validation for GET/OPTIONS |

### canonicalAuth.ts (`_shared/canonicalAuth.ts`)

| Check | Status | Evidence |
|-------|--------|----------|
| Uses canonical `get_app_context` RPC | PASS | `canonicalAuth.ts:20-32` — `getAppContext()` calls `supabaseClient.rpc('get_app_context')` |
| Permission constants defined | PASS | `canonicalAuth.ts:82-118` — `PERMISSIONS` object with platform and tenant permission strings |
| `canAssignTenantRole` RPC check | PASS | `canonicalAuth.ts:124-139` — calls `can_assign_tenant_role` RPC, fail-closed on error |
| `canManagePlatformRole` RPC check | PASS | `canonicalAuth.ts:144-158` — calls `can_manage_platform_role` RPC, fail-closed on error |
| No legacy `profiles.role` reads | PASS | All authorization via canonical RPC, no direct table reads |

### responseHelpers.ts (`_shared/responseHelpers.ts`)

| Check | Status | Evidence |
|-------|--------|----------|
| `safeErrorMessage` strips DB internals | PASS | `responseHelpers.ts:30-77` — `DB_ERROR_PATTERNS` regex array catches schema/table/function leaks |
| `safeErrorResponse` with CORS | PASS | `responseHelpers.ts:88-100` — sanitized error + JSON response |
| `errorResponse` with CORS | PASS | `responseHelpers.ts:116-134` — string passthrough or error sanitization |
| `successResponse` with CORS | PASS | `responseHelpers.ts:144-158` — JSON response with CORS headers |
| `sanitizeAIOutput` | PASS | `responseHelpers.ts:167-178` — strips HTML, control chars, truncates |
| `detectMaliciousContent` | PASS | `responseHelpers.ts:186-197` — detects script tags, javascript:, event handlers, data:html |

---

## Summary Findings

### Which functions have rate limiting?

| Function | Rate Limited | Limit | Evidence |
|----------|-------------|-------|----------|
| provision-tenant-owner | YES | 5/min/admin | `index.ts:101` |
| admin-invite-user | YES | 10/min/admin | `index.ts:147` |
| set-role | YES | 5/min/user | `index.ts:103` |
| configure-smtp | YES (POST only) | 5/min/admin | `index.ts:98` |

**All 4 functions have rate limiting. API-002: PASS for all.**

### Which functions validate all inputs?

| Function | All Inputs Validated | Evidence |
|----------|---------------------|----------|
| provision-tenant-owner | YES | tenant_id (UUID), owner_email (regex+length), names (sanitizeString) |
| admin-invite-user | YES | email (regex+length), role (allowlist), full_name (sanitize+maxlen) |
| set-role | YES | role (allowlist of 3), JSON body (try/catch) |
| configure-smtp | PARTIAL | provider_name (allowlist), smtp_port (range), required fields (presence). **GAP:** from_email, reply_to_email not email-validated; smtp_host not hostname-validated; daily_limit, rate_limit_per_second not range-validated |

**3/4 fully validate inputs. configure-smtp has an API-003 gap (WARN).**

### Which functions log to audit tables?

| Function | admin_actions | security_events | Evidence |
|----------|--------------|-----------------|----------|
| provision-tenant-owner | YES | YES | `index.ts:165-173`, `index.ts:176-182` |
| admin-invite-user | YES | YES | `index.ts:238-246`, `index.ts:249-255` |
| set-role | **NO** | **NO** | No audit logging in handler — **LOG-008 VIOLATION** |
| configure-smtp | YES | **NO** | `index.ts:218-230` — admin_actions only, no security_events — **LOG-008 PARTIAL VIOLATION** |

**2/4 fully log to both audit tables. set-role has a LOG-008 violation. configure-smtp has a partial LOG-008 violation.**

### Any hardcoded secrets?

**No.** All 4 functions read secrets from `Deno.env.get()`:
- `SUPABASE_URL` — `provision-tenant-owner/index.ts:22`, `admin-invite-user/index.ts:17`, `set-role/index.ts:12`, `configure-smtp/index.ts:18`
- `SUPABASE_SERVICE_ROLE_KEY` — same pattern in all 4
- `SUPABASE_ANON_KEY` — same pattern in all 4
- `PUBLIC_ORIGIN` — `provision-tenant-owner/index.ts:25`, `admin-invite-user/index.ts:21`

No hardcoded API keys, passwords, or tokens found in any function.

### Any SSRF risks?

**No.** None of the 4 functions make outbound HTTP calls from user-supplied input:
- `provision-tenant-owner` — calls Supabase Admin API `inviteUserByEmail()` with sanitized email
- `admin-invite-user` — calls Supabase Admin API `inviteUserByEmail()` with sanitized email
- `set-role` — calls Supabase RPC `set_own_role()` with allowlisted role string
- `configure-smtp` — calls Supabase RPCs `upsert_smtp_settings()` / `get_active_smtp_settings()`

The `smtp_host` field in `configure-smtp` is stored in the database but is not used for any outbound connection from the edge function itself. The Supabase email infrastructure uses it later, but that is outside the edge function's scope.

**INJ-008: PASS for all 4 functions.**

### CORS configuration issues?

**No issues found.** The shared CORS configuration in `_shared/cors.ts` is properly configured:
- Explicit origin allowlist (no wildcard `*`)
- Dev origins (localhost) only included when `DENO_DEPLOYMENT_ID` is unset
- Security headers on all responses (nosniff, DENY, HSTS, XSS-Protection, CSP, Referrer-Policy, Permissions-Policy)
- Allowed methods restricted to `POST, OPTIONS`
- Allowed headers restricted to `authorization, x-client-info, apikey, content-type`

---

## Rulebook Compliance Matrix

| Rule | provision-tenant-owner | admin-invite-user | set-role | configure-smtp |
|------|----------------------|-------------------|----------|----------------|
| **API-002** (Rate Limiting) | PASS | PASS | PASS | PASS |
| **API-003** (Input Validation) | PASS | PASS | PASS | WARN |
| **API-004** (Output Encoding) | PASS | PASS | PASS | PASS |
| **INJ-008** (SSRF Prevention) | PASS | PASS | PASS | PASS |
| **LOG-008** (Audit Trails) | PASS | PASS | **FAIL** | **FAIL** (partial) |

---

## Remediation Recommendations

### P0 — Blocking Violations (must fix before production)

1. **set-role: Add audit logging (LOG-008)**
   - Add `admin_actions` insert after successful `set_own_role` RPC call
   - Add `security_events` insert with event_type=`role_change`, severity=`medium`
   - Include: user_id, previous role (if available), new role, user_agent, timestamp
   - File: `supabase/functions/set-role/index.ts` — insert after line 140 (before success response)

2. **configure-smtp: Add security_events logging (LOG-008)**
   - Add `security_events` insert after successful `upsert_smtp_settings` RPC call
   - event_type=`smtp_config_change`, severity=`high` (involves credentials)
   - Include: admin_id, tenant_id, provider_name, changed_fields (excluding secrets)
   - File: `supabase/functions/configure-smtp/index.ts` — insert after line 233

### P1 — Should Fix

3. **configure-smtp: Validate email fields (API-003)**
   - Add email regex validation for `from_email` and `reply_to_email`
   - Add hostname validation for `smtp_host` (RFC 1123 hostname format)
   - Add range validation for `daily_limit` (1-100000) and `rate_limit_per_second` (1-1000)
   - File: `supabase/functions/configure-smtp/index.ts` — after line 146

4. **configure-smtp: Alert on audit log failure (LOG-008 resilience)**
   - The try/catch at `index.ts:231-233` silently swallows audit failures
   - Consider: log to `security_events` with severity=`high` when audit insert fails
   - Or: fail the operation if audit cannot be written (stricter, but may impact availability)

### P2 — Nice to Have

5. **set-role: Log previous role in audit entry**
   - The `set_own_role` RPC could return the previous role for audit purposes
   - This would give a complete before/after trail in `admin_actions`

6. **All functions: Add `X-RateLimit-*` response headers**
   - The `checkRateLimit` function returns `remaining` and `resetAt` but these are not exposed to the client
   - Adding `X-RateLimit-Remaining` and `X-RateLimit-Reset` headers would improve client UX

---

## Test Files Created

| File | Tests | Rulebook Coverage |
|------|-------|-------------------|
| `supabase/functions/provision-tenant-owner/test.ts` | 11 | API-002, API-003, API-004, LOG-008 |
| `supabase/functions/admin-invite-user/test.ts` | 13 | API-002, API-003, API-004, LOG-008 |
| `supabase/functions/set-role/test.ts` | 12 | API-002, API-003, API-004, LOG-008 |
| `supabase/functions/configure-smtp/test.ts` | 17 | API-002, API-003, API-004, INJ-008, LOG-008 |
| **Total** | **53** | |

---

## Methodology

- **Static analysis:** All 4 edge function `index.ts` files read in full (195-263 lines each)
- **Shared module analysis:** `cors.ts`, `rateLimit.ts`, `requestValidation.ts`, `canonicalAuth.ts`, `responseHelpers.ts` read in full
- **Checklist:** 10 security checks per function (auth, authz, rate limit, input validation, output encoding, SSRF, audit logging, error handling, CORS, secrets)
- **Evidence:** Every finding cited with `file:line` references
- **Test files:** Deno test files created for each function with tests for 401, 403, 429, 400, 200, and audit log verification

---

*Generated: 2026-07-31 | Wave 2.1 Edge Function Security Drill | SecurityArchitectureThreatCouncil | APIRedTeamer*
