# E2E Cleanup Manual Validation Checklist

**Purpose:** Manual validation steps to ensure E2E cleanup script works correctly and safely

**Last Updated:** 2025-06-05

---

## Pre-Cleanup Checklist

### 1. Environment Verification

- [ ] **Confirm environment is NOT production**
  - Check environment name in Supabase dashboard
  - Verify URL is not production URL
  - Check database name/identifier

- [ ] **Take database backup**
  - Create manual backup via Supabase dashboard
  - Or use pg_dump: `pg_dump -h <host> -U <user> -d <database> > backup_before_cleanup.sql`

- [ ] **Verify E2E run ID**
  - Confirm run ID format: `e2e_test_YYYYMMDD_XXX`
  - Check run ID exists in database
  - Note down run ID for reference

- [ ] **Check current database state**
  - Run verification script before cleanup
  - Document current record counts
  - Note any existing issues

---

## Pre-Cleanup Validation Queries

### Check E2E Data Exists

```sql
-- Check if E2E data exists for the run ID
SELECT 
  'notifications' as table_name, COUNT(*) as count FROM public.notifications WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_messages', COUNT(*) FROM public.dm_messages WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_participants', COUNT(*) FROM public.dm_participants WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_threads', COUNT(*) FROM public.dm_threads WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'event_feedback', COUNT(*) FROM public.event_feedback WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'event_attendees', COUNT(*) FROM public.event_attendees WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'events', COUNT(*) FROM public.events WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'job_applications', COUNT(*) FROM public.job_applications WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'job_alerts', COUNT(*) FROM public.job_alerts WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'jobs', COUNT(*) FROM public.jobs WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'group_memberships', COUNT(*) FROM public.group_memberships WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'groups', COUNT(*) FROM public.groups WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'mentorship_relationships', COUNT(*) FROM public.mentorship_relationships WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'mentorship_requests', COUNT(*) FROM public.mentorship_requests WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'connections', COUNT(*) FROM public.connections WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'profiles', COUNT(*) FROM public.profiles WHERE e2e_run_id = 'YOUR_RUN_ID';
```

### Check Legitimate Data Count

```sql
-- Count legitimate data (without e2e_run_id)
SELECT 
  'profiles' as table_name, COUNT(*) as count FROM public.profiles WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'events', COUNT(*) FROM public.events WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'jobs', COUNT(*) FROM public.jobs WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'groups', COUNT(*) FROM public.groups WHERE e2e_run_id IS NULL;
```

---

## Cleanup Execution

### Step 1: Dry Run

- [ ] **Run dry run first**
  ```sql
  SELECT * FROM cleanup_e2e_dry_run('YOUR_RUN_ID');
  ```

- [ ] **Review dry run results**
  - Check which tables will be affected
  - Verify record counts look reasonable
  - Ensure no unexpected tables are included

- [ ] **Document dry run results**
  - Note total records to be deleted
  - Note any warnings or errors
  - Save output for comparison

---

### Step 2: Test with Rollback

- [ ] **Run cleanup with rollback**
  ```sql
  SELECT * FROM cleanup_e2e_test('YOUR_RUN_ID');
  ```

- [ ] **Verify rollback worked**
  - Check that data still exists after rollback
  - Run pre-cleanup validation queries again
  - Confirm counts match pre-cleanup state

- [ ] **Document test results**
  - Note any errors during test
  - Confirm rollback completed successfully
  - Verify no data was actually deleted

---

### Step 3: Actual Cleanup

- [ ] **Final confirmation**
  - Re-verify environment is NOT production
  - Re-verify run ID is correct
  - Re-verify backup exists

- [ ] **Run actual cleanup**
  ```sql
  SELECT * FROM cleanup_e2e_data('YOUR_RUN_ID', false, false);
  ```

- [ ] **Monitor execution**
  - Watch for errors during execution
  - Note execution time
  - Check each table deletion count

- [ ] **Document cleanup results**
  - Save complete output
  - Note total records deleted
  - Note any warnings or errors

---

## Post-Cleanup Validation

### Step 4: Run Verification Script

- [ ] **Run full verification**
  ```sql
  SELECT * FROM verify_e2e_cleanup('YOUR_RUN_ID');
  ```

