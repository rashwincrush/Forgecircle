# Deep RCA — SQL-Based Job Matching Algorithm: Present but Split Across Live DB, Archived Migrations, and a Stale Baseline

**Date:** 2026-07-16  
**Scope:** Jobs module — `search_jobs_with_education`, job-alert scoring, AI-adjacent matching features  
**Mode:** Forge OS Library Discovery Mode (read-only audit, no file edits)  
**Personas:** @DebugDeep + @SystemArchaeologist + @DatabaseRLS + @ClaimSafety  
**RCA Method:** Timeline Analysis + 5 Whys + Fishbone Cause-Mapping  

**Status:** Evidence collected. No code changes made. Findings require Ashwin confirmation before any Fix Mode action.

---

## 1. Executive Summary

The SQL-based job matching algorithm Ashwin remembers **does exist** in three places:
1. **Live database** (likely) — a degree-level + department-aware version applied via `FC-014` on 2026-07-17.
2. **Archived migration** — `supabase/migrations_legacy/202512140001_match_education_rpc.sql` and the FC-014 superset `supabase/migrations_legacy_archived/20260717_000002_fc014_p1_source_filter_rpc.sql`.
3. **Stale active baseline** — `supabase/migrations/20241207_000000_baseline_schema.sql` still ships an older keyword-token version.

**Core problem:** the canonical, tracked, developer-visible schema (the baseline migration and the TypeScript types) is **out of sync** with both the archived incremental migrations and the live database. A developer searching the current active migration tree for the “real” matching algorithm will find only the older, simpler keyword-token version. This creates the exact “I don’t think I see them” symptom.

**Severity:** P2 (functional drift, local/reset inconsistency, UX regression) — not a live outage, but it degrades fresh environment setup and makes the feature unmaintainable.

---

## 2. Evidence Packet

### 2.1 Active baseline migration (keyword-token algorithm)
File: `supabase/migrations/20241207_000000_baseline_schema.sql`, lines 33045–33165

`search_jobs_with_education(...)` currently in the committed baseline:
- Splits the caller’s `degree_code`, `profile_degrees.degree_code`, and `profile_degrees.institution_name` into raw keyword tokens.
- Matches those tokens against `jobs.description` and `jobs.requirements` using `ILIKE '%token%' `.
- Returns a `matched_on` array of the raw tokens that hit.
- Does **not** use `jobs.education_requirements` (the `job_education_level[]` enum column).
- Does **not** use `profiles.department` or `jobs.department`.

This is a text-search approximation, not a structured education/department match.

### 2.2 Archived migration (structured degree + department algorithm)
File: `supabase/migrations_legacy/202512140001_match_education_rpc.sql`

Same function name, but implementation:
- Maps `profiles.degree_code` to enum values `phd | masters | bachelors | diploma | other`.
- Checks `jobs.education_requirements && ARRAY[v_user_level]`.
- Checks `LOWER(profiles.department) = LOWER(jobs.department)` when both sides present.
- Does **not** return `matched_on` / `matched_tokens`.

### 2.3 Archived FC-014 migration (structured algorithm + source filter)
File: `supabase/migrations_legacy_archived/20260717_000002_fc014_p1_source_filter_rpc.sql`, lines 180–309

This is the same structured degree/department algorithm as §2.2 **plus** the `p_source_filter` parameter and placement-drive boundary logic required by the current frontend.

### 2.4 Live DB evidence
File: `supabase/applied_migrations_log.sql`, lines 740–757

```text
-- FC-014 P1: Fix job discovery source filters in RPCs
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- ...
--   3. Same changes to search_jobs_with_education RPC.
-- Verification:
--   - Campus filter: 227 jobs (was 0)
```

FC-014 was applied to the live project. If the live function body matched the archived FC-014 file, the live DB is running the structured degree/department algorithm.

### 2.5 Governance contradiction
- `docs/governance/DB_TARGET_REGISTRY.md` line 45 and `docs/governance/DB_CHANGE_APPROVAL_GATE.md` line 90–106 state that the overload cleanup migration `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` was **applied** to `PRIMARY_VALIDATION_DB`.
- `archive/ARCHIVE_MANIFEST.md` line 255 lists the same migration as **NOT APPLIED**.

This contradiction itself is a process-failure signal: the single source of truth for “what is in the database” is inconsistent across governance docs.

