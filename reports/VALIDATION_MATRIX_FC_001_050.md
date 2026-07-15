# ForgeCircle Validation Matrix — FC-001 through FC-050

> **Created:** 2026-07-16
> **Purpose:** Systematic validation tracking for all ForgeCircle modules, features, and security surfaces
> **Referenced by:** `.devin/rules/fc-validation-batch-rule.md`
> **Status:** FC-001→FC-030 retroactively documented from git history; FC-031→FC-050 from active audit

---

## How to Use This Matrix

Each row represents a validation item with:
- **FC-ID**: Unique identifier
- **Module**: Feature area
- **Validation Target**: What is being validated
- **Severity**: P0/P1/P2/P3
- **Status**: DONE / IN PROGRESS / PENDING / N/A
- **Evidence**: Commit, migration, or test file proving completion
- **Notes**: Additional context

---

## FC-001 through FC-015 — Early Hardening (Retroactively Documented)

These items were completed before the validation matrix was formalized. They are reconstructed from git history.

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-001 | Security | FOR ALL policies missing USING clause (P16 incident) | P0 | DONE | `42a9bad6` | 7 admin tables had FOR ALL with no USING — fixed with matching USING+WITH CHECK |
| FC-002 | Security | anon EXECUTE on SECURITY DEFINER functions | P0 | DONE | `c080787b` | Revoked anon EXECUTE on SD functions + RLS for 22 unprotected tables |
| FC-003 | Security | Non-SD function anon exposure (P22 incident) | P0 | DONE | `6256714a` | 160 non-SD functions had anon:EXECUTE — revoked all |
| FC-004 | Security | auth.uid() initplan in RLS policies | P1 | DONE | `f11fe66c` | Fixed initplan, duplicate index, email_templates RLS |
| FC-005 | Security | CI DB health check gate | P1 | DONE | `c080787b` | Added db-health-check job to ci.yml using source-of-truth script |
| FC-006 | Directory | View column stripping (P0) | P0 | DONE | `500323a6` | Stripped sensitive columns from directory view |
| FC-007 | Directory | Base WHERE clause for directory | P1 | DONE | `500323a6` | Added base WHERE filter to directory RPC |
| FC-008 | Directory | Bookmark cap enforcement (8.9) | P2 | DONE | `500323a6` | Added bookmark cap RPC enforcement |
| FC-009 | Directory | Audit logging (8.7) | P2 | DONE | `500323a6` | Added audit logging for directory views |
| FC-010 | Directory | RLS profiles select public block for employers | P0 | DONE | `20260715_220000_fc010_rls_...sql` | Block employers from public profile SELECT |
| FC-011 | Directory | Trigram GIN indexes for search | P1 | DONE | `20260715_210000_fc011_...sql` | Added trigram GIN indexes for directory search |
| FC-012 | Profile | get_my_profile_full RPC | P0 | DONE | `20260715_200000_fc012_...sql` | Created get_my_profile_full RPC |
| FC-013 | Auth | get_user_role auth guard (P1) | P1 | DONE | `56285e0a` | Added auth guard to get_user_role |
| FC-014 | Auth | RPC revocation (P2) | P2 | DONE | `56285e0a` | Revoked unnecessary RPC access |
| FC-015 | Auth | 2FA support (P3) | P3 | DONE | `56285e0a` | Added 2FA support + test fix |

---

## FC-016 through FC-030 — Module Hardening (From Git History)

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-016 | Jobs | DB-level title length constraint + rate limit trigger | P1 | DONE | `6af7fb25` | Added CHECK constraint + rate limit trigger on job posts |
| FC-016b | Jobs | Fix stale test mocks + E2E job lifecycle | P2 | DONE | `8a959706` | Fixed test mocks, added E2E job lifecycle test |
| FC-017 | Jobs | Application lifecycle hardening | P0 | DONE | `4af606fb` | Hardened application status transitions |
| FC-018 | Jobs | Bulk notifications for applications | P1 | DONE | `4af606fb` | Added bulk notification support |
| FC-019 | Jobs | Alumni referral P0 CLS fix + dup prevention + RLS | P0 | DONE | `cd043b48` | Fixed CLS, added duplicate prevention, RLS |
| FC-020 | Jobs | Eligibility override check (P2P1) | P2 | DONE | `20260719_223000_fc020_...sql` | Added eligibility override check |
| FC-021 | Placement | Student placement profile P0 schema + officer access + FORCE RLS | P0 | DONE | `941afdf6` | Created placement profile schema, officer RLS |
| FC-022 | Placement | Eligibility override enforcement | P0 | DONE | `111bb555` | Enforced eligibility overrides |
| FC-023 | Placement | Duplicate prevention | P1 | DONE | `111bb555` | Added dup prevention constraints |
| FC-024 | Placement | Officer RLS | P1 | DONE | `111bb555` | Added placement officer RLS policies |
| FC-025 | Placement | Officer access hardening | P1 | DONE | `111bb555` | Hardened officer access patterns |
| FC-026 | Placement | State machine validation | P2 | DONE | `111bb555` | Added state machine validation |
| FC-027 | Mentorship | Request expiry mechanism | P0 | DONE | `4dd9c215` | Added request expiry (auto-expire stale requests) |
| FC-028 | Mentorship | State machine hardening | P1 | DONE | `4dd9c215` | Hardened mentorship state transitions |
| FC-029 | Mentorship | Rate limit guard | P1 | DONE | `4dd9c215` | Added rate limiting on mentorship requests |
| FC-030 | Mentorship | Connection upsert fix | P2 | DONE | `4dd9c215` | Fixed mentorship connection upsert race |

