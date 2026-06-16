# REMEDIATION_P0_REMAINING_23_PUBLIC_FUNCTION_AUDIT

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Audit Date:** June 7, 2026
**Purpose:** Inspect all 23 remaining anon-executable SECURITY DEFINER functions for data sensitivity

---

## EXECUTIVE SUMMARY

| Status | Count |
|--------|-------|
| SAFE_PUBLIC_READ | 14 |
| SAFE_PUBLIC_AUTH_FLOW_WITH_RATE_LIMIT | 2 |
| PUBLIC_BUT_NEEDS_RATE_LIMIT | 2 |
| PUBLIC_BUT_LEAKS_DATA | 3 |
| SHOULD_NOT_BE_PUBLIC | 2 |

---

## DETAILED FUNCTION AUDIT

### DIRECTORY (6 functions)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 1 | `get_directory_cards` | `p_search text, p_limit integer, p_offset integer` | Directory search | Public alumni directory | `profiles`, `v_profiles_directory_card`, `v_directory_connection_states`, `mentors_directory` | No | Full name, company, job title, location, avatar, role, mentorship status | No (uses `get_directory_profiles_search`) | Delegates to `get_directory_profiles_search` | **PUBLIC_BUT_LEAKS_DATA** | Returns card view via `get_directory_profiles_search` filters, but also includes `connection_status` (not meaningful for anon). Low risk. |
| 2 | `get_directory_profile` | `p_id uuid` | Directory detail | Public profile view | `profiles` | No | Full name, graduation year, degree, department, job title, company, location, avatar | No | `is_deleted=false` AND `show_in_directory=true` | **SAFE_PUBLIC_READ** | ✅ Properly filters deleted and hidden profiles. No PII leakage. |
| 3 | `get_directory_profiles` | `()` | Directory list | Public alumni directory | `directory_profiles_base` | No | Name, year, degree, company, job, location, avatar, role | No | Employer blocked + admin check + `is_deleted=false`, `is_active=true`, `approval_status='approved'`, `show_in_directory=true` | **SAFE_PUBLIC_READ** | ✅ Multi-layer filter. Employer blocked. Only approved/active/visible profiles. |
| 4 | `get_directory_profiles` | `p_limit integer, p_offset integer` | Directory list | Public alumni directory | `directory_profiles_base` | No | Same as above | No | Employer blocked only (`<> 'employer'`) | **PUBLIC_BUT_LEAKS_DATA** | ⚠️ Employer blocked but does NOT filter by `is_deleted`, `is_active`, `approval_status`. Could return rejected/deleted/inactive profiles to anon. |
| 5 | `get_directory_profiles_search` | `p_search text, p_limit integer, p_offset integer` | Directory search | Public alumni directory | `directory_profiles_base` | No | Same as above | No | Employer blocked + admin check + `is_deleted=false`, `is_active=true`, `approval_status='approved'`, `show_in_directory=true` | **SAFE_PUBLIC_READ** | ✅ Proper filters. Employer blocked. Admin sees all. |
| 6 | `get_directory_profiles_secure` | `p_search text, p_limit integer, p_offset integer` | Directory search | Delegates to overload | `directory_profiles_public` | No | Same as above | No | Employer blocked + admin check + `is_deleted=false`, `is_active=true`, `approval_status='approved'`, `show_in_directory=true` | **SAFE_PUBLIC_READ** | ✅ Delegates to overload with sort. Same filters. |
| 7 | `get_directory_profiles_secure` | `p_search text, p_limit integer, p_offset integer, p_sort_field text, p_sort_dir text` | Directory search | Public alumni directory | `directory_profiles_public` | No | Same as above + education details | No | Employer blocked + admin check + `is_deleted=false`, `is_active=true`, `approval_status='approved'` | **SAFE_PUBLIC_READ** | ✅ Same filters. Education data is public domain. |
| 8 | `get_directory_role_counts` | `()` | Directory stats | Public stats | `profiles` | No | Count only | No | `is_deleted=false` | **SAFE_PUBLIC_READ** | ✅ Only returns counts, no PII. |

