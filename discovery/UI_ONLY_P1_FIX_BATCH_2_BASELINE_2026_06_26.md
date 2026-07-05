# UI-Only P1 Fix Batch 2 Baseline

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2`

---

## Working Tree Status (after cleanup)

- No tracked source files modified.
- Temporary/untracked artifacts removed:
  - `frontend/ui-crawl-temp.config.ts`
  - `frontend/test-results/`
  - `frontend/playwright-report/`
  - `/tmp/pw-ui-crawl-output/`
- Tracked screenshot artifacts reverted:
  - `frontend/tests/e2e/batch-c-*.png`
- Untracked discovery reports from previous phases remain in `discovery/` and `docs/audits/`.

## Build Result

```text
CI=false react-scripts build
Compiled with warnings.
The build folder is ready to be deployed.
Exit code: 0
```

## Lint Result

```text
npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60
✖ 51 problems (0 errors, 51 warnings)
Exit code: 0
```

## Known P1 List (UI-only evidence)

1. **P1.1 — Placement student portal save / drive visibility**
   - Student placement profile save can stay in "Saving...".
   - Published drive not visible on `/placement/drives`.
   - Drive row not visible later in `/admin/placement-drives`.

2. **P1.2 — Missing canonical test fixtures**
   - `alumniTwo` and `studentTwo` are referenced by tests but missing from canonical UI/E2E seed flow.

3. **P1.3 — Dashboard preferences 406**
   - `/dashboard` calls `dashboard_preferences` and receives HTTP 406.

4. **P1.4 — Admin narrative Edge Function 500**
   - `/admin/analytics` calls `admin-narrative` and receives HTTP 500.

5. **P1.5 — NotificationsPage double-subscribe React error**
   - `NotificationsPage` double-subscribes to a realtime channel.

6. **P1.6 — Generic `TypeError: Failed to fetch`**
   - Repeated frontend fetch failures (avatar, unread count, dashboard, Supabase RPC).

## Safety Confirmations

- No MCP, M3, Supabase MCP, or direct SQL commands will be used.
- No Supabase migrations, `db push`, or `db reset` will be run.
- No deployment, push, or production data mutation.
- No passwords, tokens, keys, JWTs, service-role keys, or `.env` values will be printed.
- No screenshots, videos, or traces will be saved during validation.
- Unsafe directories `frontend/test-results/`, `frontend/playwright-report/`, and `docs/audits/` will be avoided.

## Forbidden Claims

- Not production-ready, enterprise-ready, fully secure, fully tested, GDPR/DPDP compliant, AI-ready, payments-ready, WhatsApp/SMS-ready, or ready to deploy/merge.
