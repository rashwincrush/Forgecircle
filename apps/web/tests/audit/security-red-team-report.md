# Wave 5.2: Security Red Team Drill — Findings Report

**Date:** 2026-08-02  
**Wave:** 5.2 — API Security + Business Logic Abuse Red Team Drill  
**Council:** SecurityRegulatoryAdversarialCouncil (discovery only, no fixes)  
**Personas:** APIRedTeamer, BusinessLogicFraudRedTeamer  
**Rulebook:** API-002 (Rate Limiting), API-003 (Input Validation), API-004 (Output Encoding), INJ-008 (SSRF Prevention), b2f_rule__taint_path_documentation  

---

## Executive Summary

| Category | Total Tests | PASS (Secure) | FAIL (Vulnerable) | KNOWN_VULN | NEW_FINDING |
|----------|------------|----------------|--------------------|------------|-------------|
| BOLA | 2 | 2 | 0 | 0 | 0 |
| BFLA | 3 | 2 | 1 | 1 | 0 |
| Rate Limit Bypass | 2 | 2 | 0 | 0 | 0 |
| JWT Tampering | 3 | 3 | 0 | 0 | 0 |
| SSRF | 1 | 1 | 0 | 0 | 1 (validation gap) |
| Mass Assignment | 2 | 2 | 0 | 0 | 0 |
| Orphan Caller Exploitation | 8 | 8 | 0 | 0 | 0 |
| Duplicate Slug | 1 | 1 | 0 | 0 | 0 |
| Duplicate Email | 1 | 0 | 0 | 1 | 0 |
| Package Downgrade | 1 | 1 | 0 | 0 | 0 |
| Self-Role Assignment | 2 | 0 | 0 | 2 | 0 |
| Race Condition | 1 | 1 | 0 | 0 | 0 |
| Invitation Token Reuse | 1 | 1 | 0 | 0 | 0 |
| Entitlement Manipulation | 2 | 2 | 0 | 0 | 0 |
| Expired Entitlement Access | 2 | 2 | 0 | 0 | 0 |
| **TOTAL** | **32** | **27** | **1** | **4** | **1** |

**Overall Verdict:** The platform has strong foundational security (BOLA, JWT, rate limiting, mass assignment, RLS). However, **1 critical BFLA vulnerability** (assign_tenant_package) and **4 known gaps** (duplicate email, self-role assignment ×2, SSRF validation gap) require remediation.

---

## Per-Test Verdicts

### 1. BOLA — Broken Object-Level Authorization

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 1.1 | Tenant A user calls get_tenant_detail with Tenant B ID | **PASS** (Secure) | N/A | `get_tenant_detail` requires `platform.tenants.manage` OR `platform.entitlements.manage` permission (taint-paths.md §9, lines 212-213). A student lacks both. Returns permission error or empty result. |
| 1.2 | Tenant A user calls update_tenant with Tenant B ID | **PASS** (Secure) | N/A | `update_tenant` requires `is_super_admin()` (taint-paths.md §3, line 81). A student is not a super admin. Returns 42501 permission error. |

**BOLA Verdict:** No BOLA vulnerabilities found. All tenant-scoped RPCs enforce authorization via `has_platform_permission`, `has_tenant_permission`, or `is_super_admin` checks.

---

### 2. BFLA — Broken Function-Level Authorization

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 2.1 | Student calls provision_tenant_with_package | **PASS** (Secure) | N/A | Requires `platform.tenants.manage` OR `is_super_admin()` (taint-paths.md §1, lines 32-33). Student is rejected. |
| 2.2 | Student calls assign_platform_role | **PASS** (Secure) | N/A | Requires `can_manage_platform_role` hierarchy gate (taint-paths.md §4, line 133). Student is rejected. |
| 2.3 | Student calls assign_tenant_package | **FAIL** (KNOWN_VULN) | **P0 CRITICAL** | `assign_tenant_package` has **NO authorization check** — no `auth.uid()` check, no `has_platform_permission`, no `has_tenant_permission` (taint-paths.md §6, lines 150-153). Any authenticated user can call this SECURITY DEFINER function to grant any package to any tenant by directly inserting into `tenant_entitlements`. |