### GROUPS (3 functions)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 9 | `get_group_details_secure` | `p_group_id uuid` | Group info | Public group discovery | `groups`, `group_members`, `group_invitations` | No | Group name, description, tags | No | Private groups restricted to members only. Returns minimal info for non-members. | **SAFE_PUBLIC_READ** | ✅ Proper privacy controls. Non-members get restricted view. |
| 10 | `get_group_poll_option_counts` | `p_group_id uuid` | Group polls | Public poll results | `group_poll_options`, `group_polls`, `group_poll_votes` | No | Vote counts | No | **Requires auth**: `IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Not authenticated'` | **SHOULD_NOT_BE_PUBLIC** | ❌ Function requires auth. Should not be anon-executable. The `auth.uid()` check will block anon calls, but the function should not even be exposed. Remove anon access. |
| 11 | `list_group_members` | `p_group_id uuid` | Group members | Public group info | `group_memberships`, `profiles` | No | Member names, roles | No | No filter visible in code | **PUBLIC_BUT_LEAKS_DATA** | ⚠️ No filter on whether group is private. Could expose private group members to anon. Needs privacy check. |

### JOBS (4 functions)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 12 | `get_job_details` | `p_id uuid` | Job detail | Public job board | `jobs`, `companies`, `job_applications` | No | Job title, company, description, salary range, location | No | Admin/owner OR `is_active=true` AND `is_approved=true` AND deadline not expired | **SAFE_PUBLIC_READ** | ✅ Properly filters to approved/active jobs. Admin/owner can see all. |
| 13 | `get_jobs_feed` | `p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text` | Job list | Public job board | `jobs`, `companies`, `job_applications`, `job_bookmarks` | No | Same as above | No | Admin/owner OR `is_approved=true` AND `is_active=true` | **SAFE_PUBLIC_READ** | ✅ Proper filters. |
| 14 | `get_jobs_public_v5` | `p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text, p_job_type text, p_experience_level text, p_location text, p_industry text, p_salary_min integer, p_salary_max integer, p_posted_since_days integer` | Job search | Public job board | `jobs` | No | Same as above | No | `is_active=TRUE` AND `is_approved=TRUE` AND date/deadline filters | **SAFE_PUBLIC_READ** | ✅ Only returns approved active jobs. No PII. |
| 15 | `search_jobs_with_education` | `p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_job_type text, p_experience_level text, p_salary_min bigint, p_salary_max bigint, p_posted_since_days integer, p_match_my_education boolean` | Job search | Public job board | `jobs`, `companies` | No | Same as above | No | `is_active=TRUE` AND `is_approved=TRUE` AND `is_rejected<>TRUE` | **SAFE_PUBLIC_READ** | ✅ Proper filters. |
| 16 | `search_jobs_with_education` | `p_filters jsonb` | Job search | Public job board | `jobs` | No | Same as above | No | Same as above | **SAFE_PUBLIC_READ** | ✅ Same filters via JSONB parameter. |
| 17 | `search_jobs_with_education` | `()` | Job search | Public job board | `jobs` | No | Same as above | No | Same as above | **SAFE_PUBLIC_READ** | ✅ Same filters. |

### AVATARS (2 functions)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 18 | `get_signed_avatar_url` | `p_user_id uuid` | Avatar | Public avatar access | `profiles` | No | Avatar image URL only | No | `can_view_profile_avatar(p_user_id)` | **SAFE_PUBLIC_READ** | ✅ Delegates to `can_view_profile_avatar()` for privacy check. |
| 19 | `get_signed_avatar_urls` | `p_user_ids uuid[]` | Avatar | Public avatar access | `profiles` | No | Avatar image URL only | No | `can_view_profile_avatar(p.id)` | **SAFE_PUBLIC_READ** | ✅ Same privacy check per user. |

### STATS (1 function)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 20 | `get_total_alumni` | `include_nonpublic boolean` | Stats | Public platform stats | `profiles` | No | Count only | No | `is_approved=true` AND `role in ('alumni')` AND `is_public=true` (unless admin) | **SAFE_PUBLIC_READ** | ✅ Only returns count. No PII. |

### AUTH FLOWS (3 functions)

