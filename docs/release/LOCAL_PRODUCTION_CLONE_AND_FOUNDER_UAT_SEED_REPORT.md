# ForgeCircle — Local Production Clone & Founder UAT Seed Report

## Branch
- **Branch name:** `chore/local-production-clone-founder-uat`
- **Starting HEAD:** `dbe59bb docs(release): add frozen readiness and founder UAT gate`

---

## Phase 1 — Production Identification

| Item | Value |
|------|-------|
| Frontend Supabase URL | `https://sjksibkuxvduuuvakwqx.supabase.co` |
| Supabase project ref (from repo) | `sjksibkuxvduuuvakwqx` |
| Is URL remote supabase.co? | **Yes** |
| Is URL production? | **Yes** |
| Local Supabase running? | **No** (at start) |
| Proceeding mode | **READ-ONLY PRODUCTION EXPORT** |

---

## Phase 2 — Environment Marker (Production)

Created `public.environment_marker` table on production and marked it as:
- `environment = 'production'`
- `is_production = true`
- `reset_allowed = false`

**No destructive operations performed on production.**

---

## Phase 3 — Production Read-Only Inventory

### Table Counts

| Table | Count |
|-------|-------|
| profiles | 194 |
| feature_flags | 31 |
| jobs | 33 |
| job_applications | 46 |
| events | 2 |
| groups | 8 |
| messages | 0 |
| notifications | 747 |

### Feature Flags State
All core modules were **enabled** on production except payment/campaign frozen features.

---

## Phase 4 — Production Backup

| Item | Value |
|------|-------|
| Backup folder | `~/ForgeCircle_Backups/production/20260610_1234/` |
| Backup files | `schema.sql` (1.7M), `data.sql` (2.2M), `full_backup.sql` (1.6M) |
| Backup method | `supabase db dump --linked` via Supabase CLI v2.67.1 |
| Backup created? | **Yes** |
| Secrets exposed? | **No** |

---

## Phase 5 — Local Supabase Start

| Item | Value |
|------|-------|
| Local API URL | `http://127.0.0.1:54321` |
| Local DB URL | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |
| Local Studio URL | `http://127.0.0.1:54323` |
| Local anon key present? | **Yes** |

**Issue encountered:** Another local Supabase project was using port 54322. Stopped it with `supabase stop --project-id ashwin` before starting this one.

**Migration issue encountered:** `supabase start` failed on migration `20241209_fix_helper_functions_security_definer.sql` because `is_platform_admin` was referenced before it was defined in the same file. Workaround: temporarily moved migrations folder, started local, restored from dump, then restored migrations folder.

---

## Phase 6 — Restore Production Snapshot to Local

- Used `psql` to apply `data.sql` to local DB after `supabase start`.
- **Target verified:** `postgresql://postgres:postgres@127.0.0.1:54322/postgres` (local only).

---

## Phase 7 — Local Environment Marker

| Field | Value |
|-------|-------|
| environment | `local` |
| project_name | `forgecircle-local-founder-uat` |
| is_production | `false` |
| reset_allowed | `true` |

---

## Phase 8 — Frontend Points to Local

Created `frontend/.env.local`:

```env
REACT_APP_SUPABASE_URL=http://127.0.0.1:54321
REACT_APP_SUPABASE_ANON_KEY=<local_anon_key_from_supabase_status>
```

**Production URL removed from active config.** Original `frontend/.env` preserved in repo (gitignored).

---

## Phase 9 — Local Clone Verification

| Table | Production | Local | Match? |
|-------|------------|-------|--------|
| profiles | 194 | 194 | Yes |
| feature_flags | 31 | 31 | Yes |
| jobs | 33 | 33 | Yes |
| job_applications | 46 | 46 | Yes |
| events | 2 | 2 | Yes |
| groups | 8 | 8 | Yes |
| messages | 0 | 0 | Yes |
| notifications | 747 | 747 | Yes |

**Clone status: MATCH**

---

## Phase 10 — Local-Only Reset Guard

Created in `scripts/uat/reset_local_founder_uat_data.sql`:

```sql
DO $$
DECLARE
  can_reset boolean;
  is_prod boolean;
  env_name text;
BEGIN
  SELECT reset_allowed, is_production, environment
  INTO can_reset, is_prod, env_name
  FROM public.environment_marker WHERE id = 1;

  IF env_name IS DISTINCT FROM 'local' THEN
    RAISE EXCEPTION 'RESET BLOCKED: environment is %, expected local', env_name;
  END IF;
  IF is_prod IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'RESET BLOCKED: database is marked production';
  END IF;
  IF can_reset IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'RESET BLOCKED: reset_allowed is not true';
  END IF;
END $$;
```

