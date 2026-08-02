# FADOS Release Evidence Packet — FSRD Story 1: Profiles 406 Fix

## Session: 2026-08-03 0200
## Epic: FSRD Story 1 — Fix profiles 406 errors
## Status: COMPLETE

---

## Problem

The platform dashboard produced 4× GET /rest/v1/profiles → 406 errors because the frontend WhatsApp notification feature queries `whatsapp_phone` and `whatsapp_connected_at` columns that didn't exist in the `profiles` table.

## Fix Applied

Added two nullable columns to `public.profiles`:
- `whatsapp_phone text` — WhatsApp phone number in E.164 format
- `whatsapp_connected_at timestamptz` — timestamp when user connected WhatsApp

Migration: `20260803_020000_add_whatsapp_columns_to_profiles.sql` (applied via MCP, archived)

## Verification Results

| Check | Result |
|---|---|
| Platform-admin inspector | PASS (0 JS exceptions, **0 profiles 406 errors**) |
| Admin inspector | PASS (0 JS exceptions, 37 sidebar items, **0 profiles 406 errors**) |
| DB health check (3 key checks) | 3/3 PASS (no regressions) |
| Column verification | Both columns exist, nullable, correct types |

### Before vs After (HTTP errors)

| Error | Before | After |
|---|---|---|
| GET /rest/v1/profiles → 406 | 4 occurrences | **0 occurrences** |
| get_tenant_available_locales → 401 | 1 (pre-existing) | 1 (pre-existing) |
| check_account_lockout → 401 | 1 (pre-existing) | 1 (pre-existing) |
| failed_login_attempts → 400 | 1 (pre-existing) | 1 (pre-existing) |

## Commits

| Commit | Description |
|---|---|
| `ba1e68f7` | fix(db): add whatsapp_phone + whatsapp_connected_at columns to profiles |

## Verdict: GO

The 406 errors are resolved. The WhatsApp notification feature now has the database columns it expects.