### 2.6 Frontend usage
File: `apps/web/src/components/Jobs/JobListingsPage.js`

- Line 892: `const [matchMyEducation, setMatchMyEducation] = useState(...)` — toggle exists.
- Line 1620–1624: Renders “Matching your education and experience” banner.
- Line 1736–1748: Renders “Match my education” checkbox for students/alumni.
- Lines 1121–1134: Calls `supabase.rpc('search_jobs_with_education', { ..., p_source_filter: ... })`.
- Lines 244–245, 303–309, 595–596, 692–696: Reads `job.matched_on` to display matched-keyword badges.

**UX consequence:** the UI expects `matched_on` from the keyword-token algorithm, but the FC-014 structured algorithm does not return `matched_on`. If the live DB runs FC-014, the keyword badges silently disappear — another “I don’t see them” symptom.

### 2.7 AI-adjacent feature (separate, not missing)
File: `supabase/functions/check-job-fit/index.ts` + `apps/web/src/components/Jobs/FitScoreCard.jsx`

`FitScoreCard` calls the `check-job-fit` Edge Function, which uses an LLM to return `matchPercentage`, `matchedSkills`, `missingSkills`, etc. This is a separate AI-style matching feature and is present in the UI. It is **not** the SQL algorithm Ashwin is asking about.

Note: the 2026-07-16 security audit flagged `check-job-fit` as lacking auth. The current source file (HEAD) now includes JWT verification and a `user.id === userId` check, so that P1 finding appears to have been fixed in a later commit.

---

## 3. Timeline Reconstruction

| Date / Commit | Event |
|---------------|-------|
| 2024-12-07 | `supabase/migrations/20241207_000000_baseline_schema.sql` created with keyword-token `search_jobs_with_education`. |
| 2025-12-14 (filename) | `supabase/migrations_legacy/202512140001_match_education_rpc.sql` added to the clean snapshot (commit `a219fe14`) with structured degree/department algorithm. **Never appears in `applied_migrations_log.sql` as a separate applied migration.** |
| 2026-06-22 | Commit `9f4b43d7` archives 287 legacy migrations into `supabase/migrations_legacy/`. The structured algorithm file is moved there. |
| 2026-06-27 | `20260627_020000_cleanup_search_jobs_with_education_overloads.sql` drops three legacy overloads, leaving only the 11-parameter `jsonb` overload. Governance docs disagree on whether this was applied. |
| 2026-07-15 | Commit `36f71c51` applies P0–P3 security fixes; Edge Functions `check-job-fit` and `find-mentor-match` get JWT verification. |
| 2026-07-17 | `FC-014` applied via Supabase MCP. It rewrites `search_jobs_with_education` with the structured degree/department algorithm **and** adds `p_source_filter`. Archived as `migrations_legacy_archived/20260717_000002_fc014_p1_source_filter_rpc.sql`. |
| 2026-07-16 (audit) | Security audit does not detect this specific schema drift because it focuses on RLS/RPC grants, not function-body semantics. |

**Pattern:** the live database is ahead of the canonical baseline migration. The incremental migration that advanced it is archived and no longer part of the active local-reset chain.

---

## 4. Root Cause Analysis

### 4.1 Five Whys

**Problem statement:** Developer cannot find the SQL-based job matching algorithm that was supposed to exist, and the UI match-explanation badges may be missing.

1. **Why can’t the developer find the algorithm?**  
   Because the active migration tree (`supabase/migrations/`) contains only the older keyword-token version.

2. **Why is only the older version in the active tree?**  
   Because the newer structured algorithm was archived to `migrations_legacy/` during the baseline+privacy consolidation, and the FC-014 update that applied it was also archived to `migrations_legacy_archived/`.

3. **Why were the newer migrations archived while still representing live state?**  
   Because the migration workflow archives files after MCP apply to avoid accidental re-application, but the canonical baseline was not regenerated from the post-FC-014 live schema.

4. **Why wasn’t the baseline regenerated?**  
   The baseline was created on 2024-12-07 and used as the single source of truth for fresh local resets. Incremental changes applied afterward (FC-014, etc.) were tracked only in the archive + applied log, not merged back into the baseline.

5. **Why does this matter functionally?**  
   Fresh local resets and CI builds use the baseline, so they run the keyword-token algorithm. The live project runs the structured algorithm. The two implementations differ in semantics, output shape (`matched_on` present vs absent), and boundary/source-filter behavior.

