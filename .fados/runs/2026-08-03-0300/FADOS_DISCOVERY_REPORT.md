# FADOS Discovery Report — Fix Pre-existing HTTP Errors (401/400)

## Target
Fix 4 pre-existing HTTP errors from inspector tests.

## Root Cause Analysis

### Error 1: `check_account_lockout → 401`
- **Caller:** `api/auth.js` line 165 (during login, pre-auth)
- **Cause:** No `anon` EXECUTE grant on the RPC
- **Security:** SECURITY DEFINER, no auth.uid() check — designed for pre-auth use
- **Fix:** Grant anon EXECUTE

### Error 2: `get_tenant_available_locales → 401`
- **Caller:** `hooks/useTenantLocales.js` line 50 (post-login)
- **Cause:** No `anon` EXECUTE — not in PostgREST schema cache
- **Security:** SECURITY DEFINER, takes p_tenant_id parameter
- **Fix:** Grant anon EXECUTE (PostgREST schema cache requirement)

### Error 3: `get_unread_notification_count → 400`
- **Caller:** `api/notifications.ts` line 340 (post-login)
- **Cause:** No `anon` EXECUTE — not in PostgREST schema cache
- **Security:** SECURITY DEFINER, uses `auth.uid()` inside — returns 0 for anon
- **Fix:** Grant anon EXECUTE (PostgREST schema cache requirement)

### Error 4: `failed_login_attempts → 400`
- **Caller:** `api/auth.js` line 174 (during login, pre-auth)
- **Cause:** Direct table query, RLS blocks anon SELECT
- **Security:** RLS enabled, anon has no SELECT
- **Fix:** This is a fallback path in Login.js (line 73 catches the error). The primary path uses `check_account_lockout` RPC. No fix needed — the error is expected and handled.

## Fix Plan
Grant `anon` EXECUTE on 3 RPCs (per AGENTS.md P22 RCA — PostgREST schema cache requirement):

```sql
GRANT EXECUTE ON FUNCTION public.check_account_lockout(text) TO anon;
GRANT EXECUTE ON FUNCTION public.get_tenant_available_locales(uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.get_unread_notification_count() TO anon;
```

Security is maintained by:
- `check_account_lockout`: No auth check needed (pre-auth lockout check, SECURITY DEFINER)
- `get_tenant_available_locales`: Takes explicit p_tenant_id parameter
- `get_unread_notification_count`: Uses `auth.uid()` inside — returns 0 for anon (no user)

## Risk Assessment
- **P0:** None — this is the exact pattern documented in AGENTS.md P22 RCA
- **P1:** None — security enforced inside function bodies
- **P2:** None — only adds grants, doesn't remove any