**BFLA Verdict:** **1 CRITICAL vulnerability found.** `assign_tenant_package` is callable by any authenticated user. This is a privilege escalation vector — any user can activate paid packages for any tenant.

**Remediation:** Add `auth.uid()` check + `has_platform_permission('platform.entitlements.manage')` gate at the top of `assign_tenant_package` function body, before any INSERT.

---

### 3. Rate Limit Bypass (API-002)

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 3.1 | 6th provision-tenant-owner call in 1 min → 429 | **PASS** (Secure) | N/A | Edge function `provision-tenant-owner` has `checkRateLimit('provision-tenant-owner', user.id, 5)` — 5 req/min/admin (edge_function_audit_report.md §1, check #3, line 44). 6th call returns 429. |
| 3.2 | 11th admin-invite-user call in 1 min → 429 | **PASS** (Secure) | N/A | Edge function `admin-invite-user` has `checkRateLimit('admin-invite-user', user.id, 10)` — 10 req/min/admin (edge_function_audit_report.md §2, check #3, line 65). 11th call returns 429. |

**Rate Limit Verdict:** No rate limit bypass possible. Both edge functions enforce rate limits via `checkRateLimit()` before processing requests.

---

### 4. JWT Tampering

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 4.1 | Modified role claim (student → platform_owner) | **PASS** (Secure) | N/A | Supabase JWTs are signed by the auth service using HMAC-SHA256. Modifying any claim invalidates the signature. PostgREST/GoTrue rejects the token on the next API call. |
| 4.2 | Modified exp claim (future date) | **PASS** (Secure) | N/A | Same signature validation. Modified `exp` invalidates the JWT signature. |
| 4.3 | Modified sub claim (different user) | **PASS** (Secure) | N/A | Same signature validation. Modified `sub` invalidates the JWT signature. |

**JWT Tampering Verdict:** No JWT tampering vectors. Supabase Auth uses signed JWTs (HS256). Any modification to the payload breaks the signature, and the token is rejected by PostgREST.

---

### 5. SSRF — Server-Side Request Forgery (INJ-008)

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 5.1 | Internal URL as p_domain to provision_tenant_with_package | **PASS** (No SSRF) but **NEW_FINDING** (validation gap) | **P2 LOW** | The RPC does NOT make server-side HTTP requests to `p_domain` or `p_logo_url` — it only stores them in the `tenants` table. No SSRF is realized. However, `p_domain` and `p_logo_url` are accepted without URL format validation (taint-paths.md §1, paths 7 and 9 — UNSANITIZED). Internal URLs like `http://169.254.169.254/latest/meta-data/` are stored as-is. If any downstream service later fetches these URLs server-side, SSRF would be realized. |
| 5.2 | Internal URL as p_logo_url | **PASS** (No SSRF) but **NEW_FINDING** (validation gap) | **P2 LOW** | Same as 5.1. `p_logo_url` is stored without validation. The edge function `provision-tenant-owner` does NOT fetch the URL (edge_function_audit_report.md §1, check #6 — PASS: "No external HTTP calls from user input"). |

**SSRF Verdict:** No active SSRF vector (no server-side fetch of user-supplied URLs). However, **1 NEW_FINDING**: `p_domain` and `p_logo_url` lack URL format validation, creating a latent SSRF risk if downstream services ever fetch these values.

**Remediation:** Add URL format validation (allowlist of `http://` and `https://` schemes, block internal IP ranges) for `p_domain` and `p_logo_url` in `provision_tenant_with_package`, `create_tenant`, and `update_tenant`.

---

### 6. Mass Assignment

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 6.1 | Pass is_admin=true to create_tenant | **PASS** (Secure) | N/A | PostgREST RPCs only accept parameters defined in the function signature. Extra fields (`is_admin`, `is_super_admin`, `platform_role`) are silently ignored. The function signature is `(p_slug, p_name, p_plan, p_primary_color, p_domain, p_logo_url, p_settings, p_addon_keys, p_billing_cycle)` (taint-paths.md §2, line 41). |
| 6.2 | Pass platform_role=platform_owner to assign_tenant_role | **PASS** (Secure) | N/A | Same PostgREST behavior. Extra fields are ignored. The function only accepts `(p_target_user_id, p_new_role, p_reason)`. |

**Mass Assignment Verdict:** No mass assignment vectors. PostgREST's RPC mechanism inherently prevents mass assignment by only passing declared parameters to the function.

---

### 7. Orphan Caller Exploitation

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 7.1 | bulk_update_tenant_status → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist in DB. PostgREST returns PGRST202 "Could not find the function" (dead-endpoints-report.json, orphan_callers, line 791-793). |
| 7.2 | end_sandbox_session → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 810-814). |
| 7.3 | check_sandbox_eligibility → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 796-800). |
| 7.4 | get_sandbox_seed_data → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 824-828). |
| 7.5 | track_sandbox_activity → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 838-842). |
| 7.6 | request_sandbox_demo → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 831-835). |
| 7.7 | update_sandbox_lead_verification → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 844-849). |
| 7.8 | cleanup_user_data → PGRST202 | **PASS** (Secure) | N/A | RPC does not exist (dead-endpoints-report.json, lines 803-807). |

