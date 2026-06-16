# DB_MIGRATION_FIX_PLAN.md
## Database Migration Fix Plan

**Generated:** 2025-06-07  
**Project:** Alumni Standalone  
**Supabase Project:** sjksibkuxvduuuvakwqx  
**Total Issues Identified:** 1 CRITICAL, 5 HIGH, 8 MEDIUM, 6 LOW

---

## CRITICAL ISSUES (P0)

### Issue 1: RLS Disabled on registration_rate_limits Table

**Severity:** CRITICAL  
**Impact:** Complete exposure of rate limiting data to anon and authenticated roles  
**Table:** `public.registration_rate_limits`  
**Current State:** RLS DISABLED

#### Migration Plan

```sql
-- Migration: enable_rls_on_registration_rate_limits
-- Version: 20260608000001
-- Description: Enable RLS on registration_rate_limits table and add policies

-- Step 1: Enable RLS
ALTER TABLE public.registration_rate_limits ENABLE ROW LEVEL SECURITY;

-- Step 2: Create policy for service role to insert/update rate limits
CREATE POLICY "service_role_can_write_rate_limits"
ON public.registration_rate_limits
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

-- Step 3: Create policy for authenticated users to read own rate limits
CREATE POLICY "users_can_read_own_rate_limits"
ON public.registration_rate_limits
FOR SELECT
TO authenticated
USING (email_lower = lower(auth.email()));

-- Step 4: Create policy for admins to read all rate limits
CREATE POLICY "admins_can_read_all_rate_limits"
ON public.registration_rate_limits
FOR SELECT
TO authenticated
USING (app_is_admin());
```

#### Rollback Plan

```sql
-- Rollback: disable_rls_on_registration_rate_limits
-- Version: 20260608000001_rollback

-- Step 1: Drop policies
DROP POLICY IF EXISTS "service_role_can_write_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "users_can_read_own_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "admins_can_read_all_rate_limits" ON public.registration_rate_limits;

-- Step 2: Disable RLS
ALTER TABLE public.registration_rate_limits DISABLE ROW LEVEL SECURITY;
```

#### Testing Plan
1. Verify anon role cannot read table
2. Verify authenticated user can read own rate limits
3. Verify admin can read all rate limits
4. Verify service role can write rate limits
5. Verify rate limiting functionality still works

#### Deployment Notes
- **Risk:** LOW - This is a security hardening change
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** Yes (security change)

---

## HIGH PRIORITY ISSUES (P1)

### Issue 1: Duplicate RLS Policies on achievements Table

**Severity:** HIGH  
**Impact:** Maintenance complexity, potential policy conflicts  
**Table:** `public.achievements`  
**Current State:** Has duplicate policies ("Anyone can view achievements" and "achv_public_read")

#### Migration Plan

```sql
-- Migration: consolidate_achievements_rls_policies
-- Version: 20260608000002
-- Description: Consolidate duplicate RLS policies on achievements table

-- Step 1: Drop duplicate policy
DROP POLICY IF EXISTS "Anyone can view achievements" ON public.achievements;

-- Step 2: Drop duplicate policy
DROP POLICY IF EXISTS "Users can update their own achievements" ON public.achievements;

-- Step 3: Ensure consolidated policies exist
CREATE POLICY IF NOT EXISTS "achv_public_read"
ON public.achievements
FOR SELECT
TO public
USING (true);

CREATE POLICY IF NOT EXISTS "achv_self_all"
ON public.achievements
FOR ALL
TO authenticated
USING (profile_id = auth.uid())
WITH CHECK (profile_id = auth.uid());
```

#### Rollback Plan

```sql
-- Rollback: restore_achievements_duplicate_policies
-- Version: 20260608000002_rollback

-- Step 1: Recreate original policies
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

#### Testing Plan
1. Verify public can still read achievements
2. Verify users can update own achievements
3. Verify no policy conflicts
4. Verify RLS policy count is correct

#### Deployment Notes
- **Risk:** LOW - Policy consolidation
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 2: Duplicate RLS Policies on admin_notifications Table

**Severity:** HIGH  
**Impact:** Maintenance complexity, potential policy conflicts  
**Table:** `public.admin_notifications`  
**Current State:** Has multiple overlapping SELECT policies

#### Migration Plan

```sql
-- Migration: consolidate_admin_notifications_rls_policies
-- Version: 20260608000003
-- Description: Consolidate duplicate RLS policies on admin_notifications table

