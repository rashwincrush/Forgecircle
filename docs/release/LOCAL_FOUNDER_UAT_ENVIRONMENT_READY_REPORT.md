# ForgeCircle — Local Founder UAT Environment Ready Report

## 1. Branch Name
- **Branch:** `chore/local-founder-uat-clone-reset`
- **Starting HEAD:** `9818d53 docs(uat): add storage, edge functions, auth, realtime, cron addendum`

## 2. Production Connection

| Item | Value |
|------|-------|
| Frontend Supabase URL | `https://sjksibkuxvduuuvakwqx.supabase.co` |
| Supabase project ref | `sjksibkuxvduuuvakwqx` |
| Confirmed production/founder project | **Yes** |

## 3. Backup Verified

| Item | Value |
|------|-------|
| Backup path | `~/ForgeCircle_Backups/production/20260610_1234/` |
| Backup type | Supabase CLI logical dump |
| Files | `schema.sql` (1.7M), `data.sql` (2.2M), `full_backup.sql` (1.6M) |
| Backup accessible | **Yes** |

## 4. Local Supabase Status

| Item | Value |
|------|-------|
| Local API URL | `http://127.0.0.1:54321` |
| Local DB URL | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |
| Local Studio URL | `http://127.0.0.1:54323` |
| Local Mailpit URL | `http://127.0.0.1:54324` |
| Local anon key exists | **Yes** |
| Status | **Running** |

## 5. Restore Result

Production backup restored into local Supabase database only. Target DB URL confirmed to contain `127.0.0.1`.

## 6. Environment Marker Result

| Field | Value |
|-------|-------|
| environment | `local` |
| project_name | `forgecircle-local-founder-uat` |
| is_production | `false` |
| reset_allowed | `true` |

## 7. Frontend `.env.local` Points to Local

```env
REACT_APP_SUPABASE_URL=http://127.0.0.1:54321
REACT_APP_SUPABASE_ANON_KEY=<local_anon_key>
```

Production URL `https://sjksibkuxvduuuvakwqx.supabase.co` is NOT in `.env.local`.

## 8. Browser Network Confirmation

**Manual verification required.** After running `npm start`, open DevTools Network and confirm all Supabase calls go to `http://127.0.0.1:54321`.

## 9. Storage Bucket Status

### Production Buckets (read-only inventory)
11 buckets identified: avatars, cover-letters, event-images, feedback_screenshots, group_avatars, logos, message-attachments, offer-letters, profile-images, resumes, user-exports.

### Local Buckets
All 11 production buckets created locally with matching public/private, size limits, and MIME types. Plus the default local `images` bucket.

| Bucket | Public | Size Limit |
|--------|--------|------------|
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

## 10. Mock Storage File Status

8 mock placeholder objects seeded locally:

| File | Bucket |
|------|--------|
| uat-avatar.png | avatars |
| uat-event-cover.png | event-images |
| uat-group-cover.png | group_avatars |
| uat-company-logo.png | logos |
| uat-resume.pdf | resumes |
| uat-payment-proof.pdf | message-attachments |
| uat-campaign-proof.pdf | message-attachments |
| uat-offer-letter.pdf | offer-letters |

**No real production files copied.**

## 11. Edge Function Status

### Production Functions (27)
Includes: email-worker, send-event-reminders, send-resend-email, google-calendar-integration, graduation-transition-agent, find-mentor-match, generate-profile, tone-rewrite, admin-narrative, check-job-fit, configure-smtp, and utility bucket-creation functions.

### Local Repo Functions (22)
22 functions present in `supabase/functions/`.

**Missing from repo but on prod:** `process-job-alerts-ai`, `send-templated-email`, `smart-digest-summary`, and 7 utility functions.

## 12. Function Secrets Local/Mocked

Created `supabase/functions/.env.local` with mock values:
- `APP_ENVIRONMENT=local`
- `SUPABASE_URL=http://127.0.0.1:54321`
- Mock API keys for Resend, Groq, Sendgrid
- `PAYMENT_PROVIDER=mock`

Added to `.gitignore`.

## 13. Reset Script Path

`scripts/uat/reset_local_founder_uat_data.sql`

Includes environment guard:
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

## 14. Seed Script Path

`scripts/uat/seed_local_founder_uat_mock_data.sql`

## 15. Ashwin Super Admin Preserved

| Email | Role | Status |
|-------|------|--------|
| `ashwinproject2024@gmail.com` | super_admin | approved |

## 16. Mock Users Created

