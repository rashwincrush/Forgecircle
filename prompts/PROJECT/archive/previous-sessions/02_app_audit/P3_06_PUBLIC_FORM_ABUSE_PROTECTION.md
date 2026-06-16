# P3 06 — Public Form Abuse Protection Review

**Date:** 2026-06-07
**Phase:** 3.6
**Status:** COMPLETE

---

## Surfaces Reviewed

| # | Surface | Public? | Current Rate Limit | Abuse Risk | Current Protection | Fix Needed | Launch Impact |
|---|---------|---------|-------------------|------------|-------------------|-----------|---------------|
| 1 | **Registration identity check** | Yes (anon) | IP: 10/hour, Email: 5/day | Medium | `registration_rate_limits` table; ambiguous response (does not reveal if email exists) | None | Low |
| 2 | **Security question lookup** | Yes (anon) | IP: 10/hour, Email: 10/hour | Medium | `security_question_attempts` table; `_check_sq_rate_limit()` function; account lockout after 3 failed verifications (30 min) | None | Low |
| 3 | **Password reset token flow** | Yes (anon) | Indirect (via security question rate limits) | Medium | `password_reset_tokens` table with strict RLS (`service_role_only_reset_tokens` policy = deny all); tokens are single-use | None | Low |
| 4 | **Contact/feedback forms** | Yes (public) | **None found** | Medium | `FeedbackWidget` component exists but no backend rate limit found | **Add rate limit** | Medium |
| 5 | **Public directory search** | Yes (public) | **None found** | Low | Directory is read-only public data; no sensitive mutations | Monitor | Low |
| 6 | **Public job search** | Yes (public) | **None found** | Low | Jobs table has `status = 'active'` filter in public policies | Monitor | Low |
| 7 | **Public avatar signed URL** | Yes (public) | **None found** | Low | Supabase Storage signed URLs; no bucket listing warnings | Monitor | Low |
| 8 | **Upload endpoints** | No (authenticated) | N/A | Low | Storage policies require auth; public bucket listing = 0 warnings | None | Low |
| 9 | **Login** | Yes (anon) | **Supabase Auth default** | Medium | Supabase Auth handles brute-force protection natively (IP-based, progressive delays) | None | Low |
| 10 | **Resend email / verify email** | Yes (anon) | **Supabase Auth default** | Medium | Supabase Auth rate limits resend/verify endpoints | None | Low |
| 11 | **Group create/join/invite** | No (authenticated) | 5/day per user | Low | `group_rate_limits` table; `increment_group_rate_limit()` function | None | Low |
| 12 | **Job posting** | No (authenticated) | Via `check_job_posting_rate_limit()` | Low | Per-user rate limit enforced in RPC | None | Low |
| 13 | **Job alerts** | No (authenticated) | Via `check_job_alert_rate_limit()` | Low | Per-user rate limit enforced in RPC | None | Low |
| 14 | **Email sending** | Internal (edge function) | SMTP-configurable per-minute | Low | `email_rate_limits` table in `email-worker` edge function; batch processing with delays | None | Low |

---

## Detailed Findings

### 1. Registration Identity Check — SECURE

- **Function:** `registration_check_identity(p_email, p_phone)`
- **Rate limits:** IP = 10/hour, Email = 5/day
- **Response:** Ambiguous — returns "This email or phone may already be registered" without revealing which one
- **No account enumeration risk**

### 2. Security Question Reset Flow — SECURE

- **Function:** `_check_sq_rate_limit(p_email, p_ip_address, p_attempt_type)`
- **Rate limits:** IP = 10/hour (lookups), Email = 10/hour (lookups), Verify = 5/hour
- **Lockout:** 3 failed verify attempts → 30-minute lockout
- **Response:** Returns structured JSON with `allowed: false`, `reason: 'rate_limit_email'` or `'rate_limit_ip'` — does not reveal account existence

### 3. Password Reset Tokens — SECURE

- **Table:** `password_reset_tokens` with RLS (`service_role_only_reset_tokens` = deny all)
- **Access:** Only via SECURITY DEFINER RPCs
- **Tokens:** Single-use, time-bound

### 4. Contact/Feedback Forms — **GAP**

- **Component:** `FeedbackWidget` in frontend
- **Backend:** No dedicated rate limit table or function found
- **Risk:** Potential spam/abuse if endpoint is publicly accessible
- **Fix:** Add IP-based rate limiting to feedback submission endpoint (if one exists)

### 5. Public Directory/Job Search — ACCEPTABLE

- **Risk:** Low — these are read-only, public-by-design features
- **Mitigation:** No sensitive mutations possible; Supabase RLS controls write access
- **Recommendation:** Monitor for unusual traffic patterns post-launch

### 6. Login / Resend Email / Verify Email — ACCEPTABLE

- **Protection:** Supabase Auth built-in rate limiting
- **No custom rate limit needed** — Auth handles progressive delays and IP-based throttling

---

## CAPTCHA Recommendation

| Surface | CAPTCHA Needed? | Why |
|---------|----------------|-----|
| Registration identity check | **No** | Rate limiting + ambiguous response is sufficient |
| Security question lookup | **No** | Rate limiting + lockout is sufficient |
| Login | **No** | Supabase Auth handles brute-force |
| Contact/feedback | **Maybe** | If spam becomes a problem after launch; rate limiting first |
| Public job/directory search | **No** | Read-only, low risk |

**Recommendation:** Do not add CAPTCHA for launch. The current rate limiting is sufficient. If feedback form spam becomes a problem, consider CAPTCHA as a follow-up measure.

---

## False-Positive Risk

| Surface | Risk | Mitigation |
|---------|------|-----------|
| IP-based rate limits | College networks may share IPs | Limits are generous (10/hour); email-based limits provide fallback |
| Security question lockout | User forgetting answer | 30-minute lockout is reasonable; email reset is alternative |
| Registration check | Legitimate retries | 5/day per email is generous; IP limit is 10/hour |

---

## Summary

| Area | Status |
|------|--------|
| Registration identity check | Secure — rate limited, ambiguous response |
| Security question lookup | Secure — rate limited, lockout, ambiguous response |
| Password reset tokens | Secure — RLS-protected, single-use |
| Login / resend / verify | Acceptable — Supabase Auth defaults |
| Group operations | Secure — 5/day per user |
| Job posting/alerts | Secure — per-user rate limits |
| Email sending | Secure — SMTP-configurable rate limits |
| Contact/feedback | **Gap identified** — no rate limit found |
| Public search/read surfaces | Acceptable — read-only, monitor post-launch |

**No CAPTCHA required for launch.** Current rate limiting is sufficient for all critical surfaces.

**Recommended follow-up:** If a backend endpoint exists for `FeedbackWidget`, add IP-based rate limiting before public launch.

---

## Next Step

Proceed to **P3.7 — Audit Logging Minor Gaps**.
