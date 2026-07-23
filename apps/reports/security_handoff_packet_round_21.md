# ForgeCircle Security Handoff Packet — Round 21

**Date:** 2026-07-23
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`
**Previous:** Round 20 (commit `e0fa9154`)

---

## Summary

Round 21 completed the integration of DB-layer security features into the application's frontend flows: session registration on login, SessionManager in the Security page, and password history checking in the password change flow.

---

## Chunks Completed

### Chunk DX — Session Registration on Login (P2)

**AuthContext.js:**
- Added `register_user_session` RPC call in the `SIGNED_IN` auth state change handler
- Passes: session token hash (via `fingerprintToken`), device info (user agent)
- Non-blocking — catches and logs errors without failing the login
- Runs after the revoked session check passes
- Enforces 5-session concurrent limit (handled by the RPC function)

### Chunk DY — SessionManager Integration (P2)

**Security.jsx:**
- Imported `SessionManager` from `components/Settings/SessionManager.jsx`
- Added `<SessionManager />` between Security Question and Data Export sections
- Users can now view active sessions and revoke them from `/profile/security`

### Chunk DZ — Password History Integration (P3)

**SecurityPasswordForm.jsx:**
- Added password history check before allowing password change:
  1. Computes SHA-256 hash of new password using Web Crypto API
  2. Calls `check_password_history` RPC with the hash
  3. Blocks change if password matches any of last 5 passwords
  4. Shows error: "This password was used recently. Please choose a different password."
- Added password history recording after successful change:
  1. Computes SHA-256 hash of new password
  2. Calls `record_password_history` RPC
  3. Non-blocking — doesn't fail password change if recording fails
- Both operations use `crypto.subtle.digest` (Web Crypto API) — no external dependencies

---

## Verification

- ESLint: 0 errors, 4 pre-existing warnings (all in AuthContext, not from these changes)
- DB Health Check: 10/10 PASS (no DB changes in this round)

---

## Commits (1 total in Round 21)

| Chunk | Commit | Description |
|-------|--------|-------------|
| DX+DY+DZ | `34e9695d` | Session registration + SessionManager + password history |

---

## Files Modified (3 files)

- `apps/web/src/contexts/AuthContext.js` — session registration on SIGNED_IN
- `apps/web/src/pages/Profile/Security.jsx` — SessionManager integration
- `apps/web/src/components/Profile/SecurityPasswordForm.jsx` — password history check + record

---

## Remaining Items for Future Rounds

### From Earlier Rounds (carry-forward)
1. **Plaintext column cleanup** — Drop original plaintext OAuth/SMTP columns after verification (P2)
2. **Parental consent workflow UI** — Build frontend UI for parental_consents table
3. **Age-based processing restrictions** — Implement RLS policies using is_minor()
4. **DPA verification workflow** — Admin UI for DPA document upload
5. **Malware scanning for uploads** — Add server-side malware scanning
6. **External penetration test** — Engage third-party pen test
7. **Account lockout login integration** — Wire check_account_lockout into login flow

---

## Cumulative Security Posture (Rounds 11-21) — FINAL STATUS

| Dimension | DB Layer | UI Layer | Integration | Status |
|-----------|----------|----------|-------------|--------|
| DB RLS & Health | ✅ 10/10 | N/A | N/A | ✅ Complete |
| MFA for Admin Ops | ✅ | ✅ | ✅ | ✅ Complete |
| Two-Person Approval | ✅ Table + RPCs | ✅ Pending UI | ✅ | ✅ Complete |
| Session Security | ✅ Tracking + limits | ✅ SessionManager | ✅ Register on login | ✅ Complete |
| Account Lockout | ✅ check_account_lockout | ⏳ | ⏳ Login integration pending | DB Complete |
| Rate Limiting | ✅ All edge functions | N/A | N/A | ✅ Complete |
| Data Encryption | ✅ pgcrypto OAuth + SMTP | N/A | N/A | ✅ Complete |
| Password Security | ✅ Policy + history | ✅ History check | ✅ Check + record | ✅ Complete |
| Supply Chain | ✅ Snyk + License + Gradle | N/A | N/A | ✅ Complete |
| CSP | ✅ Strict | N/A | N/A | ✅ Complete |
| Open Redirect | ✅ SSO + Push | N/A | N/A | ✅ Complete |
| Data Integrity | ✅ SHA-256 checksums | N/A | N/A | ✅ Complete |
| Age-Based Access | ✅ is_minor + parental | ⏳ UI pending | ⏳ | DB Complete |
| Android CI/CD | ✅ Build + Lint + Security | N/A | N/A | ✅ Complete |
| CSV Export | ✅ Server-side RPC | ✅ Updated | ✅ | ✅ Complete |
| Breach Audit | ✅ Audit table + logging | ✅ Logging | ✅ | ✅ Complete |
| Inactivity Logout | N/A | ✅ SessionExpiryWatcher | ✅ | ✅ Complete |

**15 of 17 dimensions fully complete (DB + UI + Integration).**
**2 dimensions DB-complete with UI/integration pending (account lockout, age-based access).**