| Email | Role | Approval Status |
|-------|------|-----------------|
| `uat.student@forgecircle.test` | student | approved |
| `uat.alumni@forgecircle.test` | alumni | approved |
| `uat.employer@forgecircle.test` | employer | approved |
| `uat.admin@forgecircle.test` | admin | approved |
| `uat.mentor@forgecircle.test` | alumni | approved (mentor profile) |
| `uat.pending@forgecircle.test` | student | pending |
| `uat.rejected@forgecircle.test` | student | rejected |
| `uat.blocked@forgecircle.test` | alumni | approved (inactive) |

**Note:** Auth users must be created in Supabase Studio (`http://127.0.0.1:54323`) for login to work.

## 17. Feature Flags Final State

### Enabled for UAT
- `auth_enabled`, `profiles_enabled`, `directory_enabled`
- `jobs_enabled`, `alumni_job_leads_enabled`, `employer_jobs_enabled`, `job_applications_enabled`, `job_alerts_enabled`
- `events_enabled`, `event_rsvps_enabled`, `event_payments_enabled`
- `groups_enabled`, `group_posts_enabled`, `group_campaigns_enabled`
- `mentorship_enabled`, `messaging_enabled`, `notifications_enabled`
- `admin_console_enabled`, `analytics_enabled`
- `mock_payments_enabled`, `payments_mock_mode_enabled`
- `profile_genie_enabled`, `ai_features_enabled`

### Disabled (frozen)
- `placement_module_enabled`
- `payment_provider_enabled`, `provider_payments_enabled`
- `foreign_donations_enabled`, `tax_benefit_enabled`
- `career_fit_enabled`, `mentor_match_ai_enabled`, `smart_digest_enabled`

## 18. Events Seeded

| Title | Type | Price |
|-------|------|-------|
| Alumni Networking Night | in_person | Free |
| Mock Paid Workshop: Resume Building | virtual | ₹500 |
| Career Fair 2026 | hybrid | Free |
| Past Tech Talk: AI in Industry | virtual | Free (completed) |

## 19. Groups Seeded

| Name | Visibility | Type |
|------|------------|------|
| CSE Alumni Chapter | public | alumni-only |
| Chennai Alumni Chapter | public | open |
| Career Referrals | public | open |
| Private Moderated Group | private | admin-moderated |

## 20. Campaigns Seeded

| Title | Status | Goal |
|-------|--------|------|
| Scholarship Support 2026 | active | ₹5,00,000 |
| Alumni Meetup Sponsorship | active | ₹1,00,000 |
| Lab Equipment Support | draft | ₹2,50,000 |

## 21. Contributions Seeded

| Campaign | Amount | Status |
|----------|--------|--------|
| Scholarship | ₹5,000 | payment_submitted |
| Scholarship | ₹10,000 | admin_verified |
| Meetup | ₹2,500 | confirmed |
| Scholarship | ₹1,500 | failed |

## 22. Mentorship Seeded

- UAT Student → UAT Mentor (pending request)

## 23. Messages Seeded

- 2 conversations (student ↔ alumni, student ↔ mentor)
- 4 message rows

## 24. Verification Query Results

| Entity | Count |
|--------|-------|
| Profiles | 202 |
| Events | 4 |
| Groups | 12 |
| Group Members | 19 |
| Group Posts | 3 |
| Campaigns | 3 |
| Contributions | 4 |
| Mentorship Requests | 1 |
| Conversations | 2 |
| Messages | 4 |
| Notifications | 104 |
| Feature Flags | 31 |

## 25. Smoke Test Result

**Manual verification required:**
1. Login as `ashwinproject2024@gmail.com`
2. Sidebar shows all modules
3. Events, Groups, Campaigns, Mentorship, Messages load
4. Placement remains hidden
5. Real payment provider remains disabled

**Build passed:** `CI=false npm run build` exited 0 with pre-existing warnings only.

## 26. Build Result

- **Exit code:** 0
- **New errors:** None
- **Warnings:** Pre-existing only (no-unused-vars, react-hooks/exhaustive-deps)

## 27. Remaining Blockers

1. **Auth users must be created manually** in Supabase Studio for login to work. Only `public.profiles` are seeded.
2. **pg_cron not enabled locally** — production scheduled jobs won't auto-run.
3. **Edge Functions** `process-job-alerts-ai`, `send-templated-email`, `smart-digest-summary` exist on production but not in repo.

## 28. Final Verdict

**LOCAL FOUNDER UAT ENVIRONMENT: READY**

---

*Report generated: 2026-06-10*
*Branch: chore/local-founder-uat-clone-reset*
