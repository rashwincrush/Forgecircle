# Attachment UAT Evidence

**Date:** 2026-06-13
**Tester:** QAEngineer (code inspection + backend verification)
**Environment:** Local Supabase dev (http://127.0.0.1:54321)

---

## Frontend Validation

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 1 | 2MB PNG upload allowed | Code review | **PASS** | `MAX_FILE_SIZE = 5 * 1024 * 1024` | None |
| 2 | 6MB PNG rejected | Code review | **PASS** | `file.size > MAX_FILE_SIZE` returns error | None |
| 3 | .exe rejected | Code review | **PASS** | `ALLOWED_EXTENSIONS` excludes `.exe` | None |
| 4 | PDF upload allowed | Code review | **PASS** | `application/pdf` in `ALLOWED_MIME_TYPES` | None |
| 5 | Path format correct | Code review | **PASS** | `tickets/{ticketId}/{uuid}.{ext}` | None |
| 6 | No user_id in path | Code review | **PASS** | Filename is `crypto.randomUUID()`, not user-derived | None |

## Backend Path Validation

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 7 | Cross-ticket path rejected | Code review | **PASS** | RPC checks `LIKE 'tickets/' || p_ticket_id || '/%'` | None |
| 8 | `..` traversal rejected | Code review | **PASS** | RPC checks `position('..' in p_path) > 0` | None |
| 9 | Backslash rejected | Code review | **PASS** | RPC checks `position('\' in p_path) > 0` | None |
| 10 | Double slash rejected | Code review | **PASS** | RPC checks `position('//' in p_path) > 0` | None |

## Storage Security

| # | Test Item | Method | Result | Notes | Blocker |
|---|-----------|--------|--------|-------|---------|
| 11 | Bucket is private | Backend test | **PASS** | `public = false` on `support_attachments` bucket | None |
| 12 | No public URL usage | Code review | **PASS** | `useSignedImage` uses `createSignedUrl` exclusively | None |
| 13 | Signed URL short-lived | Code review | **PASS** | Default TTL 600s in `supportAttachments.js`, 300s in `useSignedImage` | None |
| 14 | Upload requires auth | Code review | **PASS** | `authenticated` role required by RLS policy | None |
| 15 | Select requires owner or admin | Code review | **PASS** | RLS policies: `owner = auth.uid()` OR `app_is_admin()` | None |

## Summary

- **Total tests:** 15
- **Passed:** 15
- **Failed:** 0

**No P0/P1 blockers found.**
