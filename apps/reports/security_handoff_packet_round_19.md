# ForgeCircle Security Handoff Packet — Round 19

**Date:** 2026-07-23
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`
**Previous:** Round 18 (commit `0485926f`)

---

## Summary

Round 19 addressed the remaining P2/P3 items from security audits: SMTP credential encryption at rest, concurrent session tracking and limits, and password history to prevent reuse.

---

## Chunks Completed

### Chunk DQ — SMTP Credential Encryption (P2)

**upsert_smtp_settings() RPC update:**
- Updated to encrypt `smtp_password` and `api_key` using pgcrypto `pgp_sym_encrypt()`
- Encryption key read from `current_setting('app.smtp_encryption_key', true)`
- When encryption key is available: stores encrypted value, sets plaintext to NULL
- When encryption key is not available: falls back to plaintext (backward compatible)
- Uses existing `smtp_password_enc` and `api_key_enc` columns from Round 15

### Chunk DR — Concurrent Session Tracking (P2)

**user_sessions table:**
- Tracks active sessions per user with session_token_hash, device_info, ip_address
- RLS: users can view/delete their own sessions; service_role has full access
- 24-hour activity window for "active" sessions

**register_user_session() function:**
- Registers/updates a session after login
- Enforces maximum 5 concurrent sessions per user
- Automatically removes oldest sessions when limit exceeded
- SECURITY DEFINER, revoked from anon/PUBLIC

**get_user_sessions() function:**
- Returns active sessions for the current user (last 24 hours)
- For display in user settings (session management UI)

**revoke_user_session() function:**
- Allows users to revoke a specific session by ID
- Can only revoke own sessions

### Chunk DS — Password History (P3)

**password_history table:**
- Stores SHA-256 hashes of recent passwords (not plaintext)
- RLS: service_role full access; users can view own (but hashes are not useful)
- Keeps only the last 10 passwords per user

**check_password_history() function:**
- Checks if a password hash matches any of the last N passwords (default 5)
- Returns true if password is NOT in history (safe to use)
- SECURITY DEFINER, revoked from anon/PUBLIC

**record_password_history() function:**
- Records a new password hash after password change
- Automatically prunes to last 10 entries
- SECURITY DEFINER, revoked from anon/PUBLIC

### Chunk DT — DB Health Fix

- Added missing index on `password_history.user_id` FK
- Fixed `unindexed_fk` health check failure

---

## DB Health Check — All PASS

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| anon_executable_non_sd | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| auth_rls_initplan | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| multiple_permissive | 53 | 53 | PASS |
| no_primary_key | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |

---

## DB Migrations Applied (4)

1. `security_round19_smtp_encryption` — encrypt SMTP credentials in RPC
2. `security_round19_concurrent_sessions` — session tracking + limits
3. `security_round19_password_history` — password history table + functions
4. `security_round19_fix_password_history_fk` — FK index fix

---

## Remaining Items for Round 20

### From Earlier Rounds (carry-forward)
1. **Two-person approval UI** — Build frontend UI for super_admin_role_changes workflow (P1)
2. **Session management UI** — Build frontend UI for viewing/revoking sessions (P2)
3. **Password history integration** — Wire check_password_history into password change flow (P3)
4. **Plaintext column cleanup** — Drop original plaintext OAuth/SMTP columns after verification (P2)
5. **Parental consent workflow UI** — Build frontend UI for parental_consents table
6. **Age-based processing restrictions** — Implement RLS policies using is_minor()
7. **DPA verification workflow** — Admin UI for DPA document upload
8. **Malware scanning for uploads** — Add server-side malware scanning
9. **External penetration test** — Engage third-party pen test

---

## Cumulative Security Posture (Rounds 11-19)

| Dimension | Status |
|-----------|--------|
| DB RLS & Health | ✅ 10/10 PASS (stable across 9 rounds) |
| MFA for Admin Ops | ✅ SuperAdmin + Breach workflow |
| Two-Person Approval | ✅ Super admin role changes (DB layer) |
| Session Security | ✅ Inactivity logout + concurrent session limits |
| Account Lockout | ✅ check_account_lockout function |
| Rate Limiting | ✅ All edge functions covered |
| Data Encryption | ✅ pgcrypto for OAuth + SMTP tokens |
| Password Security | ✅ Policy + breach check + history |
| Supply Chain | ✅ Snyk + License + Gradle verification |
| CSP | ✅ Strict (no unsafe-inline/eval) |
| Open Redirect | ✅ SSO + Push notifications |
| Data Integrity | ✅ SHA-256 checksums on financial tables |
| Age-Based Access | ✅ is_minor() + parental_consents |
| Android CI/CD | ✅ Build + Lint + Security scan |
| CSV Export | ✅ Server-side authorized RPC |
| Breach Audit | ✅ Access logging for all breach operations |
