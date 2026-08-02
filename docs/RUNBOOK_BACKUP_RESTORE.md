# Backup & Restore Runbook

**Repository:** Alumni-Standalone-CLEAN-RESCUE  
**Last Updated:** 2026-06-17  
**Owner:** Founder / DevOps  
**Severity:** P2 — Required before any production deployment

---

## 1. Purpose

This runbook describes how to create backups and restore the ForgeCircle Alumni Platform from data loss events.

---

## 2. Supabase Database Backups

### 2.1 Automatic Backups (PITR)
- **Supabase Pro+ plans** include Point-in-Time Recovery (PITR)
- Backups are continuous — you can restore to any point in the retention window
- Check your plan: [Supabase Dashboard → Project Settings → Billing]

### 2.2 Manual Backup (Recommended before major releases)
```bash
# Install Supabase CLI if not already installed
npm install -g supabase

# Login
supabase login

# Link your project
supabase link --project-ref $SUPABASE_PROJECT_REF

# Full schema + data dump
supabase db dump --file backup_$(date +%Y%m%d_%H%M%S).sql

# Schema-only dump (for migrations)
supabase db dump --schema-only --file schema_backup_$(date +%Y%m%d_%H%M%S).sql

# Data-only dump (for seed data)
supabase db dump --data-only --file data_backup_$(date +%Y%m%d_%H%M%S).sql
```

### 2.3 Automated Backup via GitHub Actions
Add to `.github/workflows/backup.yml`:
```yaml
name: Daily Backup
on:
  schedule:
    - cron: '0 2 * * *' # 2 AM UTC daily
jobs:
  backup:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: supabase/setup-cli@v1
      - run: supabase db dump --file backup_${{ github.run_id }}.sql
      - uses: actions/upload-artifact@v4
        with:
          name: backup-${{ github.run_id }}
          path: backup_*.sql
          retention-days: 30
```

---

## 3. Storage Backups (Images, Documents, Resumes)

### 3.1 Supabase Storage
- Supabase does **not** automatically backup Storage buckets
- For critical data, use **S3 sync** or R2:

```bash
# Using aws-cli with Supabase S3-compatible API
aws configure set aws_access_key_id $STORAGE_ACCESS_KEY
aws configure set aws_secret_access_key $STORAGE_SECRET_KEY
aws s3 sync s3://$BUCKET_NAME ./storage-backup --endpoint-url $STORAGE_ENDPOINT
```

### 3.2 Critical Buckets
| Bucket | Contents | Priority |
|--------|----------|----------|
| `resumes` | Job applicant resumes | HIGH |
| `event-images` | Event photos | MEDIUM |
| `news-images` | News article images | MEDIUM |
| `offer-letters` | Employer offer letters | HIGH |
| `message-attachments` | DM attachments | LOW |
| `group-documents` | Group shared files | MEDIUM |

---

## 4. Restore Procedures

### 4.1 Full Database Restore (from dump)
```bash
# WARNING: This will overwrite current data. Run only in emergency.
# 1. Pause frontend (set maintenance mode in Vercel if needed)
# 2. Restore from dump
psql $SUPABASE_DB_URL -f backup_YYYYMMDD_HHMMSS.sql

# 3. Verify data integrity
supabase db lint

# 4. Resume frontend
```

### 4.2 Partial Table Restore
If only one table is corrupted:
```sql
-- 1. Create temp table from backup file (import via SQL Editor)
CREATE TABLE public.profiles_backup AS SELECT * FROM public.profiles;

-- 2. Replace corrupted rows
UPDATE public.profiles p
SET corrupted_column = b.corrupted_column
FROM public.profiles_backup b
WHERE p.id = b.id;

-- 3. Drop temp table
DROP TABLE public.profiles_backup;
```

### 4.3 User Data Recovery (GDPR-related)
If a user requests restoration after accidental deletion:
```sql
-- Check audit logs for deleted data
SELECT * FROM public.audit_logs
WHERE target_id = 'user-uuid-here'
  AND action = 'deleted'
ORDER BY created_at DESC;

-- If soft-delete only (is_deleted flag), restore:
UPDATE public.profiles
SET is_deleted = false,
    email = REPLACE(email, '.deleted.', '@'), -- restore original email
    updated_at = now()
WHERE id = 'user-uuid-here';
```

---

## 5. Disaster Recovery Scenarios

| Scenario | Recovery Method | RTO | RPO |
|----------|----------------|-----|-----|
| Bad migration | Reverse migration + redeploy | 15 min | 0 |
| Data corruption (small) | PITR to point before corruption | 30 min | < 1 hour |
| Data corruption (large) | Full restore from dump | 2 hours | Last manual backup |
| Complete project loss | Restore dump to new Supabase project | 4 hours | Last manual backup |
| Storage bucket loss | S3/R2 sync restore | 1 hour | Last sync |

---

## 6. Verification After Restore

- [ ] Login works for all roles (student, alumni, employer, admin, super_admin)
- [ ] Dashboard loads without errors
- [ ] Critical flows: job apply, event RSVP, group join, mentorship request
- [ ] Admin console loads
- [ ] Analytics dashboard shows expected data
- [ ] Storage signed URLs are valid
- [ ] No Sentry errors for 30 minutes post-restore

---

*Generated with ForgeRouter V4 | Evidence-based | Do not modify without review*
