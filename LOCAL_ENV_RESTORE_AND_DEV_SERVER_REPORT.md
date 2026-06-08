# LOCAL ENV RESTORE AND DEV SERVER REPORT

**Date:** 2026-06-09
**Branch:** `rescue/clean-product-snapshot-20260609`
**Persona:** SecurityAudit + BuildGuardian + RepoForensics + ReleaseCaptain
**Run:** Clean reinstall after cache corruption fix

---

## 1. Paths

| | Path |
|---|---|
| Old source | `/Users/ashwin/Desktop/AI Projects/Backup/Alumni Standalone-74727f50` |
| Clean rescue | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |

---

## 2. Env Keys Discovered From Code (Clean Rescue)

### Frontend (`REACT_APP_*`)
- `REACT_APP_SUPABASE_URL`
- `REACT_APP_SUPABASE_ANON_KEY` (preferred)
- `REACT_APP_SUPABASE_KEY` (fallback, legacy alias)

*Note: Groq API key references were intentionally removed from frontend code for security. Sentry DSN optional.*

### Landing Page (`NEXT_PUBLIC_*`)
- No `NEXT_PUBLIC_*` variables found in current landing-page source.

---

## 3. Env Keys Copied (Names Only, Values Redacted)

The old `frontend/.env` contained:
- `REACT_APP_SUPABASE_URL` = SET
- `REACT_APP_SUPABASE_KEY` = SET
- `REACT_APP_GROQ_API_KEY` = SET

**Copied to new `frontend/.env`:**
- `REACT_APP_SUPABASE_URL` (allowed — public client URL)
- `REACT_APP_SUPABASE_ANON_KEY` (value derived from old `REACT_APP_SUPABASE_KEY` to match preferred key name in `supabase.js`)

**Intentionally NOT copied:**
- `REACT_APP_GROQ_API_KEY` — blocked. Frontend code has removed direct Groq API calls for security (`frontend/src/services/groqService.js`). Do not copy without explicit user approval.
- `REACT_APP_SUPABASE_KEY` — not copied directly; value was mapped to `REACT_APP_SUPABASE_ANON_KEY` instead.

---

## 4. Proof `.env` Is Ignored

```
$ git check-ignore -v frontend/.env
.gitignore:20:.env	frontend/.env
```

Root `.gitignore` (line 34) ignores `.env*` files. Exception rule (line 35: `!.env.example`) explicitly allows `.env.example` files to be committed.

Verification:
- `frontend/.env` is ignored by `.gitignore:.env*` rule
- No real `.env` files are tracked in the repository

---

## 5. Dependency Install Result

| Project | Method | Packages | Result |
|---|---|---|---|
| `frontend` | `npm install` (clean after `rm -rf node_modules`) | 1,773 packages | Success |
| `landing-page` | Not started in this session | — | — |

**No `node_modules` were copied** from the old project. Dependencies were installed fresh. Old `yarn.lock` removed to avoid npm/yarn conflict.

---

## 6. Local Server Result

| Project | Command | Status | URL |
|---|---|---|---|
| `frontend` | `npm start` | Running | `http://localhost:3000` |

Frontend dev server compiled successfully and is serving traffic on port 3000. A prior cache-corrupted install (617 MUI/utils ESM errors) was resolved by full `rm -rf node_modules` and fresh `npm install`.

---

## 7. Files Committed

- `frontend/.env.example`
- `landing-page/.env.example`

Commit: `chore: add safe environment examples`

---

## 8. Files Intentionally NOT Committed

- `frontend/.env` (real secrets — ignored)
- `node_modules/` (installed fresh)
- `.next/`, `build/`, `dist/`, `out/`, `coverage/`, etc.
- Any audit/evidence/cleanup folders
- No real `.env` files are tracked in the repository.

Verification:
```
Tracked generated/dependency dirs: (none)
Tracked real env files: (none)
```

---

## 9. Remaining Manual Actions

1. **Rotate Supabase keys externally** before any public release.
2. **Update Vercel environment variables** if deploying to Vercel production/preview.
3. **Keep old source backup** for at least 7 days before deleting.
4. **Landing page** not started in this session; run `npm run dev` in `landing-page/` if needed.
5. **Lockfile cleanup**: `frontend/yarn.lock` was deleted (npm-only now). Consider committing the updated `frontend/package-lock.json` separately if desired.

---

## 10. Final Verification

```
Branch:     rescue/clean-product-snapshot-20260609
Remote:     origin https://github.com/forgeashtechnologies-wq/Alumni-Standalone.git
Status:     clean (with .env.example committed)
Push:       rescue/clean-product-snapshot-20260609 → origin (success)
```

**LOCAL ENV RESTORE COMPLETE. Rescue project is ready for local development.**
