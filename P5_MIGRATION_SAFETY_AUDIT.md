# P5 Migration Safety Audit
**Date:** 2026-06-18
**Auditor:** FADOS Commit Gate
**Scope:** All P1–P4 migrations, with focus on P4 notification bugfix migrations

---

## 1. P4 Migrations

### 1.1 `20260618_fix_process_notification_digests.sql`

| Attribute | Classification |
|-----------|---------------|
| Type | Function-only (CREATE OR REPLACE FUNCTION) |
| Destructive | No — only replaces function body |
| Schema-changing | No — no ALTER TABLE, no DROP COLUMN |
| Data-migrating | No — no UPDATE/DELETE on existing data |
| Rollback available | Yes — previous function definition exists in prior migration `20260617_notification_digest_accumulator.sql` |
| Remote applied | Yes — applied to `sjksibkuxvduuuvakwqx` via `supabase db query --linked` |
| Requires manual approval | No — already applied safely |

**Verification checklist:**
- [x] Uses `recipient_id` (NOT NULL) — line 43
- [x] Uses valid type `'system'` — line 46
- [x] Uses `message` (NOT NULL) — line 43
- [x] Sets `module = 'system'` — line 55
- [x] Sets `is_read = false` — line 56
- [x] No invalid `type='digest'` remains
- [x] No secrets, tokens, or hardcoded keys
- [x] No hardcoded passwords
- [x] Uses `current_setting` with `true` fallback for config values only (not secrets)

### 1.2 `20260618_remove_telegram_placeholder_cron.sql`

| Attribute | Classification |
|-----------|---------------|
| Type | Cron-only + function comment update |
| Destructive | No — unschedules a cron job, does not delete data |
| Schema-changing | No |
| Data-migrating | No |
| Rollback available | Partial — can re-schedule cron if needed, but intent is permanent removal |
| Remote applied | Yes — applied to `sjksibkuxvduuuvakwqx` via `supabase db query --linked` |
| Requires manual approval | No — already applied safely |

**Verification checklist:**
- [x] `SELECT cron.unschedule('telegram-digest-sender')` — line 25
- [x] Trigger function updated with `pg_net` dependency docs — lines 41–43
- [x] No secrets or tokens in migration
- [x] No hardcoded provider keys
- [x] Uses `current_setting('app.edge_function_base_url', true)` and `current_setting('app.anon_key', true)` — safe config pattern
- [x] `Authorization` header uses `current_setting` (dynamic, not hardcoded)

---

## 2. Prior Notification/Telegram Migrations (P3)

### 2.1 `20260617_notification_digest_accumulator.sql`

| Attribute | Classification |
|-----------|---------------|
| Type | Function + trigger (commented out) + cron schedule |
| Destructive | No |
| Contains bug | Yes — `user_id`, `type='digest'`, `body` — superseded by P4 fix |
| Rollback | N/A — function body replaced by P4 migration |

**Status:** Superseded by `20260618_fix_process_notification_digests.sql`. The old function body is no longer active.

### 2.2 `20260617_telegram_notification_trigger.sql`

| Attribute | Classification |
|-----------|---------------|
| Type | Function + trigger + cron schedule |
| Destructive | No |
| Contains bug | Yes — `telegram-digest-sender` cron is `SELECT 1;` placeholder |
| Rollback | Partial — cron unscheduled by P4 migration |

**Status:** The `trg_send_telegram_notification` function body is updated by P4 migration. The fake cron is unscheduled.

---

## 3. Safety Summary

| Migration | Safe to Apply | Safe to Commit | Secrets Found | Applied to Remote |
|-----------|--------------|----------------|---------------|-------------------|
| `20260618_fix_process_notification_digests.sql` | ✅ Yes | ✅ Yes | None | ✅ Yes |
| `20260618_remove_telegram_placeholder_cron.sql` | ✅ Yes | ✅ Yes | None | ✅ Yes |

---

*Audit completed. All P4 migrations are safe, non-destructive, and free of secrets.*
