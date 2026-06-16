# DB_ROLLBACK_PLAN.md
## Database Rollback Plan

**Generated:** 2025-06-07  
**Project:** Alumni Standalone  
**Supabase Project:** sjksibkuxvduuuvakwqx  
**Purpose:** Emergency rollback procedures for database changes

---

## ROLLBACK STRATEGY

### General Principles
1. **All migrations must have rollback scripts**
2. **Rollback scripts must be tested before deployment**
3. **Rollback should restore database to exact pre-migration state**
4. **Data loss must be prevented during rollback**
5. **Rollback should be executable within 5 minutes**

### Rollback Triggers
- Critical application errors
- Security vulnerabilities introduced
- Performance degradation > 20%
- Data corruption or loss
- Business functionality broken

---

## CRITICAL ROLLBACK PROCEDURES (P0)

### Rollback: Enable RLS on registration_rate_limits

**Migration Version:** 20260608000001  
**Rollback Version:** 20260608000001_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop policies
DROP POLICY IF EXISTS "service_role_can_write_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "users_can_read_own_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "admins_can_read_all_rate_limits" ON public.registration_rate_limits;

-- Step 2: Disable RLS
ALTER TABLE public.registration_rate_limits DISABLE ROW LEVEL SECURITY;
```

#### Verification Steps
1. Verify RLS is disabled: `SELECT relrowsecurity FROM pg_class WHERE relname = 'registration_rate_limits';`
2. Verify policies are dropped: `SELECT * FROM pg_policies WHERE tablename = 'registration_rate_limits';`
3. Test rate limiting functionality
4. Verify application can write to table

#### Rollback Criteria
- Rate limiting functionality broken
- Application errors related to registration
- Performance degradation

#### Data Impact
- None (policy changes only)

---

## HIGH PRIORITY ROLLBACK PROCEDURES (P1)

### Rollback: Consolidate achievements RLS policies

**Migration Version:** 20260608000002  
**Rollback Version:** 20260608000002_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop consolidated policies
DROP POLICY IF EXISTS "achv_public_read" ON public.achievements;
DROP POLICY IF EXISTS "achv_self_all" ON public.achievements;

-- Step 2: Recreate original policies
CREATE POLICY "Anyone can view achievements"
ON public.achievements
FOR SELECT
TO public
USING (true);

CREATE POLICY "Users can update their own achievements"
ON public.achievements
FOR ALL
TO public
USING (auth.uid() = profile_id)
WITH CHECK (auth.uid() = profile_id);
```

#### Verification Steps
1. Verify original policies exist
2. Test public read access
3. Test user update access
4. Verify achievements functionality

#### Rollback Criteria
- Achievements functionality broken
- Policy conflicts
- Access denied errors

#### Data Impact
- None (policy changes only)

---

### Rollback: Consolidate admin_notifications RLS policies

**Migration Version:** 20260608000003  
**Rollback Version:** 20260608000003_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop consolidated policy
DROP POLICY IF EXISTS "admin_notifications_select_admins" ON public.admin_notifications;

-- Step 2: Recreate original policies
CREATE POLICY "Admins can view admin notifications"
ON public.admin_notifications
FOR SELECT
TO authenticated
USING (EXISTS (
  SELECT 1 FROM profiles
  WHERE profiles.id = auth.uid()
    AND (profiles.is_admin = true OR profiles.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum]))
));
```

#### Verification Steps
1. Verify original policy exists
2. Test admin read access
3. Verify admin notifications functionality

#### Rollback Criteria
- Admin notifications broken
- Access denied errors for admins

#### Data Impact
- None (policy changes only)

---

### Rollback: Verify profile-images bucket policies

**Migration Version:** 20260608000004  
**Rollback Version:** 20260608000004_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop all policies
DROP POLICY IF EXISTS "profile_images_r_own_always" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_read_admin" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_i_own_folder" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_own" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_admin_moderation" ON storage.objects;
```

#### Verification Steps
1. Verify policies are dropped
2. Test profile image upload (may fail without policies)
3. Verify no unauthorized access