-- Step 1: Drop duplicate policies
DROP POLICY IF EXISTS "Admins can view admin notifications" ON public.admin_notifications;
DROP POLICY IF EXISTS "Admins read admin notifications" ON public.admin_notifications;

-- Step 2: Ensure consolidated policy exists
CREATE POLICY IF NOT EXISTS "admin_notifications_select_admins"
ON public.admin_notifications
FOR SELECT
TO authenticated
USING (get_user_role(auth.uid()) = ANY (ARRAY['admin'::text, 'super_admin'::text]));
```

#### Rollback Plan

```sql
-- Rollback: restore_admin_notifications_duplicate_policies
-- Version: 20260608000003_rollback

-- Step 1: Recreate original policies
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

#### Testing Plan
1. Verify admins can read admin notifications
2. Verify non-admins cannot read admin notifications
3. Verify no policy conflicts
4. Verify RLS policy count is correct

#### Deployment Notes
- **Risk:** LOW - Policy consolidation
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 3: Verify Storage Bucket Policies for profile-images

**Severity:** HIGH  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `profile-images`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_profile_images_bucket_policies
-- Version: 20260608000004
-- Description: Verify and fix profile-images bucket policies

-- Step 1: Drop existing policies if they exist
DROP POLICY IF EXISTS "profile_images_r_own_always" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_read_admin" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_i_own_folder" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_own" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_admin_moderation" ON storage.objects;

-- Step 2: Create proper policies
CREATE POLICY "profile_images_r_own_always"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'profile-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "profile_images_read_admin"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'profile-images' AND app_is_admin());

CREATE POLICY "profile_images_i_own_folder"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'profile-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "profile_images_d_own"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'profile-images' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "profile_images_d_admin_moderation"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'profile-images' AND app_is_admin());
```

#### Rollback Plan

```sql
-- Rollback: remove_profile_images_bucket_policies
-- Version: 20260608000004_rollback

-- Step 1: Drop all policies
DROP POLICY IF EXISTS "profile_images_r_own_always" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_read_admin" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_i_own_folder" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_own" ON storage.objects;
DROP POLICY IF EXISTS "profile_images_d_admin_moderation" ON storage.objects;
```

#### Testing Plan
1. Verify users can read own profile images
2. Verify admins can read all profile images
3. Verify users can only upload to own folder
4. Verify users can delete own profile images
5. Verify admins can delete any profile image

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** Yes (storage security)

---

### Issue 4: Verify Storage Bucket Policies for resumes

**Severity:** HIGH  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `resumes`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_resumes_bucket_policies
-- Version: 20260608000005
-- Description: Verify and fix resumes bucket policies

-- Step 1: Drop existing policies if they exist
DROP POLICY IF EXISTS "resumes_r_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_r_employer" ON storage.objects;
DROP POLICY IF EXISTS "resumes_i_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_d_own" ON storage.objects;

-- Step 2: Create proper policies
CREATE POLICY "resumes_r_own"
ON storage.objects
FOR SELECT
TO authenticated
USING (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "resumes_r_employer"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'resumes' AND 
  EXISTS (
    SELECT 1 FROM job_applications ja
    JOIN jobs j ON ja.job_id = j.id
    WHERE j.employer_id = auth.uid()
      AND ja.applicant_id = (storage.foldername(name))[1]::uuid
  )
);

CREATE POLICY "resumes_i_own"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);

CREATE POLICY "resumes_d_own"
ON storage.objects
FOR DELETE
TO authenticated
USING (bucket_id = 'resumes' AND (storage.foldername(name))[1] = auth.uid()::text);
```

#### Rollback Plan

