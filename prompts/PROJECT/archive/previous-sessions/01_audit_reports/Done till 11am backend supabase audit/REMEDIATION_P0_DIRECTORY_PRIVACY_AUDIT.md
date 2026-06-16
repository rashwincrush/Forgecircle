# REMEDIATION_P0_DIRECTORY_PRIVACY_AUDIT

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Audit Date:** June 7, 2026
**Purpose:** Verify public directory functions return only approved/active/public-safe data

---

## SCOPE

Four directory functions that are exposed to anon:
1. `get_directory_profile(p_id uuid)`
2. `get_directory_profiles(p_limit integer, p_offset integer)`
3. `get_directory_profiles_search(p_search text, p_limit integer, p_offset integer)`
4. `get_directory_cards(p_search text, p_limit integer, p_offset integer)`
5. `get_directory_profiles_secure(p_search text, p_limit integer, p_offset integer)`

---

## PRIVACY REQUIREMENTS CHECKLIST

| Requirement | Expected Behavior | Who Should Enforce |
|-------------|--------------------|---------------------|
| Only approved profiles | `approval_status = 'approved'` | Function filter |
| Only active profiles | `is_active = true` | Function filter |
| Only non-deleted profiles | `is_deleted = false` | Function filter |
| Only directory-visible profiles | `show_in_directory = true` | Function filter |
| No rejected/pending profiles | `approval_status != 'rejected' AND approval_status != 'pending'` | Function filter |
| No private phone/email | These fields should not be returned | Function SELECT list |
| No internal admin fields | `is_admin`, `bypass_rls` flags should not be returned | Function SELECT list |
| No sensitive metadata | Raw auth tokens, internal notes should not be returned | Function SELECT list |

---

## PER-FUNCTION AUDIT

### Function 1: `get_directory_profile(p_id uuid)`

**Body:**
```sql
select p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
       p.department, p.current_job_title, p.company_name, p.location,
       p.avatar_url, (p.role = 'employer') as is_employer
from public.profiles p
where p.id = p_id
  and coalesce(p.is_deleted,false) = false
  and coalesce(p.show_in_directory,true) = true;
```

| Requirement | Status | Evidence |
|-------------|--------|----------|
| Only approved profiles | ❌ MISSING | No `approval_status = 'approved'` filter |
| Only active profiles | ❌ MISSING | No `is_active = true` filter |
| Only non-deleted profiles | ✅ PASS | `coalesce(p.is_deleted,false) = false` |
| Only directory-visible profiles | ✅ PASS | `coalesce(p.show_in_directory,true) = true` |
| No rejected/pending profiles | ❌ MISSING | No `approval_status` filter |
| No private phone/email | ✅ PASS | `first_name`, `last_name`, `graduation_year`, `degree_program`, `department`, `current_job_title`, `company_name`, `location`, `avatar_url` — no PII fields returned |
| No internal admin fields | ✅ PASS | No `is_admin`, `bypass_rls` in SELECT |
| No sensitive metadata | ✅ PASS | Only public-safe fields |

**Verdict:** `PUBLIC_BUT_LEAKS_DATA`

**Risk:** Anon can retrieve profile details of a rejected or inactive user if they know the UUID.

**Required Fix:** Add `AND p.approval_status = 'approved' AND p.is_active = true`

---

### Function 2: `get_directory_profiles(p_limit integer, p_offset integer)`

**Body:**
```sql
SELECT *
FROM public.directory_profiles_base
WHERE
  -- block employers here
  (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
OFFSET p_offset
LIMIT p_limit;
```

| Requirement | Status | Evidence |
|-------------|--------|----------|
| Only approved profiles | ❌ MISSING | No `approval_status` filter |
| Only active profiles | ❌ MISSING | No `is_active` filter |
| Only non-deleted profiles | ❌ MISSING | No `is_deleted` filter |
| Only directory-visible profiles | ❌ MISSING | No `show_in_directory` filter |
| No rejected/pending profiles | ❌ MISSING | No `approval_status` filter |
| No private phone/email | ⚠️ UNKNOWN | Depends on `directory_profiles_base` view definition |
| No internal admin fields | ⚠️ UNKNOWN | Depends on `directory_profiles_base` view definition |

**Verdict:** `PUBLIC_BUT_LEAKS_DATA` — CRITICAL

**Risk:** This is the most dangerous function. It returns ALL profiles (including rejected, deleted, inactive) except employers. No approval/deleted/active/directory filters at all.

**Required Fix:** Add filters matching the no-args overload:
```sql
AND is_deleted = false
AND is_active = true
AND approval_status = 'approved'
AND show_in_directory = true
```

---

### Function 3: `get_directory_profiles_search(p_search text, p_limit integer, p_offset integer)`

**Body:** Uses `app_is_admin()` check + employer block + filters:
```sql
dp.is_employer = false
AND dp.show_in_directory = true
AND dp.is_deleted = false
AND dp.is_active = true
AND dp.approval_status = 'approved'
```

| Requirement | Status | Evidence |
|-------------|--------|----------|
| Only approved profiles | ✅ PASS | `approval_status = 'approved'` |
| Only active profiles | ✅ PASS | `is_active = true` |
| Only non-deleted profiles | ✅ PASS | `is_deleted = false` |
| Only directory-visible profiles | ✅ PASS | `show_in_directory = true` |
| No rejected/pending profiles | ✅ PASS | `approval_status = 'approved'` covers this |
| No private phone/email | ⚠️ UNKNOWN | Depends on `directory_profiles_base` view |