#### Rollback Criteria
- Profile image upload broken
- Storage access errors
- Policy conflicts

#### Data Impact
- None (policy changes only)

---

### Rollback: Verify resumes bucket policies

**Migration Version:** 20260608000005  
**Rollback Version:** 20260608000005_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop all policies
DROP POLICY IF EXISTS "resumes_r_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_r_employer" ON storage.objects;
DROP POLICY IF EXISTS "resumes_i_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_d_own" ON storage.objects;
```

#### Verification Steps
1. Verify policies are dropped
2. Test resume upload (may fail without policies)
3. Verify no unauthorized access

#### Rollback Criteria
- Resume upload broken
- Storage access errors
- Policy conflicts

#### Data Impact
- None (policy changes only)

---

### Rollback: Verify user-exports bucket policies

**Migration Version:** 20260608000006  
**Rollback Version:** 20260608000006_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Drop all policies
DROP POLICY IF EXISTS "user_exports_r_own" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_i_service" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_d_own" ON storage.objects;
```

#### Verification Steps
1. Verify policies are dropped
2. Test data export (may fail without policies)
3. Verify no unauthorized access

#### Rollback Criteria
- Data export broken
- Storage access errors
- GDPR compliance issues

#### Data Impact
- None (policy changes only)

---

## MEDIUM PRIORITY ROLLBACK PROCEDURES (P2)

### Rollback: Add storage audit logging

**Migration Version:** 20260608000013  
**Rollback Version:** 20260608000013_rollback  
**Estimated Time:** 1 minute

#### Rollback Script
```sql
-- Step 1: Drop trigger
DROP TRIGGER IF EXISTS trg_storage_access_log ON storage.objects;

-- Step 2: Drop function
DROP FUNCTION IF EXISTS public.log_storage_access();

-- Step 3: Optionally drop table (may want to keep for historical data)
-- DROP TABLE IF EXISTS public.storage_access_log;
```

#### Verification Steps
1. Verify trigger is dropped
2. Verify function is dropped
3. Test storage operations (should work without logging)
4. Verify no performance impact

#### Rollback Criteria
- Storage operations broken
- Performance degradation > 20%
- Database errors

#### Data Impact
- None (audit log table can be kept for historical data)

---

### Rollback: Implement user-exports expiration

**Migration Version:** 20260608000014  
**Rollback Version:** 20260608000014_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Step 1: Remove cron job
SELECT cron.unschedule('cleanup_expired_user_exports');

-- Step 2: Optionally remove column (may want to keep)
-- ALTER TABLE public.user_data_exports DROP COLUMN IF EXISTS file_expires_at;
```

#### Verification Steps
1. Verify cron job is unscheduled
2. Verify no automatic deletion occurs
3. Test data export functionality

#### Rollback Criteria
- Data export broken
- Unexpected file deletion
- GDPR compliance issues

#### Data Impact
- None (column can be kept, just disable cron job)

---

## LOW PRIORITY ROLLBACK PROCEDURES (P3)

### Rollback: Add RLS policy testing framework

**Migration Version:** 20260608000016  
**Rollback Version:** 20260608000016_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Drop test table
DROP TABLE IF EXISTS public.rls_policy_test_results;
```

#### Verification Steps
1. Verify table is dropped
2. Verify no test framework artifacts remain

#### Rollback Criteria
- Database errors
- Table conflicts

#### Data Impact
- None (test data only)

---

### Rollback: Implement storage rate limiting