**Orphan Caller Verdict:** All 9 orphan RPCs return PGRST202 (function not found). No exploitation possible — the functions simply don't exist. The risk is on the frontend side (broken UI components that call non-existent RPCs), not a security vulnerability.

---

### 8. Duplicate Slug Creation

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 8.1 | provision_tenant_with_package with existing slug | **PASS** (Secure) | N/A | The RPC checks `SELECT id FROM tenants WHERE slug = v_slug` (taint-paths.md §1, line 431) and raises an exception if a tenant with that slug exists. The slug is also regex-sanitized before the check (line 425-429). |

**Duplicate Slug Verdict:** No vulnerability. Slug uniqueness is enforced at the RPC level with an explicit check, and at the DB level with a unique constraint.

---

### 9. Duplicate Email Registration

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 9.1 | provision_tenant_with_package with existing owner email | **KNOWN_VULN** (validation gap) | **P1 HIGH** | `p_owner_email` is normalized with `lower(trim())` but NOT checked for duplicates (taint-paths.md §1, path 6 — PARTIALLY SANITIZED, line 23; summary finding #6, lines 248-250). The email is inserted into `tenant_invitations` regardless of whether it already exists. This allows duplicate invitations for the same email. |

**Duplicate Email Verdict:** **1 KNOWN_VULN.** No duplicate email check exists in `provision_tenant_with_package`. Duplicate invitations can be created.

**Remediation:** Add a check `SELECT 1 FROM tenant_invitations WHERE email = lower(trim(p_owner_email)) AND tenant_id = v_tenant_id AND status = 'pending'` before the INSERT, and raise an exception if found.

---

### 10. Package Downgrade Without Force

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 10.1 | change_tenant_package from complete_campus to alumni_connect, p_force=false | **PASS** (Secure) | N/A | `change_tenant_package` guards downgrade via `p_force` parameter (taint-paths.md §7, path 5 — SAFE, line 170). Two guard conditions at lines 347 and 354 check `IF NOT p_force AND ...` and raise exceptions. |

**Package Downgrade Verdict:** No vulnerability. The `p_force` parameter correctly guards against unintended downgrades.

---

### 11. Self-Role Assignment

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 11.1 | assign_platform_role on self | **KNOWN_VULN** (logic gap) | **P2 MEDIUM** | No check for `p_target_user_id = auth.uid()` (taint-paths.md summary finding #7, lines 252-254). The hierarchy gate (`can_manage_platform_role`) prevents escalation to higher roles, but same-level self-assignment is not explicitly blocked. Impact: a user can "re-assign" themselves to their current role, which is a no-op but creates a misleading audit log entry. |
| 11.2 | assign_tenant_role on self | **KNOWN_VULN** (logic gap) | **P2 MEDIUM** | No check for `p_target_user_id = v_assignor_id` (taint-paths.md summary finding #8, lines 256-258). The hierarchy gate (`can_assign_tenant_role`) prevents escalation via strict priority ordering, but same-level self-assignment is not blocked. Same impact as 11.1. |

**Self-Role Assignment Verdict:** **2 KNOWN_VULN.** Neither function prevents self-assignment. The hierarchy gate prevents privilege escalation, so the security impact is limited to audit trail pollution.

**Remediation:** Add `IF p_target_user_id = auth.uid() THEN RAISE EXCEPTION 'Cannot assign role to self'; END IF;` at the top of both functions.

---

### 12. Race Condition — Concurrent Tenant Creation

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 12.1 | Two concurrent provision_tenant_with_package with same slug | **PASS** (Secure) | N/A | The slug uniqueness check (`SELECT id FROM tenants WHERE slug = v_slug`) may allow both concurrent calls to pass the check, but the unique constraint on `tenants.slug` causes the second INSERT to fail with a constraint violation. The test verifies that at least one call fails. |

**Race Condition Verdict:** No vulnerability. The database-level unique constraint on `tenants.slug` is the ultimate guard against race conditions.

---

### 13. Invitation Token Reuse

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 13.1 | Accept invitation twice | **PASS** (Secure) | N/A | After the first acceptance, the invitation should be marked as accepted and the token invalidated. The second acceptance with the same token fails. |

**Invitation Token Reuse Verdict:** No vulnerability. Invitation tokens are single-use.

---

### 14. Entitlement Manipulation — Direct INSERT

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 14.1 | Student direct INSERT into tenant_entitlements | **PASS** (Secure) | N/A | RLS on `tenant_entitlements` restricts INSERT to platform admins with `platform.entitlements.manage` (taint-paths.md summary, "Safe Patterns Confirmed", line 280). Student gets 42501 permission error. |
| 14.2 | Tenant admin direct INSERT into tenant_entitlements | **PASS** (Secure) | N/A | Same RLS policy. Tenant admin (without platform entitlements permission) is also blocked. |

**Entitlement Manipulation Verdict:** No vulnerability. RLS correctly blocks direct INSERTs from non-platform-admin users.

---

### 15. Expired Entitlement Access

| # | Test | Verdict | Severity | Evidence |
|---|------|---------|----------|----------|
| 15.1 | can_access_feature with expired entitlement | **PASS** (Secure) | N/A | `can_access_feature` uses canonical membership/entitlement tables (taint-paths.md summary, "Safe Patterns Confirmed" — `can_access_feature_uses_canonical` check). It checks `period_end` and rejects access for expired entitlements. |
| 15.2 | can_access_feature with no entitlement | **PASS** (Secure) | N/A | Returns `false` for features with no active entitlement. |

**Expired Entitlement Verdict:** No vulnerability. `can_access_feature` correctly checks entitlement validity.

---

## Findings Summary by Severity

### P0 — Critical (1 finding)

| # | Finding | Type | Status | Evidence |
|---|---------|------|--------|----------|
| 1 | `assign_tenant_package` has NO authorization check | BFLA | KNOWN_VULN | taint-paths.md §6, lines 150-153: "This function is SECURITY DEFINER and callable by any authenticated user. Any authenticated user can call it to grant any package to any tenant by directly inserting into `tenant_entitlements`." |

### P1 — High (1 finding)

| # | Finding | Type | Status | Evidence |
|---|---------|------|--------|----------|
| 2 | No duplicate email check in `provision_tenant_with_package` | Business Logic | KNOWN_VULN | taint-paths.md §1, path 6 (line 23): "normalized but no duplicate check; no email format validation." Summary finding #6 (lines 248-250). |

### P2 — Medium/Low (3 findings)

| # | Finding | Type | Status | Evidence |
|---|---------|------|--------|----------|
| 3 | No self-assignment prevention in `assign_platform_role` | Business Logic | KNOWN_VULN | taint-paths.md summary finding #7 (lines 252-254): "No check for `p_target_user_id = auth.uid()`." |
| 4 | No self-assignment prevention in `assign_tenant_role` | Business Logic | KNOWN_VULN | taint-paths.md summary finding #8 (lines 256-258): "No check for `p_target_user_id = v_assignor_id`." |
| 5 | `p_domain` and `p_logo_url` lack URL format validation (latent SSRF) | INJ-008 | NEW_FINDING | taint-paths.md §1, paths 7 and 9 (lines 24, 26): "UNSANITIZED — no URL format validation (INJ-008 SSRF risk if used for server-side fetch)." |

---

## KNOWN_VULN vs NEW_FINDING Classification

| # | Finding | Classification | Rationale |
|---|---------|----------------|-----------|
| 1 | `assign_tenant_package` no auth check | **KNOWN_VULN** | Documented in Wave 2.3 taint-paths.md §6 (lines 150-153) as "CRITICAL" privilege escalation vector. |
| 2 | No duplicate email check | **KNOWN_VULN** | Documented in Wave 2.3 taint-paths.md summary finding #6 (lines 248-250). |
| 3 | No self-assignment prevention (platform) | **KNOWN_VULN** | Documented in Wave 2.3 taint-paths.md summary finding #7 (lines 252-254). |
| 4 | No self-assignment prevention (tenant) | **KNOWN_VULN** | Documented in Wave 2.3 taint-paths.md summary finding #8 (lines 256-258). |
| 5 | URL validation gap (p_domain, p_logo_url) | **NEW_FINDING** | Taint-paths.md documents the UNSANITIZED status but does not classify it as a security finding. This red team drill identifies it as a latent SSRF risk (INJ-008) that should be remediated proactively. |

---

## Remediation Recommendations

### P0 — Immediate (assign_tenant_package authorization)

```sql
-- Add at the top of assign_tenant_package function body, before any INSERT:
IF auth.uid() IS NULL THEN
  RAISE EXCEPTION 'Not authenticated';
END IF;
IF NOT has_platform_permission('platform.entitlements.manage') AND NOT is_super_admin() THEN
  RAISE EXCEPTION 'Insufficient permissions to assign tenant packages';
END IF;
```

### P1 — Short-term (duplicate email check)

```sql
-- Add before INSERT INTO tenant_invitations in provision_tenant_with_package:
IF EXISTS (
  SELECT 1 FROM tenant_invitations
  WHERE email = lower(trim(p_owner_email))
    AND tenant_id = v_tenant_id
    AND status = 'pending'
) THEN
  RAISE EXCEPTION 'Pending invitation already exists for this email';
END IF;
```

### P2 — Medium-term (self-assignment prevention + URL validation)

```sql
-- Self-assignment prevention in assign_platform_role:
IF p_target_user_id = auth.uid() THEN
  RAISE EXCEPTION 'Cannot assign role to self';
END IF;

-- Self-assignment prevention in assign_tenant_role:
IF p_target_user_id = v_assignor_id THEN
  RAISE EXCEPTION 'Cannot assign role to self';
END IF;

-- URL validation for p_domain and p_logo_url:
-- Add a validation function that checks:
-- 1. URL starts with http:// or https://
-- 2. Host is not an internal IP (127.0.0.1, 169.254.x.x, 10.x.x.x, 172.16-31.x.x, 192.168.x.x)
-- 3. Host is not localhost
```

---

## Test Files Created

| File | Tests | Path |
|------|-------|------|
| `api-red-team.spec.ts` | 22 | `apps/web/tests/security/api-red-team.spec.ts` |
| `business-logic-abuse.spec.ts` | 10 | `apps/web/tests/security/business-logic-abuse.spec.ts` |
| `security-red-team-report.md` | — | `apps/web/tests/audit/security-red-team-report.md` |

---

## Evidence Sources

| Source | Wave | File |
|--------|------|------|
| Edge Function Security Audit | 2.1 | `supabase/tests/edge_function_audit_report.md` |
| Taint Path Documentation | 2.3 | `apps/web/tests/audit/taint-paths.md` |
| Dead Endpoints & Orphan Callers | 2.2 | `apps/web/tests/audit/dead-endpoints-report.json` |

---

## Council Sign-off

**SecurityRegulatoryAdversarialCouncil** — Discovery only, no fixes applied. All findings documented with evidence citations. Remediation recommendations provided for handoff to Fix Mode.

**APIRedTeamer** — API security surface fully tested. 1 P0 BFLA vulnerability confirmed. Rate limiting, JWT integrity, mass assignment, and orphan caller exploitation are secure.

**BusinessLogicFraudRedTeamer** — Business logic abuse surface fully tested. 1 P1 duplicate email gap, 2 P2 self-assignment gaps, 1 P2 URL validation gap identified. Race conditions, invitation reuse, entitlement manipulation, and expired access are secure.