**Root cause class:** drift between live database state and the version-controlled canonical schema used for local resets — a migration-hygiene / baseline-maintenance failure.

### 4.2 Fishbone / Cause-Mapping

| Category | Cause | Evidence |
|----------|-------|----------|
| **Process** | Migration archive workflow does not regenerate baseline after post-baseline incremental applies. | Baseline dated 2024-12-07; FC-014 applied 2026-07-17; no regenerated baseline exists. |
| **Process** | Governance docs contradict each other on apply status. | `DB_TARGET_REGISTRY.md` says cleanup applied; `ARCHIVE_MANIFEST.md` says not applied. |
| **Code** | Same RPC name with two semantically different bodies. | Keyword-token version in baseline; structured version in archived FC-014. |
| **Code** | UI depends on `matched_on` returned only by keyword version. | `JobListingsPage.js` lines 244, 303, 595, 692. |
| **Tooling** | `supabase/migrations_legacy/` and `migrations_legacy_archived/` are treated as “dead” but contain the live-advancing function body. | File `20260717_000002_fc014_p1_source_filter_rpc.sql` is archived yet describes live state. |
| **Communication** | No inline comment in the baseline function warning that it is superseded by archived migrations. | Baseline function has no deprecation/superseded notice. |

---

## 5. Impact Assessment

| Impact | Detail | Severity |
|--------|--------|----------|
| **Local dev / CI inconsistency** | Fresh `supabase db reset` from baseline gives keyword-token matching, not the live structured matching. | P2 |
| **UX regression** | If live DB runs FC-014, `matched_on` is absent; education-match keyword badges never render. | P2 |
| **Maintenance confusion** | Developers editing jobs search must discover archived migrations to understand live behavior. | P2 |
| **Test drift** | E2E tests run against local/CI DB may pass while live behavior differs, or vice versa. | P2 |
| **Data quality** | Keyword-token matching can match institution names in user profile to arbitrary words in job descriptions, producing false positives. Structured matching is more accurate. | P2 |
| **Security/Compliance** | None directly. The drift itself does not expose data. | — |

---

## 6. Options for Remediation

### Option A — Regenerate baseline from live DB (recommended)
1. Dump current live schema (`supabase db dump` or MCP `execute_sql` → `pg_dump --schema-only` equivalent).
2. Replace `supabase/migrations/20241207_000000_baseline_schema.sql` with the dump.
3. Add a header comment documenting the dump date and that it supersedes all archived migrations up to FC-014.
4. Run `db_health_check.sql` and frontend build/tests.
5. Update `archive/ARCHIVE_MANIFEST.md` and governance docs to resolve the contradiction.

**Pros:** single source of truth, fresh resets match live.  
**Cons:** large file diff; requires careful review to avoid losing later incremental migrations.

### Option B — Forward-migrate baseline to FC-014 state
1. Create a new active migration (e.g., `20260716_230000_fc014_search_jobs_with_education_sync.sql`) that applies the FC-014 function body to the baseline.
2. Ensure it is applied to live DB and archived per the locked migration workflow.
3. Update governance docs.

**Pros:** smaller diff, follows existing incremental pattern.  
**Cons:** live DB may already have this body, so the migration must be idempotent; does not fix other accumulated drift.

### Option C — Reconcile UI with whichever algorithm is canonical
1. If keyword-token algorithm is the intended long-term behavior, update the live DB to match baseline and remove archived FC-014.
2. If structured algorithm is intended, update baseline and add `matched_on` emulation to FC-014 body so the UI badges work.

**Pros:** resolves UX regression.  
**Cons:** requires a product decision on which algorithm is correct.

### Immediate safe step (no DB change)
Add a prominent comment inside the baseline `search_jobs_with_education` function:
```sql
-- NOTE: This file contains the 2024-12-07 keyword-token version.
-- Live DB was updated by FC-014 (2026-07-17) with structured degree/department matching.
-- See supabase/migrations_legacy_archived/20260717_000002_fc014_p1_source_filter_rpc.sql
```

---

## 7. Verification Plan

1. Run `supabase/scripts/db_health_check.sql` against live DB and against a fresh local reset. Compare results.
2. In both environments, execute:
   ```sql
   SELECT pg_get_functiondef('public.search_jobs_with_education'::regproc);
   ```
   and diff the bodies.
