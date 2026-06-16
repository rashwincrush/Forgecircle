# Penetration Test Preparation Guide

**Platform:** Alumni Network  
**Date:** 2026-06-16  
**Scope:** Web Application + API (Supabase) + Storage  

---

## Pre-Pen-Test Checklist

### 1. Scope Definition
- **In scope:** Frontend React app, Supabase REST/RPC API, Supabase Storage
- **Out of scope:** Supabase infrastructure itself (Supabase handles platform security), Vercel CDN infrastructure
- **Test type:** Black-box + authenticated grey-box (with test accounts)

### 2. Test Accounts to Provide to Tester

| Account Type | Purpose | Notes |
|-------------|---------|-------|
| `pending_alumni` | Test unapproved user restrictions | Cannot access protected routes |
| `approved_alumni` | Test alumni permissions | Standard user |
| `approved_student` | Test student permissions | Standard user |
| `employer` | Test employer restrictions | Cannot access directory/mentorship |
| `admin` | Test admin panel | Do NOT use super_admin |
| `blocked_user` | Test blocked account restrictions | Read-only access |

**DO NOT** provide production super_admin credentials.

### 3. Known Security Controls (Share with Tester)

| Control | Implementation | Where |
|---------|---------------|-------|
| Authentication | Supabase JWT | All protected routes |
| Authorization | RLS on all tables | PostgreSQL |
| Rate Limiting | Per-user + per-IP | RPC + IP table |
| XSS Prevention | DOMPurify sanitization | MessageBubble.js |
| CSRF Prevention | Supabase handles via JWT | Auth layer |
| SQL Injection | Parameterized queries (Supabase) | All RPC calls |
| File Upload | MIME type validation + size limits | Storage bucket config |
| Secrets | No secrets in frontend (anon key only) | App.js, env vars |

### 4. OWASP Top 10 Self-Assessment

| Vulnerability | Status | Notes |
|--------------|--------|-------|
| A01: Broken Access Control | ✅ MITIGATED | RLS + ProtectedRoute + hasPermission checks |
| A02: Cryptographic Failures | ✅ MITIGATED | HTTPS enforced, Supabase encrypts at rest |
| A03: Injection | ✅ MITIGATED | Supabase parameterized queries |
| A04: Insecure Design | ⚠️ PARTIAL | Some RLS policies need load testing |
| A05: Security Misconfiguration | ⚠️ PARTIAL | Storage bucket policy just hardened |
| A06: Vulnerable Components | ⚠️ UNKNOWN | Run `npm audit` before pen test |
| A07: Auth/Session Failures | ✅ MITIGATED | Supabase Auth JWTs, no long-lived tokens |
| A08: SSRF | ✅ LOW RISK | No server-side URL fetching |
| A09: Security Logging | ✅ MITIGATED | Audit logs, Sentry, activity_logs table |
| A10: SSRF/Request Forgery | ✅ LOW RISK | No webhooks or server-side requests |

### 5. High-Risk Areas to Focus On

| Area | Risk | Why |
|------|------|-----|
| **Direct Messages** | HIGH | Rich text rendering, file uploads, sender/recipient isolation |
| **Admin Panel** | HIGH | Must be completely inaccessible to non-admin roles |
| **Supabase Storage** | HIGH | File bucket policies — just hardened but untested |
| **Employer Access** | MEDIUM | Complex role restrictions across multiple modules |
| **Mentorship Chat** | MEDIUM | Relationship-based access control logic |
| **Job Applications** | MEDIUM | Applicant data must only be visible to the posting employer |

### 6. Pre-Pen-Test Tasks

- [ ] Run `npm audit` and resolve HIGH/CRITICAL vulnerabilities
- [ ] Confirm storage buckets are set to private (migration `20260616_storage_security_hardening.sql` applied)
- [ ] Confirm IP rate limiting is active (migration `20260616_ip_rate_limiting.sql` applied)
- [ ] Rotate all test account passwords before tester engagement
- [ ] Confirm Supabase project is NOT in maintenance mode
- [ ] Provide tester with staging URL (not production)
- [ ] Schedule with 2-week notice for tester

### 7. Remediation SLAs (Post-Pen-Test)

| Severity | Fix Timeline |
|----------|-------------|
| Critical | 24 hours |
| High | 7 days |
| Medium | 30 days |
| Low | 90 days |
| Informational | Next sprint |

---

## Recommended Pen Test Vendors (Higher Ed)

| Vendor | Specialty | Typical Cost |
|--------|----------|-------------|
| NCC Group | Web apps + API | $15-25k |
| Coalfire | Higher ed compliance | $12-20k |
| Bishop Fox | OWASP-focused | $10-18k |
| Cobalt.io | Crowdsourced, fast | $5-10k |
| HackerOne | Bug bounty program | Variable |

---

*Run this after applying all security migrations from `supabase/migrations/20260616_*.sql`*