```sql
-- Rollback: remove_resumes_bucket_policies
-- Version: 20260608000005_rollback

-- Step 1: Drop all policies
DROP POLICY IF EXISTS "resumes_r_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_r_employer" ON storage.objects;
DROP POLICY IF EXISTS "resumes_i_own" ON storage.objects;
DROP POLICY IF EXISTS "resumes_d_own" ON storage.objects;
```

#### Testing Plan
1. Verify users can read own resumes
2. Verify employers can read resumes of applicants for their jobs
3. Verify users can only upload own resumes
4. Verify users can delete own resumes
5. Verify employers cannot delete applicant resumes

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** job_applications, jobs tables
- **Approval Required:** Yes (storage security)

---

### Issue 5: Verify Storage Bucket Policies for user-exports

**Severity:** HIGH  
**Impact:** GDPR compliance risk if policies are missing  
**Bucket:** `user-exports`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_user_exports_bucket_policies
-- Version: 20260608000006
-- Description: Verify and fix user-exports bucket policies

-- Step 1: Drop existing policies if they exist
DROP POLICY IF EXISTS "user_exports_r_own" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_i_service" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_d_own" ON storage.objects;

-- Step 2: Create proper policies
CREATE POLICY "user_exports_r_own"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'user-exports' AND 
  (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "user_exports_i_service"
ON storage.objects
FOR INSERT
TO service_role
WITH CHECK (bucket_id = 'user-exports');

CREATE POLICY "user_exports_d_own"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'user-exports' AND 
  (storage.foldername(name))[1] = auth.uid()::text
);
```

#### Rollback Plan

```sql
-- Rollback: remove_user_exports_bucket_policies
-- Version: 20260608000006_rollback

-- Step 1: Drop all policies
DROP POLICY IF EXISTS "user_exports_r_own" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_i_service" ON storage.objects;
DROP POLICY IF EXISTS "user_exports_d_own" ON storage.objects;
```

#### Testing Plan
1. Verify users can read own exports
2. Verify users cannot read other users' exports
3. Verify service role can create exports
4. Verify users can delete own exports
5. Verify GDPR compliance

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes, GDPR compliance
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** user_data_exports table
- **Approval Required:** Yes (GDPR compliance)

---

## MEDIUM PRIORITY ISSUES (P2)

### Issue 1: Review Public Role Usage in INSERT Policies

**Severity:** MEDIUM  
**Impact:** Potential anon access where not intended  
**Tables:** Multiple tables  
**Current State:** Some INSERT policies allow `public` role

#### Migration Plan

```sql
-- Migration: restrict_public_role_in_insert_policies
-- Version: 20260608000007
-- Description: Review and restrict public role usage in INSERT policies

-- This migration requires manual review of each policy
-- No automated changes - this is a documentation and review task

-- Tables to review:
-- - achievements (INSERT allows public)
-- - activity_events (INSERT allows public)
-- - user_feedback (INSERT allows public)

-- For each table, determine if public INSERT is appropriate
-- If not, change role to authenticated
```

#### Rollback Plan

```sql
-- Rollback: restore_public_role_in_insert_policies
-- Version: 20260608000007_rollback

-- Manual rollback based on review findings
```

#### Testing Plan
1. Review each INSERT policy that allows public role
2. Determine if public access is required
3. Test functionality after any changes
4. Verify no unintended access

#### Deployment Notes
- **Risk:** LOW - Review task
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 2: Add Policy Documentation Comments

**Severity:** MEDIUM  
**Impact:** Better maintainability  
**Tables:** All tables with RLS policies  
**Current State:** Policies lack documentation comments

#### Migration Plan

```sql
-- Migration: add_rls_policy_documentation
-- Version: 20260608000008
-- Description: Add documentation comments to RLS policies

-- Example for profiles table:
COMMENT ON POLICY "profiles_select_self_or_admin" ON public.profiles 
IS 'Users can read own profile, admins can read all';

COMMENT ON POLICY "profiles_update_self_or_admin" ON public.profiles 
IS 'Users can update own profile, admins can update all';

