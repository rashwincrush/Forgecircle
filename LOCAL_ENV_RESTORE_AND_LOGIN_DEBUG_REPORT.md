# LOCAL ENV RESTORE AND LOGIN DEBUG REPORT

**Date:** 2026-06-09
**Branch:** `rescue/clean-product-snapshot-20260609`
**Persona:** SecurityAudit + EnvRecovery + BuildGuardian + DebugDeep

---

## Problem

Login failed with:
```
POST https://your-project.supabase.co/auth/v1/token?grant_type=password net::ERR_NAME_NOT_RESOLVED
```

Root cause: `frontend/.env` contained placeholder values copied from an old source `.env` that itself had placeholder values.

---

## 1. Current Failure Confirmed

`frontend/.env` status before fix:
- `REACT_APP_SUPABASE_URL=PLACEHOLDER`
- `REACT_APP_SUPABASE_ANON_KEY=PLACEHOLDER`

---

## 2. Required Frontend Env Vars

Code references:
- `REACT_APP_SUPABASE_URL`
- `REACT_APP_SUPABASE_ANON_KEY`
- `REACT_APP_SUPABASE_KEY` (fallback in some files)
- `REACT_APP_APP_VERSION`, `REACT_APP_RELEASE_VERSION`
- `REACT_APP_SENTRY_*` variables
- `REACT_APP_GROQ_API_KEY`

---

## 3. Candidate Old Env Files Discovered

| Path | REACT_APP_SUPABASE_URL | REACT_APP_SUPABASE_ANON_KEY | REACT_APP_SUPABASE_KEY | Forbidden Keys |
|---|---|---|---|---|
| `Backup/Alumni Standalone-74727f50/frontend/.env` | **PLACEHOLDER** | EMPTY | **PLACEHOLDER** | YES |
| `Alumni Standalone/frontend/.env` | SET | EMPTY | SET | NO |
| `Alumni Standalone/frontend/.env.local` | SET | **SET** | EMPTY | NO |
| `Alumni Tenant/frontend/.env.local` | SET | EMPTY | SET | NO |
| `Don't delete AMET Supabase backup/.../frontend/.env` | SET | EMPTY | SET | NO |

---

## 4. Selected Env Source

**Source:** `/Users/ashwin/Desktop/AI Projects/Alumni Standalone/frontend/.env.local`

Reason:
- Has real (SET) `REACT_APP_SUPABASE_URL`
- Has real (SET) `REACT_APP_SUPABASE_ANON_KEY` (preferred key name used by `supabase.js`)
- No forbidden backend/admin secrets
- Belongs to the same "Alumni Standalone" product lineage

---

## 5. New Rescue `frontend/.env` Created

Keys copied (names only, values redacted):
- `REACT_APP_SUPABASE_URL`
- `REACT_APP_SUPABASE_ANON_KEY`

Supabase URL host: `sjksibkuxvduuuvakwqx.supabase.co`

Blocked keys intentionally excluded:
- `REACT_APP_GROQ_API_KEY` — requires user approval per security rules

---

## 6. Git Ignore Verification

```
$ git check-ignore -v frontend/.env
.gitignore:20:.env	frontend/.env
```

- `frontend/.env` is ignored
- No real `.env` files tracked in Git
- `REACT_APP_SUPABASE_URL=SET` (not placeholder)
- `REACT_APP_SUPABASE_ANON_KEY=SET` (not placeholder)

---

## 7. Connectivity Check

```
OK: Supabase host resolves: sjksibkuxvduuuvakwqx.supabase.co
```

---

## 8. Dev Server Restarted

```
$ cd frontend && PORT=3000 npm start
```

Status: Running on `http://localhost:3000`

---

## 9. Browser Verification Steps

1. Open `http://localhost:3000/login`
2. Open browser console (F12 / Cmd+Option+J)
3. Attempt login
4. Confirm network request is **NO LONGER** going to `https://your-project.supabase.co`
5. Confirm it goes to the real Supabase project host

Expected results:
- If credentials are wrong → `Invalid login credentials`
- If email not confirmed → confirmation-required error
- If project paused → network/project error
- `ERR_NAME_NOT_RESOLVED` for `your-project.supabase.co` must be **GONE**

---

## 10. Safe Commit

Files committed:
- `frontend/.env.example`
- `landing-page/.env.example`
- `landing-page/.gitignore`

`frontend/.env` was **NOT** committed.

---

## Next Manual Actions

1. **Test login** at `http://localhost:3000/login`
2. **If Groq functionality is needed**, provide `REACT_APP_GROQ_API_KEY` locally (do not paste in chat)
3. **Rotate Supabase keys** before public release
4. **Keep old source backup** for at least 7 days

---

**LOCAL ENV RESTORE COMPLETE. Placeholder Supabase URL removed. Awaiting login test result.**
