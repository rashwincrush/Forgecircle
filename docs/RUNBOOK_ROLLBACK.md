# Deployment Rollback Runbook

**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Last Updated:** 2026-06-17  
**Owner:** Founder / DevOps  
**Severity:** P2 — Required before any production deployment

---

## 1. Purpose

This runbook describes how to safely roll back a bad deployment for both the **Vercel frontend** and the **Supabase backend**.

---

## 2. Vercel Frontend Rollback

### 2.1 Identify the Bad Deployment
1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Select the `alumni-standalone` project
3. Open the **Deployments** tab
4. Find the deployment that introduced the issue (check commit hash / timestamp)

### 2.2 Immediate Rollback
1. Click the **previous stable deployment** (the one before the bad one)
2. Click **Promote to Production**
3. Confirm — this takes ~30 seconds to propagate globally

### 2.3 Rollback via CLI (if dashboard is inaccessible)
```bash
# Install Vercel CLI if not already installed
npm i -g vercel

# List deployments
vercel --token $VERCEL_TOKEN ls alumni-standalone

# Promote a specific deployment by ID
vercel --token $VERCEL_TOKEN promote <deployment-id>
```

### 2.4 Environment Variable Rollback
If the issue was caused by a bad env variable change:
1. Go to **Project Settings → Environment Variables**
2. Revert to the previous value
3. **Redeploy** the last stable commit to apply

---

## 3. Supabase Backend Rollback

### 3.1 Schema Rollback (Migrations)
Supabase migrations are **forward-only**. To rollback schema changes:

1. **Identify the bad migration** in `supabase/migrations/`
2. **Write a reverse migration** that undoes the change:
   ```sql
   -- Example: if a migration added a column
   ALTER TABLE public.some_table DROP COLUMN IF EXISTS new_column;
   ```
3. **Apply via Supabase SQL Editor** or CLI:
   ```bash
   supabase db push
   ```

### 3.2 Data Rollback (PITR — Point-in-Time Recovery)
If data corruption occurred:

1. Go to [Supabase Dashboard](https://app.supabase.com) → Project → Backups
2. **PITR is available for Pro+ plans**
3. Select a restore point **before** the bad deployment
4. Initiate restore — this creates a new project; you must update the frontend env vars

### 3.3 Emergency: Restore from Manual Backup
```bash
# Export current schema (for reference)
supabase db dump --data-only --file backup_$(date +%Y%m%d_%H%M%S).sql

# If you have a pre-deployment dump file
psql $SUPABASE_DB_URL -f backup_stable.sql
```

---

## 4. Feature Flag Kill Switch

If a specific feature is broken but the rest of the app is fine:

1. Go to **Supabase SQL Editor**
2. Run:
   ```sql
   UPDATE public.feature_flags
   SET enabled = false
   WHERE key = 'broken_feature_key';
   ```
3. The frontend checks `feature_flags` on load — refresh the page to disable the feature

### Available Kill-Switch Flags
| Flag | Feature |
|------|---------|
| `events_enabled` | Events module |
| `jobs_enabled` | Job portal |
| `mentorship_enabled` | Mentorship |
| `groups_enabled` | Groups |
| `messaging_enabled` | Messaging |
| `news_enabled` | News |
| `alumni_giving_enabled` | Alumni Giving |
| `notifications_enabled` | Notifications |
| `admin_console_enabled` | Admin console |
| `directory_enabled` | Directory |

---

## 5. Communication Checklist

- [ ] **Customer-facing status:** Post in admin Slack / WhatsApp group
- [ ] **Notify affected customers** if data loss occurred
- [ ] **Create incident ticket** in support tracker
- [ ] **Schedule post-mortem** within 48 hours

---

## 6. Rollback Verification

After rollback:
1. [ ] Smoke test login
2. [ ] Smoke test dashboard load
3. [ ] Smoke test critical user flows (jobs, events, directory)
4. [ ] Check Sentry for error spike resolution
5. [ ] Verify database connectivity

---

*Generated with ForgeRouter V4 | Evidence-based | Do not modify without review*