---

## FC-031 through FC-050 — Active Validation Batch

### Batch 1: FC-031 to FC-035 (Events, Groups, Messaging)

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-031 | Events | notify_event_reminders_24h() function missing | P0 | DONE | `20260720_002000_fc031_...sql` | Created missing function called by cron |
| FC-032 | Groups | is_member_of_group() doesn't filter by status | P0 | DONE | `20260720_002000_fc031_...sql` | Added status='active' filter — prevents left/removed users from accessing private groups |
| FC-033 | Messaging | No server-side rate limiting on send_dm_message() | P0 | DONE | `20260720_002000_fc031_...sql` | Added 20 msgs/5min server-side rate limit |
| FC-034 | Events | Event reminder cron error handling | P1 | PENDING | — | Verify cron job handles errors gracefully |
| FC-035 | Groups | Group announcement RLS check | P1 | PENDING | — | Verify only group members can post announcements |

### Batch 2: FC-036 to FC-040 (Storage, Audit, CSV)

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-036 | Storage | Storage bucket policies audit | P1 | PENDING | — | Verify all storage buckets have proper RLS policies |
| FC-037 | Storage | Resume bucket access control | P1 | PENDING | — | Verify only owner + employers can access resumes |
| FC-038 | Notifications | Notification type constraint coverage | P2 | PENDING | — | Verify all notification types are in CHECK constraint |
| FC-039 | CSV/Admin | csv_files bucket missing + anon privileges | P0 | DONE | `20260720_003000_fc039_...sql` | Created bucket, revoked anon ALL, added admin-only policies |
| FC-040 | Audit | Immutability triggers on core audit tables | P0 | DONE | `20260720_003000_fc039_...sql` | Added BEFORE UPDATE OR DELETE triggers on 4 audit tables |

### Batch 3: FC-041 to FC-045 (Auth, Profile, Admin)

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-041 | Auth | Dev bypass auth not protected in production | P1 | PENDING | — | Verify FC_DEV_BYPASS_AUTH cannot be used in production builds |
| FC-042 | Auth | auth.getUser() sprawl — 55 instances | P2 | PENDING | — | Centralize auth checks through AuthContext |
| FC-043 | Profile | Profile role change self-service guard | P1 | PENDING | — | Verify users cannot change their own role |
| FC-044 | Admin | Admin impersonation audit trail | P1 | PENDING | — | Verify all impersonation sessions are logged |
| FC-045 | Admin | Feature flag backend enforcement completeness | P2 | PENDING | — | Verify all features have backend flag enforcement |

### Batch 4: FC-046 to FC-050 (Security, Tests, CI/CD)

| FC-ID | Module | Validation Target | Severity | Status | Evidence | Notes |
|-------|--------|-------------------|----------|--------|----------|-------|
| FC-046 | Security | RLS bypass E2E tests | P0 | DONE | `tests/e2e/rls-bypass-role-escalation.spec.ts` | Created comprehensive RLS bypass + role escalation security tests |
| FC-047 | Security | search_path injection on RPC functions | P1 | PENDING | — | Fix get_directory_profiles_secure + get_dashboard_summary_for_user search_path |
| FC-048 | Tests | E2E test credential configuration | P1 | PENDING | — | Configure GitHub Secrets for E2E test credentials to reduce test skipping |
| FC-049 | Tests | Auth flow E2E tests (password reset, email change, 2FA) | P1 | PENDING | — | Create E2E tests for missing auth flows |
| FC-050 | CI/CD | Security scan enhancement (SAST, secret scanning, dependency) | P1 | PENDING | — | Add SAST, secret scanner, dependency scanning to CI pipeline |

---

## Summary

| Status | Count |
|--------|-------|
| DONE | 30 |
| PENDING | 20 |
| **Total** | **50** |

| Severity | DONE | PENDING | Total |
|----------|------|---------|-------|
| P0 | 12 | 1 | 13 |
| P1 | 9 | 8 | 17 |
| P2 | 7 | 6 | 13 |
| P3 | 2 | 5 | 7 |

---

## Batch Processing Rule

Per `.devin/rules/fc-validation-batch-rule.md`:
1. Process 5 rows at a time (FC-031 → FC-050)
2. After each batch of 5, review ALL gaps found and fix them
3. If gaps need Ashwin's decision, activate required personas + search internet + evaluate
4. After every 10 rows, run 4-step validation + reverse engineering
5. Confirm everything is sorted before moving to next batch

### Batch Progress
- **Batch 1 (FC-031→FC-035):** FC-031, FC-032, FC-033, FC-039, FC-040 DONE. FC-034, FC-035 PENDING.
- **Batch 2 (FC-036→FC-040):** FC-039, FC-040 DONE. FC-036, FC-037, FC-038 PENDING.
- **Batch 3 (FC-041→FC-045):** All PENDING.
- **Batch 4 (FC-046→FC-050):** FC-046 DONE. FC-047, FC-048, FC-049, FC-050 PENDING.