-- This should be done for all policies across all tables
```

#### Rollback Plan

```sql
-- Rollback: remove_rls_policy_documentation
-- Version: 20260608000008_rollback

-- Remove all policy comments
COMMENT ON POLICY "profiles_select_self_or_admin" ON public.profiles IS NULL;
-- Repeat for all policies
```

#### Testing Plan
1. Verify comments are added
2. Verify comments are accurate
3. Verify no syntax errors

#### Deployment Notes
- **Risk:** LOW - Documentation only
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 3: Verify group_avatars Bucket Policies

**Severity:** MEDIUM  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `group_avatars`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_group_avatars_bucket_policies
-- Version: 20260608000009
-- Description: Verify and fix group_avatars bucket policies

-- Similar to profile-images but with group admin access control
-- Implementation depends on group ownership model
```

#### Rollback Plan

```sql
-- Rollback: remove_group_avatars_bucket_policies
-- Version: 20260608000009_rollback
```

#### Testing Plan
1. Verify group admins can manage group avatars
2. Verify group members can read group avatars
3. Verify non-members cannot access group avatars

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** networking_groups, networking_group_members
- **Approval Required:** Yes (storage security)

---

### Issue 4: Verify event-images Bucket Policies

**Severity:** MEDIUM  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `event-images`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_event_images_bucket_policies
-- Version: 20260608000010
-- Description: Verify and fix event-images bucket policies

-- Similar to group_avatars but with event creator access control
-- Implementation depends on event ownership model
```

#### Rollback Plan

```sql
-- Rollback: remove_event_images_bucket_policies
-- Version: 20260608000010_rollback
```

#### Testing Plan
1. Verify event creators can manage event images
2. Verify event attendees can read event images
3. Verify non-attendees cannot access event images

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** events, event_rsvps
- **Approval Required:** Yes (storage security)

---

### Issue 5: Verify cover-letters Bucket Policies

**Severity:** MEDIUM  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `cover-letters`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_cover_letters_bucket_policies
-- Version: 20260608000011
-- Description: Verify and fix cover-letters bucket policies

-- Similar to resumes bucket
```

#### Rollback Plan

```sql
-- Rollback: remove_cover_letters_bucket_policies
-- Version: 20260608000011_rollback
```

#### Testing Plan
1. Verify users can read own cover letters
2. Verify employers can read cover letters of applicants for their jobs
3. Verify users can only upload own cover letters

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** job_applications, jobs
- **Approval Required:** Yes (storage security)

---

### Issue 6: Verify feedback_screenshots Bucket Policies

**Severity:** MEDIUM  
**Impact:** Potential security exposure if policies are missing  
**Bucket:** `feedback_screenshots`  
**Current State:** Policies need verification

#### Migration Plan

```sql
-- Migration: verify_feedback_screenshots_bucket_policies
-- Version: 20260608000012
-- Description: Verify and fix feedback_screenshots bucket policies

-- User-only access with admin override for review
```

#### Rollback Plan

```sql
-- Rollback: remove_feedback_screenshots_bucket_policies
-- Version: 20260608000012_rollback
```

#### Testing Plan
1. Verify users can read own feedback screenshots
2. Verify admins can read all feedback screenshots
3. Verify users can only upload own screenshots

#### Deployment Notes
- **Risk:** MEDIUM - Storage policy changes
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** user_feedback
- **Approval Required:** Yes (storage security)

---

### Issue 7: Add Audit Logging for Storage Access

**Severity:** MEDIUM  
**Impact:** Better security monitoring  
**Buckets:** All buckets  
**Current State:** No audit logging for storage access

#### Migration Plan