| # | Function | Signature | Category | Why Public? | Reads | Writes | Exposes PII? | Uses RLS? | Internal Filter? | Safe for Anon? | Required Fix |
|---|----------|-----------|----------|-------------|-------|--------|--------------|-----------|------------------|----------------|--------------|
| 21 | `get_security_question_for_email` | `p_email text, p_ip_address text` | Auth flow | Password reset | `profiles`, `auth.users`, `security_questions`, `password_reset_tokens` | No (reads only) | Security question text | No | Email validation + `_check_sq_rate_limit()` + `_record_sq_attempt()` + `pg_sleep()` for timing attack prevention | **SAFE_PUBLIC_AUTH_FLOW_WITH_RATE_LIMIT** | ✅ Has rate limiting (`_check_sq_rate_limit`), timing attack prevention (`pg_sleep(0.1 + random()*0.2)`), and returns generic message when user not found. However, email enumeration is still possible via the `has_question` boolean. |
| 22 | `registration_check_identity` | `p_email text, p_phone text` | Auth flow | Registration validation | `profiles` | No | Email taken status, phone taken status | No | Checks `deleted_at IS NULL` profiles | **PUBLIC_BUT_NEEDS_RATE_LIMIT** | ⚠️ **Email enumeration risk**. Returns `email_taken: true/false` directly. No rate limiting. Could be abused for account enumeration. No IP logging. |
| 23 | `reset_password_with_security_token` | `p_token text, p_new_password text` | Auth flow | Password reset | `password_reset_tokens`, `profiles` | Yes (updates `password_reset_tokens.used_at`, inserts `activity_events`) | None | No | Token hash check (`sha256`), expiry check (`expires_at > now()`), `used_at IS NULL` check, caller verification (`auth.uid() == profile_id`) | **SAFE_PUBLIC_AUTH_FLOW_WITH_RATE_LIMIT** | ✅ Proper token validation. Expiry check. Caller verification. Token reuse prevention (`used_at`). Note: does NOT actually reset password (delegates to Auth API). |

---

## CLASSIFICATION SUMMARY

| Classification | Functions |
|----------------|-----------|
| **SAFE_PUBLIC_READ** (14) | `get_directory_profile`, `get_directory_profiles()` (admin-filtered), `get_directory_profiles_search`, `get_directory_profiles_secure` (both), `get_directory_role_counts`, `get_group_details_secure`, `get_job_details`, `get_jobs_feed`, `get_jobs_public_v5`, `search_jobs_with_education` (3), `get_signed_avatar_url`, `get_signed_avatar_urls`, `get_total_alumni` |
| **SAFE_PUBLIC_AUTH_FLOW_WITH_RATE_LIMIT** (2) | `get_security_question_for_email`, `reset_password_with_security_token` |
| **PUBLIC_BUT_NEEDS_RATE_LIMIT** (1) | `registration_check_identity` |
| **PUBLIC_BUT_LEAKS_DATA** (2) | `get_directory_cards` (connection_status meaningless for anon), `get_directory_profiles(p_limit, p_offset)` (missing approval/deleted filters) |
| **SHOULD_NOT_BE_PUBLIC** (2) | `get_group_poll_option_counts` (requires auth), `list_group_members` (no privacy filter) |

---

## CRITICAL FINDINGS

### Finding 1: `get_directory_profiles(p_limit, p_offset)` — Missing Filters (MEDIUM)

**Issue:** The `get_directory_profiles(p_limit, p_offset)` overload only blocks employers:
```sql
WHERE (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
```
It does NOT filter by:
- `is_deleted = false`
- `is_active = true`
- `approval_status = 'approved'`
- `show_in_directory = true`

**Risk:** Anon users can view rejected, deleted, inactive, or hidden profiles.

**Fix:** Add the same filters as the no-args overload:
```sql
AND is_deleted = false
AND is_active = true
AND approval_status = 'approved'
AND show_in_directory = true
```

### Finding 2: `registration_check_identity` — Email Enumeration (MEDIUM)

**Issue:** Returns `email_taken: true/false` directly with no rate limiting or IP logging.

**Risk:** Account enumeration attack. Attacker can determine if an email is registered.

**Fix:** Add rate limiting per IP address. Consider returning ambiguous response.

### Finding 3: `list_group_members` — No Privacy Filter (MEDIUM)

**Issue:** No check for whether the group is private before listing members.

**Risk:** Private group member names/roles exposed to anon.

**Fix:** Add check: `IF group_is_private AND NOT is_member THEN RETURN;`

### Finding 4: `get_group_poll_option_counts` — Requires Auth but Public (LOW)

**Issue:** Function has `IF auth.uid() IS NULL THEN RAISE EXCEPTION` but is still exposed to anon.

**Fix:** Remove anon access. Function already rejects anon calls.

---

## RECOMMENDATIONS

| Priority | Fix | Function(s) |
|----------|-----|-------------|
| P0 | Add approval/deleted filters | `get_directory_profiles(p_limit, p_offset)` |
| P0 | Add rate limiting | `registration_check_identity` |
| P0 | Add privacy filter | `list_group_members` |
| P0 | Revoke anon access | `get_group_poll_option_counts` |
| P1 | Review `get_directory_cards` connection_status | `get_directory_cards` |

---

**Status:** AUDIT COMPLETE — 4 functions require fixes, 14 are safe, 2 auth flow functions have adequate protections but could be hardened, 2 are safe with minor data leakage concerns.
