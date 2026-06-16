# REMEDIATION_SEC002_CONTRADICTION_RECONCILIATION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026

---

## METHODOLOGY

**Query:** `pg_get_functiondef()` for all 3 functions + `proconfig` inspection
**Purpose:** Reconcile why Security Advisor still flags functions claimed as fixed by previous migrations

---

## FUNCTION ANALYSIS

### Function 1: `create_e2e_test_users()`

| Property | Value |
|----------|-------|
| **Signature** | `create_e2e_test_users()` |
| **Current search_path** | **NULL** (no `proconfig` set) |
| **Advisor Still Flags?** | **YES** |
| **Migration Claimed Fixed?** | YES — in `20260603_harden_search_path_functions.sql` |
| **Actual Status** | **NOT FIXED** — `proconfig` is null, meaning no `search_path` is set |
| **Required Fix** | Add `SET search_path TO 'public', 'pg_temp'` to function definition |

**Evidence:**
```json
{
  "proname": "create_e2e_test_users",
  "args": "",
  "prosecdef": true,
  "proconfig": null,  // <-- NULL means no search_path set
  "function_def": "CREATE OR REPLACE FUNCTION public.create_e2e_test_users()..."
}
```

**Root Cause:** The migration `20260603_harden_search_path_functions.sql` did NOT include `create_e2e_test_users` in its fix list. This function was missed.

---

### Function 2: `create_e2e_test_profiles()` (overload 1)

| Property | Value |
|----------|-------|
| **Signature** | `create_e2e_test_profiles()` (no arguments) |
| **Current search_path** | **NULL** (no `proconfig` set) |
| **Advisor Still Flags?** | **YES** |
| **Migration Claimed Fixed?** | YES — in `20260603_harden_search_path_functions.sql` |
| **Actual Status** | **NOT FIXED** — `proconfig` is null |
| **Required Fix** | Add `SET search_path TO 'public', 'pg_temp'` to function definition |

**Evidence:**
```json
{
  "proname": "create_e2e_test_profiles",
  "args": "",
  "prosecdef": true,
  "proconfig": null,  // <-- NULL means no search_path set
  "function_def": "CREATE OR REPLACE FUNCTION public.create_e2e_test_profiles()..."
}
```

**Root Cause:** The migration `20260603_harden_search_path_functions.sql` did NOT include the no-argument overload of `create_e2e_test_profiles`. This overload was missed.

---

### Function 3: `create_e2e_test_profiles(p_count integer)` (overload 2)

| Property | Value |
|----------|-------|
| **Signature** | `create_e2e_test_profiles(p_count integer)` |
| **Current search_path** | **`["search_path=public, pg_temp"]`** |
| **Advisor Still Flags?** | **NO** (not flagged for this overload) |
| **Migration Claimed Fixed?** | YES |
| **Actual Status** | **FIXED** |
| **Required Fix** | None |

**Evidence:**
```json
{
  "proname": "create_e2e_test_profiles",
  "args": "p_count integer",
  "prosecdef": true,
  "proconfig": ["search_path=public, pg_temp"],  // <-- Hardened
  "function_def": "CREATE OR REPLACE FUNCTION public.create_e2e_test_profiles(p_count integer)..."
}
```

---

### Function 4: `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)` (overload 1)

| Property | Value |
|----------|-------|
| **Signature** | `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)` |
| **Current search_path** | **NULL** (no `proconfig` set) |
| **Advisor Still Flags?** | **YES** |
| **Migration Claimed Fixed?** | YES — in `20260603_harden_search_path_functions.sql` |
| **Actual Status** | **NOT FIXED** — `proconfig` is null |
| **Required Fix** | Add `SET search_path TO 'public', 'pg_temp'` to function definition |

**Evidence:**
```json
{
  "proname": "admin_update_profile_approval_temp",
  "args": "p_profile_id uuid, p_decision text, p_notes text",
  "prosecdef": true,
  "proconfig": null,  // <-- NULL means no search_path set
  "function_def": "CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)..."
}
```

**Root Cause:** The migration did NOT include this overload. Only the `(p_user_id uuid, p_status text, p_admin_id uuid)` overload was hardened.

---

### Function 5: `admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)` (overload 2)

| Property | Value |
|----------|-------|
| **Signature** | `admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)` |
| **Current search_path** | **`["search_path=public, pg_temp"]`** |
| **Advisor Still Flags?** | **NO** (not flagged for this overload) |
| **Migration Claimed Fixed?** | YES |
| **Actual Status** | **FIXED** |
| **Required Fix** | None |