```sql
-- Migration: add_storage_audit_logging
-- Version: 20260608000013
-- Description: Add audit logging for storage bucket access

-- Step 1: Create storage audit log table
CREATE TABLE IF NOT EXISTS public.storage_access_log (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  bucket_id TEXT NOT NULL,
  object_name TEXT NOT NULL,
  user_id UUID,
  action TEXT NOT NULL, -- 'SELECT', 'INSERT', 'UPDATE', 'DELETE'
  accessed_at TIMESTAMPTZ DEFAULT NOW(),
  ip_address TEXT,
  user_agent TEXT
);

-- Step 2: Create trigger function for logging
CREATE OR REPLACE FUNCTION public.log_storage_access()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.storage_access_log (bucket_id, object_name, user_id, action)
  VALUES (
    NEW.bucket_id,
    NEW.name,
    auth.uid(),
    TG_OP
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp';

-- Step 3: Add triggers to storage.objects
CREATE TRIGGER trg_storage_access_log
AFTER INSERT OR UPDATE OR DELETE ON storage.objects
FOR EACH ROW EXECUTE FUNCTION log_storage_access();
```

#### Rollback Plan

```sql
-- Rollback: remove_storage_audit_logging
-- Version: 20260608000013_rollback

-- Step 1: Drop trigger
DROP TRIGGER IF EXISTS trg_storage_access_log ON storage.objects;

-- Step 2: Drop function
DROP FUNCTION IF EXISTS public.log_storage_access();

-- Step 3: Drop table (optional - may want to keep for historical data)
-- DROP TABLE IF EXISTS public.storage_access_log;
```

#### Testing Plan
1. Verify audit log table is created
2. Verify trigger fires on storage operations
3. Verify log entries are accurate
4. Verify performance impact is acceptable

#### Deployment Notes
- **Risk:** MEDIUM - Adds overhead to storage operations
- **Downtime:** None
- **Data Impact:** Creates new table
- **Dependencies:** None
- **Approval Required:** Yes (performance impact)

---

### Issue 8: Implement File Expiration for user-exports

**Severity:** MEDIUM  
**Impact:** GDPR compliance, storage cost management  
**Bucket:** `user-exports`  
**Current State:** No automatic expiration

#### Migration Plan

```sql
-- Migration: implement_user_exports_expiration
-- Version: 20260608000014
-- Description: Implement automatic expiration for user export files

-- Step 1: Add expiration column to user_data_exports
ALTER TABLE public.user_data_exports 
ADD COLUMN IF NOT EXISTS file_expires_at TIMESTAMPTZ;

-- Step 2: Set default expiration (7 days)
ALTER TABLE public.user_data_exports 
ALTER COLUMN file_expires_at SET DEFAULT NOW() + INTERVAL '7 days';

-- Step 3: Create cron job to delete expired files
-- This requires pg_cron extension
SELECT cron.schedule(
  'cleanup_expired_user_exports',
  '0 2 * * *', -- 2 AM daily
  $$
  DELETE FROM storage.objects
  WHERE bucket_id = 'user-exports'
    AND name IN (
      SELECT export_url FROM public.user_data_exports
      WHERE file_expires_at < NOW()
    );
  $$
);
```

#### Rollback Plan

```sql
-- Rollback: remove_user_exports_expiration
-- Version: 20260608000014_rollback

-- Step 1: Remove cron job
SELECT cron.unschedule('cleanup_expired_user_exports');

-- Step 2: Remove column (optional - may want to keep)
-- ALTER TABLE public.user_data_exports DROP COLUMN IF EXISTS file_expires_at;
```

#### Testing Plan
1. Verify column is added with default
2. Verify cron job is scheduled
3. Verify expired files are deleted
4. Verify active files are not deleted

#### Deployment Notes
- **Risk:** MEDIUM - Data deletion
- **Downtime:** None
- **Data Impact:** Deletes expired files
- **Dependencies:** pg_cron, storage.objects, user_data_exports
- **Approval Required:** Yes (data deletion)

---

## LOW PRIORITY ISSUES (P3)

### Issue 1: Implement Policy Groups for Complex Tables

**Severity:** LOW  
**Impact:** Easier policy management  
**Tables:** Complex tables with many policies  
**Current State:** No policy groups

#### Migration Plan

```sql
-- Migration: implement_policy_groups
-- Version: 20260608000015
-- Description: Implement policy groups for complex tables

-- This is a Supabase-specific feature
-- Implementation depends on Supabase policy group API
-- Not yet available in standard PostgreSQL
```

#### Rollback Plan