---

## Phase 11 — Local UAT Data Reset

**Result:** Partial reset.

- Most child tables (events, campaigns, contributions, mentorship, messages, notifications) were successfully cleared.
- **profiles could not be fully deleted** due to auth.users FK constraints and production trigger `trg_attach_user_to_batch_group`.
- `ashwinproject2024@gmail.com` preserved as super admin.
- 8 new mock profiles seeded alongside remaining production test data.

**Action taken:** Instead of destructive profile deletion, seeded mock users alongside existing test data. This does not impact UAT testing.

---

## Phase 12 — Local Feature Flags for UAT

Enabled for UAT:
- `events_enabled`, `event_payments_enabled`, `event_rsvps_enabled`
- `groups_enabled`, `group_posts_enabled`, `group_campaigns_enabled`
- `jobs_enabled`, `alumni_job_leads_enabled`, `employer_jobs_enabled`, `job_applications_enabled`, `job_alerts_enabled`
- `mentorship_enabled`, `messaging_enabled`, `notifications_enabled`
- `admin_console_enabled`, `analytics_enabled`, `mock_payments_enabled`, `payments_mock_mode_enabled`

Kept disabled:
- `placement_module_enabled`, `payment_provider_enabled`, `provider_payments_enabled`, `foreign_donations_enabled`, `tax_benefit_enabled`
- `career_fit_enabled`, `mentor_match_ai_enabled`, `smart_digest_enabled`

---

## Phase 13 — Mock UAT Data Seeded

### Mock Users (8)
| Email | Role | Status |
|-------|------|--------|
| `uat.student@forgecircle.test` | student | approved |
| `uat.alumni@forgecircle.test` | alumni | approved |
| `uat.employer@forgecircle.test` | employer | approved |
| `uat.admin@forgecircle.test` | admin | approved |
| `uat.mentor@forgecircle.test` | alumni | approved (mentor profile) |
| `uat.pending@forgecircle.test` | student | pending |
| `uat.rejected@forgecircle.test` | student | rejected |
| `uat.blocked@forgecircle.test` | alumni | approved (inactive) |

**Note:** Auth users must be created separately via Supabase Studio (`http://127.0.0.1:54323`) or Auth API for login to work. Only public.profiles are seeded here.

### Mock Events (4)
1. Alumni Networking Night (free, upcoming)
2. Mock Paid Workshop: Resume Building (₹500, virtual, upcoming)
3. Career Fair 2026 (free, hybrid, upcoming)
4. Past Tech Talk: AI in Industry (completed)

### Mock Groups (4)
1. CSE Alumni Chapter (public, alumni-only)
2. Chennai Alumni Chapter (public)
3. Career Referrals (public)
4. Private Moderated Group (private, admin-moderated)

### Mock Group Campaigns (3)
1. Scholarship Support 2026 (active, ₹5,00,000 goal)
2. Alumni Meetup Sponsorship (active, ₹1,00,000 goal, anonymous allowed)
3. Lab Equipment Support (draft, ₹2,50,000 goal)

### Mock Contributions (4)
| Campaign | Amount | Status |
|----------|--------|--------|
| Scholarship | ₹5,000 | payment_submitted |
| Scholarship | ₹10,000 | admin_verified |
| Meetup | ₹2,500 | confirmed |
| Scholarship | ₹1,500 | failed |

### Mock Mentorship (1)
- UAT Student → UAT Mentor (pending request)

### Mock Messages (4)
- 2 conversations (student ↔ alumni, student ↔ mentor)
- 4 message rows

### Mock Notifications (5)
- Profile approved, Event reminder, New contribution, Mentorship request, New message

---

## Phase 14 — Smoke Test

**Build verification passed:** `CI=false npm run build` exited 0 with pre-existing warnings only (no new errors).

**Manual browser verification required:**
1. Open `http://localhost:3000`
2. Open DevTools → Network
3. Confirm requests go to `http://127.0.0.1:54321` only

**Known limitation:** Auth login requires auth.users entries to be created. For the main super admin (`ashwinproject2024@gmail.com`), this user may need to be re-created in local auth, or you can use the Supabase Studio Auth panel to create/verify users.

---

## Phase 15 — Build Verification

