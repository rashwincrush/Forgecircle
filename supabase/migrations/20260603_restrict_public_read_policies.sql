-- Migration: Restrict overly permissive public read policies
-- Date: 2026-06-03
-- Purpose: Restrict public read access to sensitive mentorship and profile data

-- ============================================================================
-- PART 1: RESTRICT MENTEE PROFILES
-- ============================================================================

-- Drop overly permissive read policy
DROP POLICY IF EXISTS "mentees_read_only_authenticated" ON mentees;

-- Create restricted read policy - only allow reading own profile or if profile is public
CREATE POLICY "mentees_restricted_read" ON mentees
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid() 
    OR is_site_admin()
    OR (SELECT privacy_level FROM profiles WHERE id = user_id) = 'public'
  );

-- ============================================================================
-- PART 2: RESTRICT MENTOR PROFILES
-- ============================================================================

-- Drop overly permissive read policy
DROP POLICY IF EXISTS "mentor_profiles_read_only_authenticated" ON mentor_profiles;

-- Create restricted read policy - only allow reading own profile or if profile is public
CREATE POLICY "mentor_profiles_restricted_read" ON mentor_profiles
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid() 
    OR is_site_admin()
    OR (SELECT privacy_level FROM profiles WHERE id = user_id) = 'public'
  );

-- ============================================================================
-- PART 3: RESTRICT MENTORSHIPS
-- ============================================================================

-- Drop overly permissive read policy
DROP POLICY IF EXISTS "mentorships_read_only_authenticated" ON mentorships;

-- Create restricted read policy - only allow reading own mentorships
CREATE POLICY "mentorships_restricted_read" ON mentorships
  FOR SELECT TO authenticated
  USING (
    mentee_id = auth.uid() 
    OR mentor_id = auth.uid()
    OR is_site_admin()
  );

-- ============================================================================
-- PART 4: RESTRICT PROFILE ACHIEVEMENTS
-- ============================================================================

-- Drop public read policy
DROP POLICY IF EXISTS "anyone_can_read_achievements" ON profile_achievements;

-- Create restricted read policy - only allow reading own achievements or if profile is public
CREATE POLICY "achievements_restricted_read" ON profile_achievements
  FOR SELECT TO authenticated
  USING (
    profile_id = auth.uid()
    OR is_site_admin()
    OR (SELECT privacy_level FROM profiles WHERE id = profile_id) = 'public'
  );

-- ============================================================================
-- PART 5: RESTRICT PROFILE DEGREES
-- ============================================================================

-- Drop public read policy
DROP POLICY IF EXISTS "anyone_can_read_degrees" ON profile_degrees;

-- Create restricted read policy - only allow reading own degrees or if profile is public
CREATE POLICY "degrees_restricted_read" ON profile_degrees
  FOR SELECT TO authenticated
  USING (
    profile_id = auth.uid()
    OR is_site_admin()
    OR (SELECT privacy_level FROM profiles WHERE id = profile_id) = 'public'
  );

-- ============================================================================
-- VALIDATION QUERIES (run after migration)
-- ============================================================================

-- Verify no public read policies remain on sensitive data:
/*
SELECT COUNT(*) as public_read_policies_remaining
FROM pg_policies 
WHERE cmd = 'SELECT'
AND qual = 'true'
AND tablename IN ('mentees', 'mentor_profiles', 'mentorships', 'profile_achievements', 'profile_degrees')
AND roles = '{public}';
-- Expected: 0
*/