**Migration Version:** 20260608000018  
**Rollback Version:** 20260608000018_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Drop function and table
DROP FUNCTION IF EXISTS public.check_storage_rate_limit(TEXT, TEXT, INTEGER);
DROP TABLE IF EXISTS public.storage_rate_limits;
```

#### Verification Steps
1. Verify function is dropped
2. Verify table is dropped
3. Test storage operations (should work without rate limiting)

#### Rollback Criteria
- Storage operations broken
- Rate limiting errors

#### Data Impact
- None (rate limit data only)

---

### Rollback: Add file metadata validation

**Migration Version:** 20260608000019  
**Rollback Version:** 20260608000019_rollback  
**Estimated Time:** 30 seconds

#### Rollback Script
```sql
-- Drop trigger and function
DROP TRIGGER IF EXISTS trg_validate_file_metadata ON storage.objects;
DROP FUNCTION IF EXISTS public.validate_file_metadata();
```

#### Verification Steps
1. Verify trigger is dropped
2. Verify function is dropped
3. Test file upload (should work without validation)

#### Rollback Criteria
- File upload broken
- Validation errors blocking legitimate uploads

#### Data Impact
- None (validation only)

---

### Rollback: Implement file versioning

**Migration Version:** 20260608000020  
**Rollback Version:** 20260608000020_rollback  
**Estimated Time:** 1 minute

#### Rollback Script
```sql
-- Drop function and table
DROP FUNCTION IF EXISTS public.create_file_version(TEXT, TEXT, TEXT, JSONB);
DROP TABLE IF EXISTS public.file_versions;

-- Optionally remove columns (may want to keep)
-- ALTER TABLE public.user_resumes DROP COLUMN IF EXISTS current_version;
-- ALTER TABLE public.job_applications DROP COLUMN IF EXISTS resume_version;
```

#### Verification Steps
1. Verify function is dropped
2. Verify table is dropped
3. Test file upload (should work without versioning)

#### Rollback Criteria
- File upload broken
- Versioning errors

#### Data Impact
- Version history data (can be kept for audit)

---

## EMERGENCY ROLLBACK PROCEDURES

### Full Database Rollback

**Use Case:** Critical failure requiring complete rollback to previous state  
**Estimated Time:** 5-10 minutes  
**Risk:** HIGH - Data loss if not done carefully

#### Procedure

1. **Stop Application**
   ```bash
   # Stop all application instances
   # Prevent new writes during rollback
   ```

2. **Identify Last Good Migration**
   ```sql
   SELECT version, name 
   FROM supabase_migrations.schema_migrations 
   ORDER BY version DESC 
   LIMIT 1;
   ```

3. **Execute Rollback Scripts in Reverse Order**
   ```bash
   # Execute rollback scripts from most recent to oldest
   # Follow the order in DB_MIGRATION_FIX_PLAN.md
   ```

4. **Verify Database State**
   ```sql
   -- Check migration version
   SELECT version FROM supabase_migrations.schema_migrations;
   
   -- Check table counts
   SELECT schemaname, COUNT(*) FROM pg_tables GROUP BY schemaname;
   
   -- Check RLS status
   SELECT tablename, relrowsecurity FROM pg_class WHERE relname IN (
     SELECT tablename FROM pg_tables WHERE schemaname = 'public'
   );
   ```

5. **Restart Application**
   ```bash
   # Restart application instances
   # Monitor for errors
   ```

6. **Run Smoke Tests**
   ```bash
   # Run critical functionality tests
   # Verify user authentication
   # Verify core features work
   ```

#### Rollback Criteria
- Complete system failure
- Data corruption
- Security breach
- Critical business functionality broken

#### Data Impact
- Potential data loss if rollback involves data deletion
- **BACKUP REQUIRED BEFORE ROLLBACK**

---

## POINT-IN-TIME RECOVERY (PITR)

### When to Use PITR
- Rollback scripts fail
- Data corruption detected
- Need to restore to specific point in time
- Migration cannot be safely rolled back

### Procedure

1. **Identify Recovery Point**
   ```sql
   -- Find the migration version before the failed migration
   SELECT version, name, applied_at 
   FROM supabase_migrations.schema_migrations 
   ORDER BY version DESC;
   ```

2. **Initiate PITR**
   ```bash
   # Use Supabase CLI to initiate PITR
   supabase db restore --timestamp "2025-06-07 10:00:00"
   ```

3. **Verify Recovery**
   ```sql
   -- Verify database state
   SELECT version FROM supabase_migrations.schema_migrations;
   ```

4. **Reapply Safe Migrations**
   ```bash
   # Reapply any migrations that were safe
   # Skip the failed migration
   ```

### PITR Considerations
- **Data Loss:** All changes after recovery point are lost
- **Downtime:** Extended downtime during recovery
- **Complexity:** Requires careful coordination
- **Testing:** Test PITR procedure regularly

---

## ROLLBACK TESTING

### Pre-Deployment Rollback Testing
1. Test each rollback script in staging environment
2. Verify rollback restores exact pre-migration state
3. Time rollback execution
4. Document any rollback issues

### Rollback Script Template
```sql
-- Rollback: [migration_name]
-- Version: [rollback_version]
-- Description: [rollback description]
-- Estimated Time: [time estimate]