- [ ] **Check for failures**
  ```sql
  SELECT * FROM verify_e2e_cleanup_failures('YOUR_RUN_ID');
  ```

- [ ] **Document verification results**
  - Note all check results
  - Note any failures
  - Save verification output

---

### Step 5: Manual Validation Queries

### Verify E2E Data Gone

```sql
-- Verify no E2E data remains
SELECT 
  'notifications' as table_name, COUNT(*) as count FROM public.notifications WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_messages', COUNT(*) FROM public.dm_messages WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_participants', COUNT(*) FROM public.dm_participants WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'dm_threads', COUNT(*) FROM public.dm_threads WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'event_feedback', COUNT(*) FROM public.event_feedback WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'event_attendees', COUNT(*) FROM public.event_attendees WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'events', COUNT(*) FROM public.events WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'job_applications', COUNT(*) FROM public.job_applications WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'job_alerts', COUNT(*) FROM public.job_alerts WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'jobs', COUNT(*) FROM public.jobs WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'group_memberships', COUNT(*) FROM public.group_memberships WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'groups', COUNT(*) FROM public.groups WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'mentorship_relationships', COUNT(*) FROM public.mentorship_relationships WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'mentorship_requests', COUNT(*) FROM public.mentorship_requests WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'connections', COUNT(*) FROM public.connections WHERE e2e_run_id = 'YOUR_RUN_ID'
UNION ALL
SELECT 'profiles', COUNT(*) FROM public.profiles WHERE e2e_run_id = 'YOUR_RUN_ID';
```

**Expected Result:** All counts should be 0

---

### Verify Legitimate Data Intact

```sql
-- Verify legitimate data (without e2e_run_id) still exists
SELECT 
  'profiles' as table_name, COUNT(*) as count FROM public.profiles WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'events', COUNT(*) FROM public.events WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'jobs', COUNT(*) FROM public.jobs WHERE e2e_run_id IS NULL
UNION ALL
SELECT 'groups', COUNT(*) FROM public.groups WHERE e2e_run_id IS NULL;
```

**Expected Result:** Counts should match pre-cleanup legitimate data counts

---

### Verify No Orphaned Records

```sql
-- Check for orphaned records
SELECT 'orphaned notifications' as check_name, COUNT(*) as count 
FROM public.notifications n 
LEFT JOIN public.profiles p ON n.recipient_id = p.id 
WHERE p.id IS NULL
UNION ALL
SELECT 'orphaned dm_messages', COUNT(*) 
FROM public.dm_messages m 
LEFT JOIN public.dm_threads t ON m.thread_id = t.id 
WHERE t.id IS NULL
UNION ALL
SELECT 'orphaned event_attendees', COUNT(*) 
FROM public.event_attendees ea 
LEFT JOIN public.events e ON ea.event_id = e.id 
WHERE e.id IS NULL
UNION ALL
SELECT 'orphaned job_applications', COUNT(*) 
FROM public.job_applications ja 
LEFT JOIN public.jobs j ON ja.job_id = j.id 
WHERE j.id IS NULL
UNION ALL
SELECT 'orphaned group_memberships', COUNT(*) 
FROM public.group_memberships gm 
LEFT JOIN public.groups g ON gm.group_id = g.id 
WHERE g.id IS NULL
UNION ALL
SELECT 'orphaned mentorship_relationships', COUNT(*) 
FROM public.mentorship_relationships mr 
LEFT JOIN public.mentorship_requests mreq ON mr.mentorship_request_id = mreq.id 
WHERE mreq.id IS NULL;
```

**Expected Result:** All counts should be 0

---

### Verify Profile Flags Cleared

```sql
-- Verify e2e_run_id cleared from profiles
SELECT COUNT(*) as profiles_with_flag 
FROM public.profiles 
WHERE e2e_run_id = 'YOUR_RUN_ID';
```

**Expected Result:** Count should be 0

---

### Verify Auth Users Metadata Cleared

```sql
-- Verify e2e_run_id cleared from auth.users metadata
SELECT COUNT(*) as users_with_flag 
FROM auth.users 
WHERE raw_user_meta_data->>'e2e_run_id' = 'YOUR_RUN_ID';
```