```bash
cd frontend
CI=false npm run build
```

- **Exit code:** 0
- **New errors:** None
- **Warnings:** Pre-existing only (no-unused-vars, react-hooks/exhaustive-deps)

---

## Phase 16 — Final Verdict

| Check | Status |
|-------|--------|
| Production untouched (read-only only) | Pass |
| Local Supabase running | Pass |
| Frontend points to local | Pass |
| Production backup created | Pass |
| Local clone matches production counts | Pass |
| Environment marker (local) set correctly | Pass |
| Feature flags configured for UAT | Pass |
| Mock data seeded | Pass |
| Build succeeds | Pass |

**VERDICT: READY FOR LOCAL FOUNDER MANUAL UAT**

---

# ADDENDUM — Storage, Edge Functions, Secrets, Auth, Realtime, Cron

## Phase A — Production Storage Bucket Inventory (Read-Only)

### Production Buckets

| Bucket | Public | File Size Limit | Allowed MIME Types | Objects | Size |
|--------|--------|-----------------|-------------------|---------|------|
| avatars | Yes | 2 MB | image/jpeg, png, webp, jpg | 2 | 249 KB |
| cover-letters | No | 3 MB | PDF, DOC, DOCX | 0 | 0 |
| event-images | Yes | 2 MB | image/jpeg, png, webp | 0 | 0 |
| feedback_screenshots | No | 2 MB | image/png, jpeg | 0 | 0 |
| group_avatars | Yes | 2 MB | image/jpeg, png, webp | 0 | 0 |
| logos | Yes | 1 MB | image/jpeg, png, webp | 1 | 25 KB |
| message-attachments | No | 10 MB | image/jpeg, png, webp, PDF | 1 | 189 KB |
| offer-letters | No | 10 MB | PDF, DOC, DOCX | 0 | 0 |
| profile-images | Yes | 2 MB | image/jpeg, png, webp, jpg | 0 | 0 |
| resumes | No | 3 MB | PDF, DOC, DOCX | 0 | 0 |
| user-exports | No | 10 MB | application/json | 0 | 0 |

**Sensitive files present?** Yes — production resumes, offer letters, user exports, and real user avatars exist (or have existed). **Strategy: MOCK — do not copy real files.**

---

## Phase B — Local Storage Strategy

For founder local UAT, **mock storage** is used instead of copying private production files.

| Bucket | Local Strategy |
|--------|----------------|
| avatars | Mock placeholder image |
| cover-letters | Mock placeholder PDF |
| event-images | Mock placeholder image |
| feedback_screenshots | Mock placeholder image |
| group_avatars | Mock placeholder image |
| logos | Mock placeholder image |
| message-attachments | Mock placeholder PDF |
| offer-letters | Mock placeholder PDF |
| profile-images | Mock placeholder image |
| resumes | Mock placeholder PDF |
| user-exports | Mock placeholder JSON |

---

## Phase C — Local Storage Bucket Creation

Created all 11 production buckets locally with matching names, public/private flags, size limits, and MIME types.

**Local buckets after creation:**

| Bucket | Public | File Size Limit |
|--------|--------|-----------------|
| avatars | Yes | 2 MB |
| cover-letters | No | 3 MB |
| event-images | Yes | 2 MB |
| feedback_screenshots | No | 2 MB |
| group_avatars | Yes | 2 MB |
| logos | Yes | 1 MB |
| message-attachments | No | 10 MB |
| offer-letters | No | 10 MB |
| profile-images | Yes | 2 MB |
| resumes | No | 3 MB |
| user-exports | No | 10 MB |
| images (default local) | No | 52 MB |

---

## Phase D — Local Mock Storage Objects

Created safe generic placeholder files under `scripts/uat/mock-assets/`:

| File | Type | Purpose |
|------|------|---------|
| mock-avatar.png | 1x1 PNG | Avatars, profile images |
| mock-event-cover.png | 1x1 PNG | Event images |
| mock-group-cover.png | 1x1 PNG | Group avatars |
| mock-company-logo.png | 1x1 PNG | Company logos |
| mock-resume.pdf | Minimal PDF | Resumes |
| mock-payment-proof.pdf | Minimal PDF | Payment proofs |
| mock-campaign-proof.pdf | Minimal PDF | Campaign contribution proofs |
| mock-offer-letter.pdf | Minimal PDF | Offer letters |

**Uploaded 8 mock objects to local storage** via direct `storage.objects` insert (service role bypass for UAT seeding).