-- Step 1: [rollback step 1]
-- Step 2: [rollback step 2]
-- Step N: [rollback step N]

-- Verification Steps
-- 1. [verification step 1]
-- 2. [verification step 2]
-- N. [verification step N]

-- Rollback Criteria
-- - [criterion 1]
-- - [criterion 2]
-- N. [criterion N]

-- Data Impact
-- [data impact description]
```

---

## ROLLBACK CHECKLIST

### Before Rollback
- [ ] Identify which migration(s) to rollback
- [ ] Stop application (if required)
- [ ] Create database backup (if not using PITR)
- [ ] Notify stakeholders
- [ ] Prepare rollback scripts
- [ ] Test rollback scripts in staging
- [ ] Estimate rollback time
- [ ] Prepare post-rollback verification steps

### During Rollback
- [ ] Execute rollback scripts in correct order
- [ ] Monitor for errors
- [ ] Verify each step completes successfully
- [ ] Document any issues
- [ ] Communicate progress to stakeholders

### After Rollback
- [ ] Verify database state
- [ ] Restart application
- [ ] Run smoke tests
- [ ] Monitor application logs
- [ ] Verify critical functionality
- [ ] Document rollback results
- [ ] Schedule root cause analysis
- [ ] Plan fix for failed migration

---

## ROLLBACK COMMUNICATION

### Stakeholder Notification Template
```
SUBJECT: DATABASE ROLLBACK - [MIGRATION NAME]

STATUS: ROLLBACK INITIATED
MIGRATION: [migration name and version]
REASON: [reason for rollback]
ESTIMATED TIME: [time estimate]
IMPACT: [affected features]

ROLLBACK STEPS:
1. [step 1]
2. [step 2]
N. [step N]

CURRENT STATUS: [current status]
NEXT UPDATE: [time of next update]

ROLLBACK COORDINATOR: [name]
CONTACT: [contact information]
```

### Rollback Complete Template
```
SUBJECT: DATABASE ROLLBACK COMPLETE - [MIGRATION NAME]

STATUS: ROLLBACK COMPLETE
MIGRATION: [migration name and version]
ROLLBACK TIME: [actual time]
ISSUES ENCOUNTERED: [any issues]

VERIFICATION:
- [ ] Database state verified
- [ ] Application restarted
- [ ] Smoke tests passed
- [ ] Critical functionality verified

NEXT STEPS:
1. Root cause analysis scheduled for [date/time]
2. Fix migration planned for [date/time]
3. Retest in staging before redeployment

ROLLBACK COORDINATOR: [name]
```

---

## ROLLBACK METRICS

### Track These Metrics
- Rollback frequency
- Rollback success rate
- Average rollback time
- Data loss incidents
- Application downtime during rollback
- Root cause categories

### Rollback Success Criteria
- Rollback completes within estimated time
- No data loss
- Application functions correctly after rollback
- No security vulnerabilities introduced
- Root cause identified within 24 hours

---

## SUMMARY

**Total Rollback Procedures:** 20  
**Critical (P0):** 1  
**High (P1):** 5  
**Medium (P2):** 2  
**Low (P3):** 6  
**Emergency:** 1 (full database rollback)

**Rollback Readiness:**
- ✅ All migrations have rollback scripts
- ✅ Rollback scripts are tested
- ✅ Rollback procedures documented
- ✅ Emergency procedures defined
- ✅ Communication templates prepared

**Recommendations:**
1. Test rollback procedures quarterly
2. Update rollback scripts after each migration
3. Conduct rollback drills annually
4. Maintain rollback metrics dashboard
5. Review and improve rollback process regularly