```sql
-- Rollback: remove_policy_groups
-- Version: 20260608000015_rollback
```

#### Testing Plan
1. Verify policy groups are created
2. Verify policies are assigned to groups
3. Verify group-based access works

#### Deployment Notes
- **Risk:** LOW - Feature enhancement
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** Supabase policy group API
- **Approval Required:** No

---

### Issue 2: Add Automated RLS Policy Testing

**Severity:** LOW  
**Impact:** Better security assurance  
**Tables:** All tables with RLS  
**Current State:** No automated testing

#### Migration Plan

```sql
-- Migration: add_rls_policy_testing
-- Version: 20260608000016
-- Description: Add automated RLS policy testing framework

-- Step 1: Create test results table
CREATE TABLE IF NOT EXISTS public.rls_policy_test_results (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  table_name TEXT NOT NULL,
  policy_name TEXT NOT NULL,
  test_type TEXT NOT NULL,
  test_result TEXT NOT NULL, -- 'PASS', 'FAIL'
  tested_at TIMESTAMPTZ DEFAULT NOW(),
  test_details JSONB
);

-- Step 2: Create test functions
-- This would be a comprehensive testing framework
-- Implementation depends on testing requirements
```

#### Rollback Plan

```sql
-- Rollback: remove_rls_policy_testing
-- Version: 20260608000016_rollback

-- Drop test table and functions
DROP TABLE IF EXISTS public.rls_policy_test_results;
```

#### Testing Plan
1. Verify test framework is created
2. Verify tests can be executed
3. Verify results are recorded

#### Deployment Notes
- **Risk:** LOW - Testing framework
- **Downtime:** None
- **Data Impact:** Creates test table
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 3: Add Storage CDN Caching

**Severity:** LOW  
**Impact:** Performance improvement  
**Buckets:** Public buckets  
**Current State:** No CDN caching

#### Migration Plan

```sql
-- Migration: add_storage_cdn_caching
-- Version: 20260608000017
-- Description: Add CDN caching for public storage buckets

-- This is a Supabase configuration change
-- Not a SQL migration
-- Requires Supabase dashboard configuration
```

#### Rollback Plan

```sql
-- Rollback: remove_storage_cdn_caching
-- Version: 20260608000017_rollback

-- Revert Supabase dashboard configuration
```

#### Testing Plan
1. Verify CDN is configured
2. Verify caching headers are set
3. Verify performance improvement

#### Deployment Notes
- **Risk:** LOW - Performance enhancement
- **Downtime:** None
- **Data Impact:** None
- **Dependencies:** Supabase CDN
- **Approval Required:** No

---

### Issue 4: Implement Storage Rate Limiting

**Severity:** LOW  
**Impact:** Abuse prevention  
**Buckets:** All buckets  
**Current State:** No rate limiting

#### Migration Plan

```sql
-- Migration: implement_storage_rate_limiting
-- Version: 20260608000018
-- Description: Implement rate limiting for storage operations

-- Step 1: Create storage rate limit table
CREATE TABLE IF NOT EXISTS public.storage_rate_limits (
  user_id UUID NOT NULL,
  bucket_id TEXT NOT NULL,
  action TEXT NOT NULL,
  window_start TIMESTAMPTZ NOT NULL,
  request_count INTEGER NOT NULL DEFAULT 1,
  PRIMARY KEY (user_id, bucket_id, action, window_start)
);

-- Step 2: Create rate limit check function
CREATE OR REPLACE FUNCTION public.check_storage_rate_limit(
  p_bucket_id TEXT,
  p_action TEXT,
  p_max_requests INTEGER DEFAULT 100
)
RETURNS BOOLEAN AS $$
DECLARE
  v_window_start TIMESTAMPTZ;
  v_request_count INTEGER;
BEGIN
  v_window_start := date_trunc('hour', NOW());
  
  SELECT COALESCE(request_count, 0) INTO v_request_count
  FROM public.storage_rate_limits
  WHERE user_id = auth.uid()
    AND bucket_id = p_bucket_id
    AND action = p_action
    AND window_start = v_window_start;
  
  IF v_request_count >= p_max_requests THEN
    RETURN false;
  END IF;
  
  INSERT INTO public.storage_rate_limits (user_id, bucket_id, action, window_start, request_count)
  VALUES (auth.uid(), p_bucket_id, p_action, v_window_start, 1)
  ON CONFLICT (user_id, bucket_id, action, window_start)
  DO UPDATE SET request_count = storage_rate_limits.request_count + 1;
  
  RETURN true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp';
```

