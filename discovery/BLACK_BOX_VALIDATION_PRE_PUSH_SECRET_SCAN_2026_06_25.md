# Phase 1 — Pre-Push Secret Scan

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit to push:** `da35e482948393255854d36442fdde8c964d510f`

---

## Scan Scope

- Latest commit diff (`HEAD~1..HEAD`)
- All files changed in latest commit
- Playwright test-results screenshots (`.png`)
- Git working tree for `.env` files

## Patterns Scanned

- `.env`
- `SUPABASE_SERVICE_ROLE`
- `SERVICE_ROLE_KEY`
- `JWT_SECRET`
- `API_KEY`
- `RESEND_API_KEY`
- `OPENAI_API_KEY`
- `GEMINI_API_KEY`
- `GROQ_API_KEY`
- Hardcoded password values
- Canonical test password values
- Tokens
- Private keys
- `Ashwin@`
- JWT-like strings (`eyJhbG`)
- Visible passwords in Playwright screenshots

## Scan Results

| Scan Target | Findings | Status |
|-------------|----------|--------|
| Latest commit diff | Only variable names and env references (`REACT_APP_SUPABASE_URL`, `REACT_APP_SUPABASE_ANON_KEY`, `CANONICAL_TEST_PASSWORD`, `signInWithPassword`) — no actual secret values | ✅ Clean |
| Changed files (9 files) | No hardcoded secrets, keys, tokens, or passwords | ✅ Clean |
| Playwright screenshots | `frontend/test-results/` contains only `.last-run.json`; no `.png` files present | ✅ Clean |
| Git working tree | `.env` files are gitignored and not staged | ✅ Clean |

## Gate

✅ No unredacted secrets or passwords found. Proceed to Phase 2 push.

## No Secrets Printed

This report contains only file names and pattern status. No credentials, tokens, JWTs, or password values are printed.
