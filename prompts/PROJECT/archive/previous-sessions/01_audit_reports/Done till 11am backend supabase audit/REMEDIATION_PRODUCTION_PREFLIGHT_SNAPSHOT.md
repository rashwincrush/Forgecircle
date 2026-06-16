# REMEDIATION_PRODUCTION_PREFLIGHT_SNAPSHOT

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Snapshot Time:** Before any P0 remediation migrations

---

## GLOBAL COUNT

| Metric | Before Value | Source |
|--------|-------------|--------|
| Total SECURITY DEFINER functions in public schema | 512 | `SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true` |
| Anon-executable SECURITY DEFINER functions | **503** | `SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true AND has_function_privilege('anon', p.oid, 'EXECUTE')` |
| Functions with PUBLIC execute (`=X/postgres`) | 512 | `SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true AND p.proacl::text LIKE '%=X/%'` |

---

## SEC-002 AFFECTED FUNCTIONS (Before)

| Function | Overload | proconfig (search_path) | proacl | anon_can_execute | auth_can_execute |
|----------|----------|------------------------|--------|-----------------|-----------------|
| `create_e2e_test_users` | `()` | **NULL** (mutable) | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `create_e2e_test_users` | `(p_count integer)` | `["search_path=public, pg_temp"]` | `{=X/postgres,postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `create_e2e_test_profiles` | `()` | **NULL** (mutable) | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `create_e2e_test_profiles` | `(p_count integer)` | `["search_path=public, pg_temp"]` | `{=X/postgres,postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `admin_update_profile_approval_temp` | `(p_profile_id uuid, p_decision text, p_notes text)` | **NULL** (mutable) | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `admin_update_profile_approval_temp` | `(p_user_id uuid, p_status text, p_admin_id uuid)` | `["search_path=public, pg_temp"]` | `{=X/postgres,postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |
| `admin_delete_group_post` | `(p_post_id uuid, p_admin_id uuid)` | `["search_path=public, pg_temp"]` | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | true | true |

---

## BATCH 1B ADMIN FUNCTIONS (Before)

All 38 Batch 1B admin functions have:
- `=X/postgres` (PUBLIC execute) — any role can execute
- Explicit `anon=X/postgres` on most functions
- Explicit `authenticated=X/postgres` on all functions
- `has_function_privilege('anon', oid, 'EXECUTE') = true`

---

## SNAPSHOT QUERIES (For Reproduction)

```sql
-- Total anon-executable SECURITY DEFINER
SELECT COUNT(*) FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prosecdef = true
  AND has_function_privilege('anon', p.oid, 'EXECUTE');

-- SEC-002 affected functions
SELECT p.proname, pg_get_function_identity_arguments(p.oid) as args,
       p.proconfig, p.proacl
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('create_e2e_test_users','create_e2e_test_profiles','admin_update_profile_approval_temp')
ORDER BY p.proname, args;

-- Batch 1B admin functions
SELECT p.proname, pg_get_function_identity_arguments(p.oid) as args,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as auth_can
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname LIKE 'admin_%'
ORDER BY p.proname, args;
```

---

**Status:** PRE-SNAPSHOT CAPTURED — READY TO APPLY STEP 1 (SEC-002)