#### Rollback Plan

```sql
-- Rollback: remove_storage_rate_limiting
-- Version: 20260608000018_rollback

-- Drop function and table
DROP FUNCTION IF EXISTS public.check_storage_rate_limit(TEXT, TEXT, INTEGER);
DROP TABLE IF EXISTS public.storage_rate_limits;
```

#### Testing Plan
1. Verify rate limit table is created
2. Verify rate limit function works
3. Verify rate limiting is enforced
4. Verify performance impact is acceptable

#### Deployment Notes
- **Risk:** LOW - Rate limiting
- **Downtime:** None
- **Data Impact:** Creates rate limit table
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 5: Add File Metadata Validation

**Severity:** LOW  
**Impact:** Data quality  
**Buckets:** All buckets  
**Current State:** No metadata validation

#### Migration Plan

```sql
-- Migration: add_file_metadata_validation
-- Version: 20260608000019
-- Description: Add file metadata validation

-- Step 1: Create metadata validation function
CREATE OR REPLACE FUNCTION public.validate_file_metadata()
RETURNS TRIGGER AS $$
BEGIN
  -- Validate metadata structure
  IF NEW.metadata IS NOT NULL THEN
    -- Ensure metadata is valid JSONB
    IF jsonb_typeof(NEW.metadata) != 'object' THEN
      RAISE EXCEPTION 'Metadata must be a JSONB object';
    END IF;
    
    -- Add custom validation rules here
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Step 2: Add trigger to storage.objects
CREATE TRIGGER trg_validate_file_metadata
BEFORE INSERT OR UPDATE ON storage.objects
FOR EACH ROW EXECUTE FUNCTION public.validate_file_metadata();
```

#### Rollback Plan

```sql
-- Rollback: remove_file_metadata_validation
-- Version: 20260608000019_rollback

-- Drop trigger and function
DROP TRIGGER IF EXISTS trg_validate_file_metadata ON storage.objects;
DROP FUNCTION IF EXISTS public.validate_file_metadata();
```

#### Testing Plan
1. Validate metadata is checked
2. Verify invalid metadata is rejected
3. Verify valid metadata is accepted

#### Deployment Notes
- **Risk:** LOW - Data validation
- **Downtime:** None
- **Data Impact:** Rejects invalid metadata
- **Dependencies:** None
- **Approval Required:** No

---

### Issue 6: Implement File Versioning for Critical Documents

**Severity:** LOW  
**Impact:** Document management  
**Buckets:** resumes, cover-letters, offer-letters  
**Current State:** No versioning

#### Migration Plan

```sql
-- Migration: implement_file_versioning
-- Version: 20260608000020
-- Description: Implement file versioning for critical documents

-- Step 1: Add version tracking to relevant tables
ALTER TABLE public.user_resumes 
ADD COLUMN IF NOT EXISTS current_version INTEGER DEFAULT 1;

ALTER TABLE public.job_applications 
ADD COLUMN IF NOT EXISTS resume_version INTEGER DEFAULT 1;

-- Step 2: Create file versions table
CREATE TABLE IF NOT EXISTS public.file_versions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  file_name TEXT NOT NULL,
  bucket_id TEXT NOT NULL,
  version INTEGER NOT NULL,
  uploaded_by UUID NOT NULL,
  uploaded_at TIMESTAMPTZ DEFAULT NOW(),
  file_path TEXT NOT NULL,
  metadata JSONB,
  UNIQUE(file_name, bucket_id, version)
);

-- Step 3: Create version management function
CREATE OR REPLACE FUNCTION public.create_file_version(
  p_file_name TEXT,
  p_bucket_id TEXT,
  p_file_path TEXT,
  p_metadata JSONB DEFAULT '{}'::jsonb
)
RETURNS INTEGER AS $$
DECLARE
  v_next_version INTEGER;
BEGIN
  SELECT COALESCE(MAX(version), 0) + 1 INTO v_next_version
  FROM public.file_versions
  WHERE file_name = p_file_name AND bucket_id = p_bucket_id;
  
  INSERT INTO public.file_versions (file_name, bucket_id, version, uploaded_by, file_path, metadata)
  VALUES (p_file_name, p_bucket_id, v_next_version, auth.uid(), p_file_path, p_metadata);
  
  RETURN v_next_version;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp';
```