**Expected Result:** Count should be 0

---

### Verify auth.users Not Deleted

```sql
-- Verify auth.users were NOT deleted
SELECT COUNT(*) as total_users 
FROM auth.users;
```

**Expected Result:** Count should be > 0 (users still exist)

---

## Post-Cleanup Checklist

### Data Integrity Checks

- [ ] **All E2E data removed**
  - All tables show 0 records for the run ID
  - Profile flags cleared
  - Auth user metadata cleared

- [ ] **No legitimate data deleted**
  - Legitimate data counts match pre-cleanup
  - No unexpected data loss
  - Production users unaffected

- [ ] **No orphaned records**
  - All foreign key relationships intact
  - No orphaned child records
  - Referential integrity maintained

- [ ] **auth.users intact**
  - No auth.users deleted
  - Only metadata cleared
  - Users can still log in

---

### Application Verification

- [ ] **Test application login**
  - Log in as a legitimate user
  - Verify profile loads correctly
  - Check no errors in UI

- [ ] **Test key features**
  - Browse directory
  - View jobs
  - Check notifications
  - Test messaging

- [ ] **Check for errors**
  - Review application logs
  - Check for database errors
  - Monitor for unexpected behavior

---

### Documentation

- [ ] **Document cleanup results**
  - Save all SQL outputs
  - Note execution time
  - Record any issues

- [ ] **Update run logs**
  - Log cleanup completion
  - Note run ID cleaned
  - Record timestamp

- [ ] **Archive backup**
  - Keep backup for required retention period
  - Label backup with run ID
  - Store in secure location

---

## Rollback Procedures

### If Cleanup Failed

1. **Stop immediately**
   - Do not proceed with further operations
   - Document the failure point
   - Note error messages

2. **Restore from backup**
   ```bash
   psql -h <host> -U <user> -d <database> < backup_before_cleanup.sql
   ```

3. **Verify restore**
   - Run pre-cleanup validation queries
   - Confirm data matches pre-cleanup state
   - Test application functionality

4. **Investigate failure**
   - Review error logs
   - Check database constraints
   - Verify run ID format
   - Test with rollback mode again

---

## Troubleshooting

### Issue: Foreign Key Constraint Violation

**Symptom:** Error during cleanup about foreign key constraint

**Solution:**
1. Check deletion order in script
2. Verify child tables deleted before parent tables
3. Check for circular dependencies
4. Add ON DELETE CASCADE if appropriate

---

### Issue: Run ID Not Found

**Symptom:** No records deleted, script reports 0 records

**Solution:**
1. Verify run ID is correct
2. Check run ID format (must start with `e2e_`)
3. Run pre-cleanup validation queries
4. Check if data was already cleaned

---

### Issue: Orphaned Records After Cleanup

**Symptom:** Verification finds orphaned records

**Solution:**
1. Check foreign key constraints
2. Verify deletion order
3. Add cleanup for orphaned records
4. Consider adding ON DELETE CASCADE

---

### Issue: Legitimate Data Deleted

**Symptom:** Production data missing after cleanup

**Solution:**
1. **STOP IMMEDIATELY**
2. Restore from backup
3. Investigate cause
4. Fix script before retry
5. Add additional safety checks

---

## Safety Reminders

### NEVER Run on Production Without:
- [ ] Explicit approval from database owner
- [ ] Recent backup verified
- [ ] Dry run completed successfully
- [ ] Test with rollback completed successfully
- [ ] Full verification plan in place

### ALWAYS:
- [ ] Verify environment before running
- [ ] Use dry run first
- [ ] Test with rollback before actual cleanup
- [ ] Run verification after cleanup
- [ ] Document everything

### IF UNCERTAIN:
- [ ] Stop and ask for review
- [ ] Get second opinion
- [ ] Test on staging first
- [ ] Do not proceed until confident

---

## Contact Information

**Database Owner:** [Fill in]
**On-Call DBA:** [Fill in]
**Emergency Contact:** [Fill in]

**Support Channels:**
- Slack: #database-support
- Email: dba@example.com
- Pager: [Fill in]

---

## Change Log

| Date | Version | Changes | Author |
|------|---------|---------|--------|
| 2025-06-05 | 1.0 | Initial version | System |
