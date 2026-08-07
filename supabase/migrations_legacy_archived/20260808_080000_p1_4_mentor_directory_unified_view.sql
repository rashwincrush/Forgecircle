-- P1-4 Layer 1/3: Unified mentor discovery — data layer
--
-- Creates a single view that both the directory and the mentorship hub can use
-- as the source of truth for approved mentors with available capacity.
--
-- It unifies:
--   * profiles.mentor_status / is_mentor / is_available_for_mentorship
--   * mentor_profiles (expertise, is_accepting_mentees, max_mentees)
--   * mentors (current_mentees_count, max_mentees fallback)
--
-- A mentor is included only if:
--   - profile is active, approved, visible in directory, and not an employer
--   - profile.mentor_status = 'approved'
--   - mentor_profiles.is_accepting_mentees = true
--   - capacity is available (max_mentees is null/0 or current < max)

CREATE OR REPLACE VIEW public.mentor_directory_unified
WITH (security_invoker = true)
AS
WITH mentor_capacity AS (
  SELECT
    p.id AS user_id,
    p.tenant_id,
    p.mentor_status,
    mp.is_accepting_mentees,
    COALESCE(m.max_mentees, mp.max_mentees) AS max_mentees,
    COALESCE(m.current_mentees_count, (
      SELECT COUNT(*)
      FROM public.mentorship_relationships mr
      WHERE mr.mentor_id = p.id
        AND mr.status IN ('active', 'accepted')
        AND COALESCE(mr.is_deleted, false) = false
    ), 0) AS current_mentees_count,
    mp.areas_of_expertise,
    mp.mentoring_statement,
    mp.mentoring_capacity_hours,
    mp.mentoring_preferences,
    p.full_name,
    p.avatar_url,
    p.headline,
    p.current_position,
    p.current_company,
    p.company_name,
    p.industry,
    p.department,
    p.location,
    p.graduation_year
  FROM public.mentor_profiles mp
  JOIN public.profiles p ON p.id = mp.user_id
  LEFT JOIN public.mentors m ON m.user_id = p.id
  WHERE p.is_deleted = false
    AND p.is_active = true
    AND p.show_in_directory = true
    AND (p.primary_role IS NULL OR p.primary_role <> 'employer')
    AND p.mentor_status = 'approved'
)
SELECT
  user_id,
  tenant_id,
  mentor_status,
  is_accepting_mentees,
  max_mentees,
  current_mentees_count,
  areas_of_expertise,
  mentoring_statement,
  mentoring_capacity_hours,
  mentoring_preferences,
  full_name,
  avatar_url,
  headline,
  current_position,
  current_company,
  company_name,
  industry,
  department,
  location,
  graduation_year,
  (is_accepting_mentees = true
    AND (max_mentees IS NULL OR max_mentees <= 0 OR current_mentees_count < max_mentees)
  ) AS has_available_capacity
FROM mentor_capacity
WHERE is_accepting_mentees = true
  AND (max_mentees IS NULL OR max_mentees <= 0 OR current_mentees_count < max_mentees);

-- Only authenticated users should be able to read the view directly;
-- the directory RPC uses it internally via SECURITY DEFINER.
GRANT SELECT ON public.mentor_directory_unified TO authenticated;
GRANT SELECT ON public.mentor_directory_unified TO service_role;
