# P4 Notification Bugfix — Scope Lock
**Date:** 2026-06-18
**Report ID:** P4-SCOPE-001
**Branch:** fados-role-workflow-closure-2026-06-17

---

## 1. Branch Confirmation
- **Current branch:** `fados-role-workflow-closure-2026-06-17`
- **Working tree:** Has unstaged changes from P1/P2/P3 (expected)
- **No unrelated changes will be overwritten** — only notification-related migrations and tests will be touched

## 2. Environment Confirmation
- **`.env.e2e.local`:** Gitignored (via `.env.*` pattern), already tracked in git — safe
- **`P3_FINAL_CLAIMSAFETY_VERDICT.md`:** Exists — anchor report confirmed
- **`P3_NOTIFICATION_RUNTIME_PROOF_REPORT.md`:** Exists — anchor report confirmed

## 3. Scope Boundaries

### In Scope
1. Fix `process_notification_digests` type constraint violation
2. Fix Telegram fallback placeholder cron
3. Add/update E2E tests for digest processing
4. Add/update E2E tests for Telegram fallback
5. Run full regression: unit, build, lint, notification E2E

### Out of Scope (hard exclusions)
- Tenant-system activation
- New notification channels (WhatsApp, FCM, SMS)
- Payment work
- Exposing secrets, tokens, webhook URLs, Telegram bot token, Resend key, auth headers, test passwords
- Claims that "all notifications work" without proof
- Claims that "Telegram delivery works" without proof
- Claims that "digest batching works in production" without passing tests

## 4. Files Expected to Change
- `supabase/migrations/20260617_notification_digest_accumulator.sql` — fix digest type
- `supabase/migrations/20260617_telegram_notification_trigger.sql` — fix/remove placeholder cron
- `frontend/tests/e2e/notification-runtime-proof.spec.ts` — update digest tests, add Telegram tests
- New reports: `P4_DIGEST_BUG_DISCOVERY_REPORT.md`, `P4_DIGEST_BUGFIX_REPORT.md`, `P4_TELEGRAM_FALLBACK_DISCOVERY_REPORT.md`, `P4_TELEGRAM_FALLBACK_FIX_REPORT.md`, `P4_NOTIFICATION_RUNTIME_BUGFIX_FINAL_REPORT.md`, `P4_FINAL_CLAIMSAFETY_VERDICT.md`

## 5. Risk Assessment
- **Low risk:** Only touching notification-specific migration files and test files
- **No production secrets exposed**
- **No breaking schema changes** — adding allowed type values or using existing types
- **Rollback:** If new migration fails, can revert migration file changes

---

*Scope locked. Proceeding to Phase 1 — Digest Bug Discovery.*
