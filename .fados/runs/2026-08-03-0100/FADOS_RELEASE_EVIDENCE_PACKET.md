# FADOS Release Evidence Packet — Profiles 406 Error Discovery

## Session: 2026-08-03 0100
## Epic: FSRD Story 1 — Profiles 406 Error Investigation
## Status: DISCOVERY COMPLETE (no code changes — user selected Discovery only)

---

## Problem

The platform dashboard for `platform-admin-pure` user produces 4× GET /rest/v1/profiles → 406 errors. The page renders correctly with 0 JS exceptions, so this is non-blocking but indicates a missing schema issue.

## Root Cause

The frontend has a WhatsApp notification feature that queries two columns that **do not exist** in the `profiles` table:

1. `whatsapp_phone` (text) — WhatsApp phone number in E.164 format
2. `whatsapp_connected_at` (timestamptz) — when the user connected WhatsApp

### Verification
- SQL query: `SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'profiles' AND column_name IN ('whatsapp_phone', 'whatsapp_connected_at')` → **0 rows returned**
- Frontend code references these columns in 3 files (16 matches total)

## Affected Files

| File | Lines | Usage |
|---|---|---|
| `NotificationSettings.jsx` | 168, 174-175, 623-624, 643-644 | `.select('whatsapp_phone,whatsapp_connected_at')` + read/write |
| `Profile.js` | 519, 526-527, 1824-1825, 2012-2013 | Read/write whatsapp connection status |
| `profileFields.js` | 48-49 | Listed as ADMIN_ONLY_PROFILE_FIELDS |

## Recommended Fix (Not Applied)

Add the two columns to the `profiles` table via migration:

```sql
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS whatsapp_phone text,
  ADD COLUMN IF NOT EXISTS whatsapp_connected_at timestamptz;
```

Both columns are nullable (users don't have WhatsApp connected by default). The frontend already handles null values gracefully (lines 174-175: `!!profileData.whatsapp_phone` and `profileData.whatsapp_phone || ''`).

## DB Health Check Status

All 23/23 checks PASS — including the 3 previously failing checks from Story 5:
- `auth_rls_initplan`: 0 (PASS)
- `legacy_profile_authz_columns`: 0 (PASS)
- `tenant_root_nullable_tenant_id`: 0 (PASS)

## FSRD Remaining Conditions Status

| Story | Status |
|---|---|
| Story 1: Profiles 406 errors | DISCOVERY COMPLETE — fix identified, not applied |
| Story 2: implementation_officer login | RESOLVED (previous session) |
| Story 3: Dedicated test accounts | RESOLVED (previous session) |
| Story 4: platform_support enum | RESOLVED (previous session) |
| Story 5: DB health check failures | RESOLVED (all 23/23 PASS) |

## Verdict: PENDING USER APPROVAL

The fix is a simple 2-column migration. Awaiting user approval to apply.