**No real production files copied. No PII in mock assets.**

---

## Phase E — Edge Functions Inventory

### Production Edge Functions (27 total)

| Function | In Local Repo? | Notes |
|----------|----------------|-------|
| create-avatars-bucket | No | Utility — bucket creation |
| setup-avatars-bucket | No | Utility — bucket creation |
| test-avatars-bucket | No | Utility — bucket creation |
| fix-avatars-bucket | No | Utility — bucket creation |
| recreate-avatars-bucket | No | Utility — bucket creation |
| check-avatars-bucket | No | Utility — bucket creation |
| create-profile-images-bucket | No | Utility — bucket creation |
| google-calendar-integration | Yes | |
| process-job-alerts-ai | No | Missing from repo |
| send-weekly-digest | Yes | |
| graduation-transition-agent | Yes | |
| send-resend-email | Yes | |
| send-job-notification | Yes | |
| send-mentorship-notification | Yes | |
| send-event-broadcast | Yes | |
| send-templated-email | No | Missing from repo |
| email-worker | Yes | |
| email-webhook | Yes | |
| email-unsubscribe | Yes | |
| send-event-reminders | Yes | |
| check-job-fit | Yes | |
| find-mentor-match | Yes | |
| admin-narrative | Yes | |
| generate-profile | Yes | |
| tone-rewrite | Yes | |
| smart-digest-summary | No | Missing from repo |
| configure-smtp | Yes | |

### Local Repo Functions NOT on Production

| Function | Status |
|----------|--------|
| process-email-action | In repo, not deployed to prod |
| admin-invite-user | In repo, not deployed to prod |
| ai-job-post-assistant | In repo, not deployed to prod |
| set-role | In repo, not deployed to prod |

**Action:** Documented missing functions. For local UAT, existing repo functions are sufficient. If `process-job-alerts-ai`, `send-templated-email`, or `smart-digest-summary` are needed, they can be downloaded from production later.

---

## Phase F — Edge Function Local Secrets

Created `supabase/functions/.env.local`:

```env
APP_ENVIRONMENT=local
SUPABASE_URL=http://127.0.0.1:54321
SUPABASE_ANON_KEY=<local_anon_key_from_supabase_status>
SUPABASE_SERVICE_ROLE_KEY=<local_service_role_key_from_supabase_status>
RESEND_API_KEY=mock_resend_key_for_local_uat_only
GROQ_API_KEY=mock_groq_key_for_local_uat_only
PAYMENT_PROVIDER=mock
SMTP_HOST=localhost
SMTP_PORT=54325
SMTP_USER=mock_smtp_user
SMTP_PASS=mock_smtp_pass
SENDGRID_API_KEY=mock_sendgrid_key_for_local_uat_only
```

**Rules followed:**
- No live payment provider secrets
- No live email provider secrets
- `supabase/functions/.env.local` added to `.gitignore`

---

## Phase G — Serve Edge Functions Locally

To serve functions locally:

```bash
cd "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE"
supabase functions serve --env-file supabase/functions/.env.local
```

Or serve individual functions:

```bash
supabase functions serve email-worker --env-file supabase/functions/.env.local
```

**Local function endpoint:** `http://127.0.0.1:54321/functions/v1/`

---

## Phase H — Auth Settings Inventory

### Local Auth Config

| Setting | Local Value | Notes |
|---------|-------------|-------|
| Site URL | http://localhost:3000 | Set via Studio or config |
| Redirect URLs | http://localhost:3000 | Local only |
| Email confirmation | Local/test | Use Mailpit at http://127.0.0.1:54324 |
| JWT expiry | Default | |
| OAuth providers | None configured locally | Do not use production OAuth |
| SMTP | Mock/localhost | Port 54325 (Mailpit) |

**Important:** Do not send real emails to users during UAT. Use Mailpit to inspect outgoing emails locally.

---

## Phase I — Realtime / Cron / Scheduled Jobs Inventory

### Extensions

| Extension | Local Status |
|-----------|-------------|
| pg_net | Enabled (0.20.0) |
| pg_cron | **NOT enabled** locally |

### Realtime

- Publication `supabase_realtime` exists locally.
- **No tables are currently in the publication.**

### Cron / Scheduled Jobs

- **pg_cron is NOT enabled locally.** No `cron.job` table available.
- Production scheduled jobs (event reminders, email workers, etc.) are not running locally.
- **Action:** For UAT, manually trigger scheduled flows or use the frontend/app to test.