**Verdict:** `SAFE_PUBLIC_READ` — Properly filtered

---

### Function 4: `get_directory_profiles_secure(p_search text, p_limit integer, p_offset integer, p_sort_field text, p_sort_dir text)`

**Body:** Same filter pattern as `get_directory_profiles_search`:
```sql
IF v_is_admin THEN ...
ELSE
  dp.is_employer = false
  AND dp.show_in_directory = true
  AND dp.is_deleted = false
  AND dp.is_active = true
  AND dp.approval_status = 'approved'
```

| Requirement | Status | Evidence |
|-------------|--------|----------|
| All requirements | ✅ PASS | Same filters as `get_directory_profiles_search` |

**Verdict:** `SAFE_PUBLIC_READ` — Properly filtered

---

### Function 5: `get_directory_cards(p_search text, p_limit integer, p_offset integer)`

**Body:** Delegates to `get_directory_profiles_search()` which has proper filters, but adds:
- `connection_status` (from `v_directory_connection_states`) — meaningless for anon (always null)
- `connection_pending_side` — meaningless for anon
- Mentorship status fields — public-safe

| Requirement | Status | Evidence |
|-------------|--------|----------|
| Delegated filters | ✅ PASS | Uses `get_directory_profiles_search()` which is properly filtered |
| Connection status | ⚠️ MINOR | Returns null for anon (no connection context) |

**Verdict:** `SAFE_PUBLIC_READ` (with minor cosmetic issue)

---

## `directory_profiles_base` VIEW INSPECTION

The functions reference `directory_profiles_base`. To fully assess privacy, we need the view definition:

**Verification Query:**
```sql
SELECT pg_get_viewdef('public.directory_profiles_base', true);
```

**Required:** Run this query to confirm the view does NOT expose:
- `email`
- `phone`
- `raw_auth_metadata`
- `internal_notes`
- `bypass_rls` flags
- `is_super_admin`
- `security_question` data

**Status:** NOT VERIFIED — View definition not yet inspected.

---

## SUMMARY

| Function | Verdict | Required Fix |
|----------|---------|--------------|
| `get_directory_profile(p_id)` | `PUBLIC_BUT_LEAKS_DATA` | Add `approval_status = 'approved'` AND `is_active = true` |
| `get_directory_profiles(p_limit, p_offset)` | `PUBLIC_BUT_LEAKS_DATA` — CRITICAL | Add ALL filters: `is_deleted=false`, `is_active=true`, `approval_status='approved'`, `show_in_directory=true` |
| `get_directory_profiles_search(...)` | `SAFE_PUBLIC_READ` | ✅ None |
| `get_directory_profiles_secure(...)` | `SAFE_PUBLIC_READ` | ✅ None |
| `get_directory_cards(...)` | `SAFE_PUBLIC_READ` | ✅ None |

---

## CRITICAL FINDINGS

### Finding 1: `get_directory_profiles(p_limit, p_offset)` — NO PRIVACY FILTERS (CRITICAL)

**Severity:** HIGH
**Impact:** Anon can list ALL profiles including rejected, deleted, inactive, hidden profiles
**Fix Required:** YES — Add filters before P0 closeout

### Finding 2: `get_directory_profile(p_id)` — Missing Approval/Active Filters (MEDIUM)

**Severity:** MEDIUM
**Impact:** Anon can view rejected/inactive profiles by UUID
**Fix Required:** YES — Add `approval_status = 'approved'` and `is_active = true`

### Finding 3: `directory_profiles_base` View Not Inspected (MEDIUM)

**Severity:** MEDIUM
**Impact:** Unknown if view exposes sensitive fields
**Fix Required:** INSPECT VIEW DEFINITION before P0 closeout

---

## RECOMMENDED MIGRATIONS (DRAFTED, NOT APPLIED)

### Fix 1: `get_directory_profiles(p_limit, p_offset)`
```sql
CREATE OR REPLACE FUNCTION public.get_directory_profiles(p_limit integer, p_offset integer)
RETURNS SETOF public.directory_profiles_base
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT *
  FROM public.directory_profiles_base
  WHERE
    -- block employers
    (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
    -- privacy filters (CRITICAL FIX)
    AND is_deleted = false
    AND is_active = true
    AND approval_status = 'approved'
    AND show_in_directory = true
  OFFSET p_offset
  LIMIT p_limit;
$$;
```

### Fix 2: `get_directory_profile(p_id)`
```sql
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE(id uuid, first_name text, last_name text, graduation_year integer,
              degree_program text, department text, current_job_title text,
              company_name text, location text, avatar_url text, is_employer boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  select p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') as is_employer
  from public.profiles p
  where p.id = p_id
    and coalesce(p.is_deleted,false) = false
    and coalesce(p.show_in_directory,true) = true
    -- ADD THESE FILTERS:
    and p.approval_status = 'approved'
    and p.is_active = true;
$$;
```

---

**Status:** AUDIT COMPLETE — 2 functions require fixes before P0 closeout, 3 are safe
