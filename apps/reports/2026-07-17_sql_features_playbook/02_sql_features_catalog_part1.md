# Part 2 — All Possible SQL-Powered Features: Matching & Recommendation Family

> Beyond replacing existing AI, this catalog enumerates every feature ForgeCircle COULD build using pure SQL/database — no AI needed. Each feature includes: the user-facing capability, the SQL tables/columns it uses, the scoring/matching logic, the RPC signature, and the match-reason output for UI badges.

This file covers the **Matching & Recommendation family** (jobs, mentors, events, groups, alumni, companies, placements). Part 3 covers Analytics, Alerts, Scoring, Cohort, Network, and Content families.

---

## A. Job Matching & Recommendation

### A1. Year/Batch/Department Job Matching (Ashwin's original example)
**Status:** ✅ Already implemented in `search_jobs_with_education` + `recommend_jobs_for_user`

**What it does:** When an alumni enables "Match my education," show only jobs matching their degree level + department + batch-appropriate experience level.

**SQL logic:**
```sql
-- Degree level: map profiles.degree_code to job_education_level enum
-- Department: lower(profiles.department) = lower(jobs.department)
-- Batch/experience: 
--   graduation_year >= current_year - 1 → entry-level jobs
--   graduation_year >= current_year - 4 → mid-level jobs
--   else → senior jobs
WHERE jobs.education_requirements && ARRAY[v_user_level]
  AND (lower(profiles.department) = lower(jobs.department) OR profiles.department IS NULL)
  AND jobs.experience_level = v_experience_level
```

**Match reasons:** `["Education level: Bachelors", "Department: Computer Science", "Entry-level role"]`

---

### A2. Skills-Based Job Recommendation
**Status:** ✅ Already implemented in `recommend_jobs_for_user` (skills ×2 weight)

**What it does:** Recommends jobs where the user's skills overlap with the job's required skills.

**SQL logic:**
```sql
SELECT count(*) FROM (
  SELECT jsonb_array_elements_text(profiles.skills) AS user_skill
  INTERSECT
  SELECT unnest(jobs.skills) AS job_skill
) overlap
-- Score: least(2, overlap_count)
```

---

### A3. Alumni Colleague Job Recommendation ("Jobs where you know someone")
**Status:** ✅ Already implemented in `recommend_jobs_for_user` (alumni_colleague_count subquery)

**What it does:** Boosts jobs at companies where the user's alumni network already works.

**SQL logic:**
```sql
SELECT count(*) FROM profiles ap
WHERE ap.role = 'alumni' AND ap.approval_status = 'approved'
  AND (lower(ap.current_company) = lower(jobs.company_name)
       OR lower(ap.company_name) = lower(jobs.company_name))
```

**Match reason:** `"3 alumni work at this company"`

---

### A4. Career Trajectory Job Matching (NEW)
**What it does:** Recommends jobs that match the user's career trajectory — i.e., jobs that people with the same department + graduation_year + current_job_title typically move to.

**SQL logic:**
```sql
-- Find alumni with same department and graduation_year range (±2 years)
-- who have a different current_job_title than the user
-- Group their current_job_titles by frequency
-- Recommend jobs with those titles
WITH peers AS (
  SELECT id, current_job_title, current_company
  FROM profiles
  WHERE role = 'alumni'
    AND department = v_department
    AND graduation_year BETWEEN v_grad_year - 2 AND v_grad_year + 2
    AND current_job_title IS NOT NULL
    AND current_job_title != v_current_job_title
),
trajectory AS (
  SELECT current_job_title, count(*) AS freq
  FROM peers
  GROUP BY current_job_title
  ORDER BY freq DESC
  LIMIT 5
)
SELECT j.* FROM jobs j
JOIN trajectory t ON lower(j.title) ILIKE '%' || lower(t.current_job_title) || '%'
WHERE j.is_active = true AND j.approval_status = 'approved'
ORDER BY t.freq DESC
```

**Match reason:** `"Alumni from your batch with similar background moved to: Senior Software Engineer"`