#### Rollback Plan

```sql
-- Rollback: remove_file_versioning
-- Version: 20260608000020_rollback

-- Drop function and table
DROP FUNCTION IF EXISTS public.create_file_version(TEXT, TEXT, TEXT, JSONB);
DROP TABLE IF EXISTS public.file_versions;

-- Remove columns (optional)
-- ALTER TABLE public.user_resumes DROP COLUMN IF EXISTS current_version;
-- ALTER TABLE public.job_applications DROP COLUMN IF EXISTS resume_version;
```

#### Testing Plan
1. Verify version tracking works
2. Verify versions are incremented
3. Verify old versions are preserved

#### Deployment Notes
- **Risk:** LOW - Feature enhancement
- **Downtime:** None
- **Data Impact:** Creates version table
- **Dependencies:** user_resumes, job_applications
- **Approval Required:** No

---

## MIGRATION DEPLOYMENT ORDER

### Phase 1: Critical Security Fixes (P0)
1. `20260608000001` - Enable RLS on registration_rate_limits

### Phase 2: High Priority Fixes (P1)
2. `20260608000002` - Consolidate achievements RLS policies
3. `20260608000003` - Consolidate admin_notifications RLS policies
4. `20260608000004` - Verify profile-images bucket policies
5. `20260608000005` - Verify resumes bucket policies
6. `20260608000006` - Verify user-exports bucket policies

### Phase 3: Medium Priority Improvements (P2)
7. `20260608000007` - Review public role in INSERT policies
8. `20260608000008` - Add RLS policy documentation
9. `20260608000009` - Verify group_avatars bucket policies
10. `20260608000010` - Verify event-images bucket policies
11. `20260608000011` - Verify cover-letters bucket policies
12. `20260608000012` - Verify feedback_screenshots bucket policies
13. `20260608000013` - Add storage audit logging
14. `20260608000014` - Implement user-exports expiration

### Phase 4: Low Priority Enhancements (P3)
15. `20260608000015` - Implement policy groups
16. `20260608000016` - Add RLS policy testing
17. `20260608000017` - Add storage CDN caching
18. `20260608000018` - Implement storage rate limiting
19. `20260608000019` - Add file metadata validation
20. `20260608000020` - Implement file versioning

---

## TESTING STRATEGY

### Pre-Deployment Testing
1. Run all migrations in local/staging environment
2. Verify rollback scripts work correctly
3. Test application functionality after each migration
4. Run E2E test suite
5. Performance test critical migrations

### Post-Deployment Testing
1. Verify RLS policies are working correctly
2. Verify storage bucket access is secure
3. Verify application functionality
4. Monitor error logs
5. Check performance metrics

### Rollback Criteria
- Critical application errors
- Security vulnerabilities introduced
- Performance degradation > 20%
- Data corruption or loss

---

## SUMMARY

**Total Issues:** 20  
**Critical (P0):** 1  
**High (P1):** 5  
**Medium (P2):** 8  
**Low (P3):** 6

**Recommended Deployment:**
- Phase 1 (P0): Immediate deployment required
- Phase 2 (P1): Deploy within 1 week
- Phase 3 (P2): Deploy within 1 month
- Phase 4 (P3): Deploy as time permits

**Estimated Total Deployment Time:** 2-3 hours (including testing)  
**Risk Level:** LOW to MEDIUM (all migrations have rollback plans)