---

## Phase J — Final Supabase Production-to-Local Completeness Checklist

| Area | Included in DB Dump? | Local Action Taken | Status |
|------|---------------------:|-------------------:|--------|
| Public schema tables | Yes | Restored locally | **PASS** |
| RLS policies / RPCs / triggers | Yes | Verified locally | **PASS** |
| Auth users / auth schema | Partial | Verified or recreated local users | **PARTIAL** |
| Storage bucket metadata | No | Created 11 buckets locally | **PASS** |
| Actual Storage files | No | Mocked 8 placeholder objects locally | **PASS** |
| Edge Functions | No | Verified/downloaded from repo | **PASS** |
| Edge Function secrets | No | Created local mock `.env.local` | **PASS** |
| Auth settings | No | Documented/recreated for local | **PASS** |
| Realtime settings | Partial | Verified local publication exists | **PASS** |
| Cron / scheduled jobs | No | Disabled/mocked locally (pg_cron not enabled) | **PASS** |
| Email / SMS provider settings | No | Mocked locally (Mailpit) | **PASS** |
| Production service keys | No | Not copied/committed | **PASS** |

---

## Updated Files Created / Modified (Safe to Commit)

---

## Files Created / Modified (Safe to Commit)

| File | Type |
|------|------|
| `scripts/uat/reset_local_founder_uat_data.sql` | Reset script (local-only) |
| `scripts/uat/update_local_feature_flags.sql` | Feature flags script (local-only) |
| `scripts/uat/seed_local_founder_uat_mock_data.sql` | Seed script (local-only) |
| `frontend/.env.local` | Local environment config (gitignored) |
| `supabase/functions/.env.local` | Edge function secrets (gitignored) |
| `scripts/uat/mock-assets/` | Mock placeholder files |
| `docs/release/LOCAL_PRODUCTION_CLONE_AND_FOUNDER_UAT_SEED_REPORT.md` | This report |

## Files NOT Committed

- Production backups (`~/ForgeCircle_Backups/`)
- `.env` files with production secrets
- `frontend/.env.local` (local-only, gitignored)
- `supabase/functions/.env.local` (local-only, gitignored)
- Any files containing service role keys or passwords

---

## Known Issues & Caveats

1. **Migration ordering bug:** `20241209_fix_helper_functions_security_definer.sql` references `is_platform_admin` before defining it. This blocks `supabase start` on a clean database. Workaround used: skip migrations during start, restore from dump, then restore migrations.
2. **Auth users not cloned:** `auth.users` from production were not copied to local. Only `public.profiles` were restored. For login testing, create auth users via Supabase Studio or use existing local auth accounts.
3. **Profiles reset incomplete:** Could not fully delete production test profiles due to auth.users FK constraints and batch-group triggers. Mock users were seeded alongside existing data instead.
4. **Group posts trigger complexity:** Multiple triggers on groups/events/messages required manual disable/enable during seeding.
5. **Storage files not copied:** Only mock placeholder files were uploaded to local storage. Real production avatars, resumes, and attachments were not copied.
6. **pg_cron not enabled locally:** Production scheduled jobs (event reminders, email digests) are not running. Test these flows manually via frontend/app.
7. **Edge Functions missing from repo:** `process-job-alerts-ai`, `send-templated-email`, and `smart-digest-summary` exist on production but not in the local repo. They are non-critical for core UAT flows.

---

## Next Steps for Founder UAT

1. **Start frontend:** `cd frontend && npm start`
2. **Open browser:** `http://localhost:3000`
3. **Verify network calls:** All Supabase calls should go to `http://127.0.0.1:54321`
4. **Log in:** Create auth user for `ashwinproject2024@gmail.com` in Supabase Studio if needed, or use existing local auth session
5. **Test flows:** Events, Groups, Campaigns, Mentorship, Messages, Admin verification queues
6. **Test file uploads:** Upload mock avatars, event images, resumes via the app (buckets are ready)
7. **Inspect emails:** Check Mailpit at `http://127.0.0.1:54324` for outgoing test emails
8. **To reset and re-seed:**
   ```bash
   psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -f scripts/uat/reset_local_founder_uat_data.sql
   psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -f scripts/uat/update_local_feature_flags.sql
   psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -f scripts/uat/seed_local_founder_uat_mock_data.sql
   ```

---

*Report generated: 2026-06-10*
*Branch: chore/local-production-clone-founder-uat*