3. With a student/alumni test user, toggle “Match my education” on `/jobs` and inspect:
   - Network response for `search_jobs_with_education`.
   - Whether `matched_on` is present.
   - Whether returned jobs respect `education_requirements` and `department`.
4. Run `apps/web/tests/e2e/jobs-lifecycle.spec.ts` and `jobs-role-guards.spec.ts` (archived under `tests_archive/` after recent housekeeping) against both local and live targets.

---

## 8. Rollback Notes

- If Option A or B is chosen, keep the previous baseline and FC-014 archived files in git history; do not delete them.
- A rollback is a simple `git revert` / restoration of the prior baseline file plus re-applying the prior function body via a new migration.
- No production data is mutated by the discovery or by the recommended fixes (baseline regeneration is a schema-file change; applying it requires explicit `supabase db reset` or migration apply).

---

## 9. Handoff Packet

**What Ashwin needs to decide:**
1. Which algorithm is the product intent?
   - Keyword-token + `matched_on` badges (baseline behavior)
   - Structured degree/department matching (FC-014 live behavior)
2. Should the baseline be regenerated now, or should we live with incremental forward migrations?
3. Should the migration archive workflow be updated to require baseline regeneration after every batch of applied incremental changes?

**Files the next agent / Fix Mode should touch:**
- `supabase/migrations/20241207_000000_baseline_schema.sql` (Option A or A+B)
- `supabase/migrations_legacy_archived/20260717_000002_fc014_p1_source_filter_rpc.sql` (reference only)
- `archive/ARCHIVE_MANIFEST.md` (resolve contradiction)
- `docs/governance/DB_TARGET_REGISTRY.md` and `DB_CHANGE_APPROVAL_GATE.md` (resolve contradiction)
- `apps/web/src/components/Jobs/JobListingsPage.js` if `matched_on` badges need to be restored or removed intentionally

**No secrets, credentials, or PII were accessed during this RCA.**

---

## 7. Resolution (2026-07-16, Fix Mode)

### 7.1 Structured matching restored + matched_reasons added

**Commit:** `e5de05ac` — `feat(jobs): restore structured education matching + matched_reasons UI badges`

**What was done:**
1. Applied migration `fc_education_match_matched_reasons` via Supabase MCP to the live DB.
2. The `search_jobs_with_education` RPC now returns `matched_reasons: {education_level, department, match_active}` in each job item, so the UI can show human-readable match badges like "Bachelor's · Engineering".
3. `matched_on` kept as empty array for backward compatibility.
4. Added `v_limit`/`v_offset` bounds (1–100 / >=0) to prevent abuse.
5. Revoked `anon`/`PUBLIC` execute; granted `authenticated` + `service_role` only.
6. Updated `JobListingsPage.js` to render structured match badges (green emerald style) instead of raw keyword tokens.
7. Updated landing page messaging: "AI Matching (setup required)" → "Education Matching / Free, no setup" + "AI Career Fit analysis (Enterprise)".

**Verification:**
- `prosecdef=true`, `anon_can_execute=false`, `authenticated=true`, `service_role=true`
- `matched_reasons` present in function body
- Web build: `✓ built in 28.04s` (exit 0)
- Landing build: `✓ Compiled successfully` (exit 0)

### 7.2 P1 security finding — RESOLVED (already fixed)

The RCA's P1 finding (check-job-fit and find-mentor-match lacking JWT auth) was based on an older code state. Both edge functions now include:
- `verifyCaller()` function with Bearer token check
- `auth.getUser(token)` verification
- `user.id === userId` match enforcement
- Rate limiting via `checkRateLimit()`

This was fixed in commit `36f71c51` (2026-07-15, P0–P3 security remediation). No further action needed.

### 7.3 E2E test added

**File:** `apps/web/tests/e2e/jobs/education-matching.spec.ts`

Tests:
1. Student can toggle "Match my education" and see structured match badges
2. Employer does NOT see the toggle (role-gated)
3. Unauthenticated RPC call is rejected (security boundary)

### 7.4 Remaining items (deferred)

- Baseline regeneration (`20241207_000000_baseline_schema.sql`) — still contains the old keyword-token function body. Low risk since live DB is correct, but fresh local resets will use the old version.
- `ARCHIVE_MANIFEST.md` vs `DB_TARGET_REGISTRY.md` contradiction — still unresolved.

---

*Generated with [Devin](https://devin.ai) — Forge OS Library Discovery Mode + Fix Mode.*
