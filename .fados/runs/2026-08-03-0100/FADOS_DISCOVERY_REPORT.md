# FADOS Discovery Report — Fix profiles 406 errors (whatsapp columns)

## Target
Fix 406 HTTP errors from frontend queries on non-existent `whatsapp_phone` and `whatsapp_connected_at` columns.

## Root Cause
The frontend has a WhatsApp notification feature (NotificationSettings.jsx, Profile.js) that queries `profiles.whatsapp_phone` and `profiles.whatsapp_connected_at`. These columns were never created in the database, causing PostgREST to return 406 Not Acceptable errors.

## Affected Files
1. `apps/web/src/pages/Settings/NotificationSettings.jsx` (line 168) — `.select('whatsapp_phone,whatsapp_connected_at')`
2. `apps/web/src/components/Auth/Profile.js` (lines 519-527, 1824-1825, 2012-2013) — reads/writes
3. `apps/web/src/lib/profileFields.js` (lines 48-49) — listed as ADMIN_ONLY fields

## Fix
Add the two columns to the `profiles` table:
- `whatsapp_phone text` — the WhatsApp phone number (E.164 format)
- `whatsapp_connected_at timestamptz` — when the user connected WhatsApp

Both columns are nullable (users don't have WhatsApp connected by default).

## Risk Assessment
- **P0:** None
- **P1:** None (additive columns, no data loss)
- **P2:** None (frontend already expects these columns)
- **P3:** None

## DB Health Check Status
All 23/23 checks PASS. Adding nullable columns to profiles won't affect any health check.