**Evidence:**
```json
{
  "proname": "admin_update_profile_approval_temp",
  "args": "p_user_id uuid, p_status text, p_admin_id uuid",
  "prosecdef": true,
  "proconfig": ["search_path=public, pg_temp"],  // <-- Hardened
  "function_def": "CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)..."
}
```

---

## CONTRADICTION EXPLANATION

**Why the contradiction exists:**

1. **Previous migrations only hardened SOME overloads, not ALL.**
   - `create_e2e_test_profiles(p_count integer)` was hardened
   - `create_e2e_test_profiles()` (no args) was **NOT** hardened
   - `admin_update_profile_approval_temp(p_user_id, p_status, p_admin_id)` was hardened
   - `admin_update_profile_approval_temp(p_profile_id, p_decision, p_notes)` was **NOT** hardened

2. **The Security Advisor correctly flags ALL overloads with mutable search_path.**
   - The advisor inspects each function OID independently
   - It doesn't know that "one overload was fixed, but another wasn't"
   - It correctly reports: "Function X has mutable search_path"

3. **My earlier verification document was incorrect.**
   - I claimed SEC-002 was "verified fixed" based on migration file review
   - I did not verify that ALL overloads of each function were fixed
   - I did not run `SELECT proconfig FROM pg_proc WHERE proname IN (...)` to verify

---

## ROOT CAUSE

**The migrations were incomplete.** They only targeted specific function signatures, missing overloads with different argument patterns.

**Verification gap:** I reviewed migration files but did not query the actual database state to confirm all overloads were hardened.

---

## CORRECTIVE ACTION REQUIRED

### Option A: Create SEC-002 Corrective Migration (RECOMMENDED)

Create a new migration that hardens the remaining overloads:

```sql
-- ============================================================================
-- SECURITY FIX: SEC-002 Corrective Migration
-- Description: Harden search_path on functions missed by previous migrations
-- ============================================================================

-- Fix 1: create_e2e_test_users (no args)
ALTER FUNCTION public.create_e2e_test_users() SET search_path = 'public', 'pg_temp';

-- Fix 2: create_e2e_test_profiles (no args)
ALTER FUNCTION public.create_e2e_test_profiles() SET search_path = 'public', 'pg_temp';

-- Fix 3: admin_update_profile_approval_temp (p_profile_id overload)
ALTER FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) SET search_path = 'public', 'pg_temp';
```

### Option B: Re-run Comprehensive Search Path Hardening

Re-run the `20260610_harden_all_search_paths.sql` migration logic to catch any other missed overloads.

---

## ADDITIONAL CONCERN: `admin_update_profile_approval_temp` Overload 1

The `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)` overload has **two problems**:

1. **Mutable search_path** (SEC-002) — no `search_path` set
2. **No authorization guard** (SEC-001, Batch 1B Guard Verification) — no auth check at all

**This function should be patched for BOTH issues before any migration.**

---

## EVIDENCE

**SQL Query:**
```sql
select
  p.proname,
  pg_get_function_identity_arguments(p.oid) as args,
  p.prosecdef,
  p.proconfig,
  pg_get_functiondef(p.oid) as function_def
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in (
    'create_e2e_test_users',
    'create_e2e_test_profiles',
    'admin_update_profile_approval_temp'
  )
order by p.proname, pg_get_function_identity_arguments(p.oid);
```

**Results Summary:**

| Function | Overload | proconfig | Status |
|----------|----------|-----------|--------|
| create_e2e_test_users | () | null | **NOT FIXED** |
| create_e2e_test_profiles | () | null | **NOT FIXED** |
| create_e2e_test_profiles | (p_count integer) | ["search_path=public, pg_temp"] | FIXED |
| admin_update_profile_approval_temp | (p_profile_id uuid, p_decision text, p_notes text) | null | **NOT FIXED** |
| admin_update_profile_approval_temp | (p_user_id uuid, p_status text, p_admin_id uuid) | ["search_path=public, pg_temp"] | FIXED |

---

**Status:** CONTRADICTION EXPLAINED — Migrations were incomplete, missing overloads
**Corrective Action:** Create SEC-002 corrective migration for 3 missed overloads
**Priority:** HIGH — these functions have mutable search_path AND one has no auth guard