**RPC:** `recommend_jobs_by_career_trajectory(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### A5. Salary-Range Job Matching (NEW)
**What it does:** Recommends jobs within the user's expected salary range (derived from their current role + industry + location).

**SQL logic:**
```sql
-- Derive expected salary range from peer alumni:
--   SELECT percentile_cont(0.25) WITHIN GROUP (ORDER BY salary_max) AS p25,
--          percentile_cont(0.75) WITHIN GROUP (ORDER BY salary_max) AS p75
--   FROM jobs j
--   JOIN job_applications ja ON ja.job_id = j.id
--   JOIN profiles p ON p.id = ja.applicant_id
--   WHERE p.department = v_department
--     AND p.graduation_year BETWEEN v_grad_year - 2 AND v_grad_year + 2
--     AND ja.status IN ('offered', 'hired')
-- Then recommend jobs where salary_min >= p25 AND salary_max <= p75 * 1.5
```

**Match reason:** `"Salary matches your peer range (₹{p25/100000}-{p75/100000} LPA)"`

**RPC:** `recommend_jobs_by_salary_range(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### A6. Location Preference Job Matching (NEW)
**What it does:** Recommends jobs in the user's preferred locations (from `resume_profiles.preferred_locations`).

**SQL logic:**
```sql
-- resume_profiles.preferred_locations is a text[] array
-- Match: jobs.location ILIKE ANY of the preferred_locations
WHERE EXISTS (
  SELECT 1 FROM unnest(rp.preferred_locations) AS loc
  WHERE jobs.location ILIKE '%' || loc || '%'
)
```

**Match reason:** `"Matches your preferred location: Bangalore"`

**RPC:** `recommend_jobs_by_location(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### A7. Job Similarity ("Jobs like this one") (NEW)
**What it does:** When viewing a job, shows 5 similar jobs.

**SQL logic:**
```sql
-- Score similarity by: same department (×3), same industry (×2), 
-- skills overlap (×2), similar salary range (×1), same location (×1)
-- This is the same pattern as recommend_jobs_for_user but anchored on a job, not a user
```

**RPC:** `get_similar_jobs(p_job_id uuid, p_limit int) RETURNS jsonb`

---

## B. Mentor Matching & Recommendation

### B1. Expertise-Based Mentor Matching
**Status:** ✅ Already implemented in `recommend_mentors_for_user` (expertise ×3 weight)

---

### B2. Career Path Mentor Matching (NEW)
**What it does:** Recommends mentors who followed the same career path the mentee wants to follow.

**SQL logic:**
```sql
-- Mentee's desired job titles: resume_profiles.desired_job_titles
-- Mentor's current/past job titles: profiles.current_job_title, profiles.work_experience
-- Match: mentor's current_job_title = mentee's desired_job_title
-- OR mentor's work_experience JSONB contains any of mentee's desired_job_titles
WHERE mp.user_id IN (
  SELECT id FROM profiles
  WHERE lower(current_job_title) = ANY(lower(rp.desired_job_titles)::text[])
)
```

**Match reason:** `"This mentor currently holds your desired role: {desired_job_title}"`

**RPC:** `recommend_mentors_by_career_path(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### B3. Same-Department Mentor Matching (NEW)
**What it does:** Recommends mentors from the same department (alumni who studied the same thing).

**SQL logic:**
```sql
WHERE lower(mentor_profile.department) = lower(mentee_profile.department)
  AND mentor_profile.graduation_year < mentee_profile.graduation_year -- must be senior
```

**Match reason:** `"Same department: Computer Science, {mentor_grad_year} batch"`

**RPC:** `recommend_mentors_by_department(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### B4. Same-Company Mentor Matching (NEW)
**What it does:** Recommends mentors who work at the same company as the mentee (or a company the mentee wants to join).

**SQL logic:**
```sql
-- Mentor works at mentee's target company:
WHERE lower(mentor.current_company) = ANY(lower(rp.desired_companies)::text[])
-- OR mentor works at mentee's current company (for internal mentorship):
WHERE lower(mentor.current_company) = lower(mentee.current_company)
```

**Match reason:** `"Works at your target company: {company_name}"`

**RPC:** `recommend_mentors_by_company(p_user_id uuid, p_limit int) RETURNS jsonb`

---

## C. Event Matching & Recommendation

### C1. Interest/Tag-Based Event Recommendation
**Status:** ✅ Already implemented in `recommend_events_for_user` (tags/interests ×2 weight)

---

### C2. Department-Specific Event Recommendation (NEW)
**What it does:** Recommends events tagged with the user's department (e.g., "CSE Career Fair" for Computer Science students).

**SQL logic:**
```sql
-- events.tags is a text[] array
-- Check if user's department appears in event tags
WHERE EXISTS (
  SELECT 1 FROM unnest(events.tags) AS tag
  WHERE lower(tag) ILIKE '%' || lower(profiles.department) || '%'
)
```

**Match reason:** `"Relevant to your department: Computer Science"`

**RPC:** `recommend_events_by_department(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### C3. Peer Attendance Event Recommendation (NEW)
**What it does:** Recommends events that alumni from the same batch/department are attending.

**SQL logic:**
```sql
-- event_rsvps table tracks who's attending
-- Find events where >= 3 alumni from same batch/department have RSVP'd
WITH peer_events AS (
  SELECT e.id, e.title, count(*) AS peer_count
  FROM events e
  JOIN event_rsvps er ON er.event_id = e.id
  JOIN profiles p ON p.id = er.user_id
  WHERE p.role = 'alumni'
    AND p.department = v_department
    AND p.graduation_year BETWEEN v_grad_year - 2 AND v_grad_year + 2
    AND er.status = 'going'
  GROUP BY e.id, e.title
  HAVING count(*) >= 3
)
SELECT * FROM peer_events ORDER BY peer_count DESC
```

**Match reason:** `"5 alumni from your batch are attending"`

**RPC:** `recommend_events_by_peer_attendance(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### C4. Career-Stage Event Recommendation (NEW)
**What it does:** Recommends events appropriate for the user's career stage (networking for freshers, leadership talks for seniors).

**SQL logic:**
```sql
-- Derive career stage from graduation_year (same as recommend_jobs_for_user):
--   entry (0-1 years), mid (2-4 years), senior (5+ years)
-- Match events by event_type or category:
--   entry → 'networking', 'career_fair', 'workshop'
--   mid → 'conference', 'panel_discussion', 'upskilling'
--   senior → 'leadership', 'mentorship', 'keynote'
WHERE events.event_type = ANY(v_stage_appropriate_types)
```

**Match reason:** `"Recommended for your career stage: Early career networking"`

**RPC:** `recommend_events_by_career_stage(p_user_id uuid, p_limit int) RETURNS jsonb`

---

## D. Group Matching & Recommendation

### D1. Interest-Based Group Recommendation (NEW)
**What it does:** Recommends groups based on the user's interests and skills.

**SQL logic:**
```sql
-- groups.tags is a text[] array
-- profiles.interests is a jsonb array
-- Score: overlap between groups.tags and profiles.interests
SELECT count(*) FROM (
  SELECT jsonb_array_elements_text(profiles.interests) AS user_interest
  INTERSECT
  SELECT unnest(groups.tags) AS group_tag
) overlap
```

**Match reason:** `"Matches your interest: {tag}"`

**RPC:** `recommend_groups_for_user(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### D2. Batch Chapter Group Auto-Suggestion (NEW)
**What it does:** When a new alumni joins, auto-suggest the batch chapter group for their graduation year.

**SQL logic:**
```sql
-- groups.category = 'Batch Chapter'
-- groups.name ILIKE '%{graduation_year}%' OR groups.tags @> ARRAY[graduation_year::text]
SELECT * FROM groups
WHERE category = 'Batch Chapter'
  AND (name ILIKE '%' || v_grad_year::text || '%'
       OR tags @> ARRAY[v_grad_year::text])
  AND is_approved = true AND is_archived = false
```

**Match reason:** `"Your batch chapter: Class of {graduation_year}"`

**RPC:** `get_batch_chapter_for_user(p_user_id uuid) RETURNS jsonb`

---

### D3. Department Group Auto-Suggestion (NEW)
**What it does:** Auto-suggests the department group (e.g., "CSE Alumni Network").

**SQL logic:**
```sql
SELECT * FROM groups
WHERE category = 'Department'
  AND (name ILIKE '%' || v_department || '%'
       OR tags @> ARRAY[v_department])
  AND is_approved = true AND is_archived = false
```

**Match reason:** `"Your department group: {department} Alumni"`

**RPC:** `get_department_group_for_user(p_user_id uuid) RETURNS jsonb`

---

### D4. Location Chapter Group Auto-Suggestion (NEW)
**What it does:** Auto-suggests the location chapter group based on the user's current location.

**SQL logic:**
```sql
SELECT * FROM groups
WHERE category = 'Location Chapter'
  AND (name ILIKE '%' || v_location || '%'
       OR tags @> ARRAY[v_location])
  AND is_approved = true AND is_archived = false
```

**Match reason:** `"Your local chapter: {location} Alumni"`

**RPC:** `get_location_chapter_for_user(p_user_id uuid) RETURNS jsonb`

---

## E. Alumni Directory Matching

### E1. "Find Alumni Like Me" (NEW)
**What it does:** Shows alumni with the same department, similar graduation year, and overlapping skills.

**SQL logic:**
```sql
-- Score: same department (×3), graduation_year ±2 (×2), skills overlap (×2), same industry (×1)
-- Exclude self
-- This is recommend_mentors_for_user pattern but for all alumni, not just mentors
```

**Match reason:** `"Same department, {grad_year} batch, shares {n} skills with you"`

**RPC:** `find_similar_alumni(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### E2. "Alumni at This Company" (NEW)
**What it does:** When viewing a job or company, shows all alumni who work there.

**SQL logic:**
```sql
SELECT * FROM profiles
WHERE role = 'alumni' AND approval_status = 'approved'
  AND (lower(current_company) = lower(v_company_name)
       OR lower(company_name) = lower(v_company_name))
  AND show_in_directory = true
```

**RPC:** `get_alumni_at_company(p_company_name text, p_limit int) RETURNS jsonb`

---

### E3. "Alumni in This City" (NEW)
**What it does:** Shows all alumni in a specific city (for networking, meetups).

**SQL logic:**
```sql
SELECT * FROM profiles
WHERE role = 'alumni' AND approval_status = 'approved'
  AND (lower(current_location) ILIKE '%' || lower(v_city) || '%'
       OR lower(location) ILIKE '%' || lower(v_city) || '%'
       OR lower(location_city) ILIKE '%' || lower(v_city) || '%')
  AND show_in_directory = true
```

**RPC:** `get_alumni_in_city(p_city text, p_limit int) RETURNS jsonb`

---

### E4. "Alumni in This Industry" (NEW)
**What it does:** Shows all alumni working in a specific industry.

**SQL logic:**
```sql
SELECT * FROM profiles
WHERE role = 'alumni' AND approval_status = 'approved'
  AND lower(industry) = lower(v_industry)
  AND show_in_directory = true
```

**RPC:** `get_alumni_in_industry(p_industry text, p_limit int) RETURNS jsonb`

---

## F. Company Matching

### F1. "Companies Hiring Your Department" (NEW)
**What it does:** Shows companies with active jobs matching the user's department.

**SQL logic:**
```sql
SELECT c.*, count(j.id) AS active_job_count
FROM companies c
JOIN jobs j ON j.company_id = c.id
WHERE j.is_active = true AND j.approval_status = 'approved'
  AND lower(j.department) = lower(v_department)
  AND (j.deadline IS NULL OR j.deadline >= now())
GROUP BY c.id, c.name
ORDER BY active_job_count DESC
```

**RPC:** `get_companies_hiring_department(p_department text, p_limit int) RETURNS jsonb`

---

### F2. "Companies Where Your Alumni Work" (NEW)
**What it does:** Shows companies ranked by how many of the user's alumni work there.

**SQL logic:**
```sql
SELECT c.*, count(p.id) AS alumni_count
FROM companies c
JOIN profiles p ON lower(p.current_company) = lower(c.name)
WHERE p.role = 'alumni' AND p.approval_status = 'approved'
GROUP BY c.id, c.name
ORDER BY alumni_count DESC
```

**RPC:** `get_companies_by_alumni_count(p_limit int) RETURNS jsonb`

---

## G. Placement Matching

### G1. Eligible Placement Drives for Student
**Status:** ✅ Already implemented in `check_student_eligibility` + `get_eligible_students_for_drive`

---

### G2. "Drives Matching Your Profile" (NEW)
**What it does:** Shows placement drives the student is eligible for, ranked by fit.

**SQL logic:**
```sql
-- Score: department in eligible_departments (×3), batch in eligible_batches (×2),
-- CGPA >= min_cgpa (×1), backlogs <= max_backlogs (×1)
-- This extends check_student_eligibility with a score instead of just boolean
```

**RPC:** `recommend_placement_drives_for_student(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### G3. "Students Matching This Drive" (NEW)
**What it does:** For placement officers, shows ranked students for a specific drive.

**Status:** ✅ Already implemented in `get_eligible_students_for_drive` (returns is_eligible boolean)

**Enhancement:** Add a fit score instead of just boolean.

**RPC:** `get_ranked_students_for_drive(p_drive_id uuid, p_job_id uuid) RETURNS jsonb`

---

### G4. Placement Outcome Prediction (NEW)
**What it does:** Predicts a student's likelihood of getting placed based on historical outcomes of similar students.

**SQL logic:**
```sql
-- Find historical placement outcomes for students with same department + batch + CGPA range
-- Calculate: placed_count / total_count = placement_probability
WITH similar_students AS (
  SELECT p.id, p.department, p.graduation_year,
         ja.status AS placement_status
  FROM profiles p
  JOIN student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN job_applications ja ON ja.applicant_id = p.id
  WHERE p.department = v_department
    AND p.graduation_year BETWEEN v_grad_year - 3 AND v_grad_year - 1
    AND spp.cgpa BETWEEN v_cgpa - 0.5 AND v_cgpa + 0.5
)
SELECT 
  count(*) AS total,
  count(*) FILTER (WHERE placement_status IN ('offered', 'hired')) AS placed,
  round(100.0 * count(*) FILTER (WHERE placement_status IN ('offered', 'hired')) / NULLIF(count(*), 0), 1) AS probability_pct
FROM similar_students
```

**Match reason:** `"Students with similar profile (same department, CGPA {range}) had {probability}% placement rate"`

**RPC:** `predict_placement_probability(p_user_id uuid) RETURNS jsonb`

> ⚠️ **ClaimSafety note:** This is a statistical estimate, not a guarantee. UI must frame it as "historical outcome rate for similar students" not "your chance of getting placed."
