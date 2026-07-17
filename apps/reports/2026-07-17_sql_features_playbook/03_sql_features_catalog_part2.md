# Part 3 — All Possible SQL-Powered Features: Analytics, Alerts, Scoring, Cohort, Network, Content

> Continuation of the SQL features catalog. This file covers families beyond matching & recommendation.

---

## H. Analytics & Reporting (Materialized Views)

### H1. Placement Dashboard Analytics (NEW)
**What it does:** Real-time placement statistics for the placement officer dashboard.

**SQL logic (materialized view):**
```sql
CREATE MATERIALIZED VIEW mv_placement_analytics AS
SELECT
  pd.id AS drive_id,
  pd.title AS drive_title,
  count(DISTINCT j.id) AS total_jobs,
  count(DISTINCT ja.id) AS total_applications,
  count(DISTINCT ja.id) FILTER (WHERE ja.status = 'shortlisted') AS shortlisted,
  count(DISTINCT ja.id) FILTER (WHERE ja.status = 'interviewing') AS interviewing,
  count(DISTINCT ja.id) FILTER (WHERE ja.status = 'offered') AS offered,
  count(DISTINCT ja.id) FILTER (WHERE ja.status = 'hired') AS hired,
  round(100.0 * count(DISTINCT ja.id) FILTER (WHERE ja.status = 'hired') 
        / NULLIF(count(DISTINCT ja.id), 0), 1) AS conversion_rate
FROM placement_drives pd
LEFT JOIN jobs j ON j.placement_drive_id = pd.id
LEFT JOIN job_applications ja ON ja.job_id = j.id
GROUP BY pd.id, pd.title;

-- Refresh: REFRESH MATERIALIZED VIEW CONCURRENTLY mv_placement_analytics;
-- Schedule: pg_cron every 1 hour
```

---

### H2. Department-Wise Placement Report (NEW)
**What it does:** NIRF/NAAC report — placement rate by department.

**SQL logic (materialized view):**
```sql
CREATE MATERIALIZED VIEW mv_department_placement AS
SELECT
  p.department,
  p.graduation_year AS batch,
  count(DISTINCT p.id) AS total_students,
  count(DISTINCT p.id) FILTER (WHERE ja.status = 'hired') AS placed,
  count(DISTINCT p.id) FILTER (WHERE ja.status = 'offered') AS offered_not_accepted,
  round(100.0 * count(DISTINCT p.id) FILTER (WHERE ja.status = 'hired')
        / NULLIF(count(DISTINCT p.id), 0), 1) AS placement_rate,
  round(avg(j.salary_max) FILTER (WHERE ja.status = 'hired') / 100000, 2) AS avg_salary_lpa
FROM profiles p
LEFT JOIN job_applications ja ON ja.applicant_id = p.id
LEFT JOIN jobs j ON j.id = ja.job_id
WHERE p.role = 'student' OR (p.role = 'alumni' AND p.graduation_year = extract(year from now())::int)
GROUP BY p.department, p.graduation_year
ORDER BY p.department, p.graduation_year DESC;
```

---

### H3. Alumni Engagement Score (NEW)
**What it does:** Scores how engaged each alumni is (for outreach prioritization).

**SQL logic:**
```sql
-- Score components:
--   logged in last 30 days: +30
--   posted in groups last 90 days: +20
--   attended event last 90 days: +20
--   mentorship active: +15
--   referred a job: +10
--   donated: +5
SELECT
  p.id,
  p.full_name,
  (CASE WHEN p.last_seen >= now() - interval '30 days' THEN 30 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM group_posts gp WHERE gp.author_id = p.id AND gp.created_at >= now() - interval '90 days') THEN 20 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM event_rsvps er WHERE er.user_id = p.id AND er.status = 'attended' AND er.created_at >= now() - interval '90 days') THEN 20 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM mentorship_relationships mr WHERE mr.mentor_id = p.id AND mr.status = 'active') THEN 15 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM job_applications ja WHERE ja.referred_by = p.id) THEN 10 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM donations d WHERE d.donor_id = p.id) THEN 5 ELSE 0 END
  ) AS engagement_score
FROM profiles p
WHERE p.role = 'alumni' AND p.approval_status = 'approved'
ORDER BY engagement_score DESC
```

**RPC:** `get_alumni_engagement_scores(p_limit int, p_offset int) RETURNS jsonb`

---

### H4. Job Posting Funnel Analytics (NEW)
**What it does:** Shows the conversion funnel: posted → viewed → applied → shortlisted → interviewed → offered → hired.

**SQL logic (materialized view):**
```sql
CREATE MATERIALIZED VIEW mv_job_funnel AS
SELECT
  j.id AS job_id,
  j.title,
  j.company_name,
  j.department,
  count(DISTINCT jv.profile_id) AS views,
  count(DISTINCT ja.id) AS applications,
  count(DISTINCT ja.id) FILTER (WHERE ja.status IN ('shortlisted', 'interviewing', 'offered', 'hired')) AS shortlisted,
  count(DISTINCT ja.id) FILTER (WHERE ja.status IN ('interviewing', 'offered', 'hired')) AS interviewing,
  count(DISTINCT ja.id) FILTER (WHERE ja.status IN ('offered', 'hired')) AS offered,
  count(DISTINCT ja.id) FILTER (WHERE ja.status = 'hired') AS hired,
  round(100.0 * count(DISTINCT ja.id) / NULLIF(count(DISTINCT jv.profile_id), 0), 1) AS view_to_apply_rate,
  round(100.0 * count(DISTINCT ja.id) FILTER (WHERE ja.status = 'hired') / NULLIF(count(DISTINCT ja.id), 0), 1) AS hire_rate
FROM jobs j
LEFT JOIN job_views jv ON jv.job_id = j.id
LEFT JOIN job_applications ja ON ja.job_id = j.id
WHERE j.is_active = true
GROUP BY j.id, j.title, j.company_name, j.department;
```

---

### H5. Cohort Tracking Dashboard (NEW)
**What it does:** Tracks each graduating batch's outcomes over time.

**SQL logic (materialized view):**
```sql
CREATE MATERIALIZED VIEW mv_cohort_tracking AS
SELECT
  p.graduation_year AS batch,
  p.department,
  count(DISTINCT p.id) AS cohort_size,
  count(DISTINCT p.id) FILTER (WHERE p.current_job_title IS NOT NULL) AS employed,
  count(DISTINCT p.id) FILTER (WHERE p.is_mentor = true) AS mentors,
  count(DISTINCT p.id) FILTER (WHERE EXISTS (SELECT 1 FROM mentorship_relationships mr WHERE mr.mentee_id = p.id)) AS mentored,
  count(DISTINCT p.id) FILTER (WHERE EXISTS (SELECT 1 FROM donations d WHERE d.donor_id = p.id)) AS donors,
  round(100.0 * count(DISTINCT p.id) FILTER (WHERE p.current_job_title IS NOT NULL) 
        / NULLIF(count(DISTINCT p.id), 0), 1) AS employment_rate
FROM profiles p
WHERE p.role = 'alumni' AND p.approval_status = 'approved'
GROUP BY p.graduation_year, p.department
ORDER BY p.graduation_year DESC, p.department;
```

---

### H6. Mentorship Effectiveness Report (NEW)
**What it does:** Measures mentorship program effectiveness — do mentees get better jobs?

**SQL logic:**
```sql
-- Compare outcomes of mentored vs non-mentored students:
--   mentored: those with a completed mentorship_relationship
--   non-mentored: those without any mentorship_relationship
-- Metrics: placement_rate, avg_salary, time_to_first_job
SELECT
  CASE WHEN mr.id IS NOT NULL THEN 'mentored' ELSE 'non_mentored' END AS group_name,
  count(DISTINCT p.id) AS total,
  count(DISTINCT p.id) FILTER (WHERE ja.status = 'hired') AS placed,
  round(avg(j.salary_max) FILTER (WHERE ja.status = 'hired') / 100000, 2) AS avg_salary_lpa
FROM profiles p
LEFT JOIN mentorship_relationships mr ON mr.mentee_id = p.id AND mr.status = 'completed'
LEFT JOIN job_applications ja ON ja.applicant_id = p.id
LEFT JOIN jobs j ON j.id = ja.job_id
WHERE p.role = 'alumni'
GROUP BY group_name
```

**RPC:** `get_mentorship_effectiveness_report() RETURNS jsonb`

---

## I. Smart Alerts & Notifications

### I1. Batch-Specific Job Alerts (NEW)
**What it does:** Auto-creates job alerts for final-year students based on their department.

**SQL logic (trigger):**
```sql
-- When a student enters their final year (graduation_year = current_year + 1),
-- auto-create a job_alert with:
--   keywords = department_default_skills for their department
--   department = their department
--   experience_level = 'entry'
CREATE OR REPLACE FUNCTION auto_create_final_year_job_alert()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  IF NEW.graduation_year = extract(year from now())::int + 1
     AND NEW.role = 'student'
     AND NOT EXISTS (SELECT 1 FROM job_alerts WHERE user_id = NEW.id) THEN
    INSERT INTO job_alerts (user_id, keywords, department, experience_level, is_active)
    SELECT NEW.id, array_agg(skill), NEW.department, 'entry', true
    FROM department_default_skills WHERE department = NEW.department;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_auto_job_alert
AFTER INSERT OR UPDATE OF graduation_year, role ON profiles
FOR EACH ROW EXECUTE FUNCTION auto_create_final_year_job_alert();
```

---

### I2. Alumni Reunion Reminder (NEW)
**What it does:** Notifies alumni 3 months before their 5/10/15/20-year reunion.

**SQL logic (scheduled via pg_cron):**
```sql
-- Run daily:
SELECT p.id, p.full_name, p.graduation_year,
  extract(year from now())::int - p.graduation_year AS years_since
FROM profiles p
WHERE p.role = 'alumni'
  AND extract(year from now())::int - p.graduation_year IN (5, 10, 15, 20, 25)
  AND extract(month from now()) = 1  -- January, before the reunion season
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = p.id
      AND n.type = 'reunion_reminder'
      AND n.created_at >= date_trunc('year', now())
  )
-- Insert notifications for these alumni
```

---

### I3. Mentorship Session Reminder (NEW)
**What it does:** Reminds mentees of upcoming mentorship sessions 24 hours before.

**SQL logic (scheduled via pg_cron):**
```sql
-- Run daily:
SELECT mr.id, mr.mentor_id, mr.mentee_id, mr.scheduled_at
FROM mentorship_sessions mr
WHERE mr.scheduled_at BETWEEN now() + interval '23 hours' AND now() + interval '25 hours'
  AND mr.status = 'scheduled'
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = mr.mentee_id
      AND n.type = 'mentorship_reminder'
      AND n.metadata->>'session_id' = mr.id::text
  )
```

---

### I4. Job Deadline Approaching Alert (NEW)
**What it does:** Alerts students who saved a job but haven't applied, 3 days before the deadline.

**SQL logic (scheduled via pg_cron):**
```sql
SELECT sj.user_id, sj.job_id, j.title, j.deadline
FROM saved_jobs sj
JOIN jobs j ON j.id = sj.job_id
WHERE j.deadline BETWEEN now() + interval '2 days' AND now() + interval '4 days'
  AND NOT EXISTS (
    SELECT 1 FROM job_applications ja
    WHERE ja.job_id = sj.job_id AND ja.applicant_id = sj.user_id
  )
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.user_id = sj.user_id
      AND n.type = 'job_deadline'
      AND n.metadata->>'job_id' = sj.job_id::text
  )
```

---

### I5. Profile Completion Nudge (NEW)
**What it does:** Notifies users with incomplete profiles (missing skills, bio, education, work experience).

**SQL logic (scheduled weekly via pg_cron):**
```sql
SELECT p.id, p.full_name,
  (CASE WHEN p.bio IS NULL OR p.bio = '' THEN 1 ELSE 0 END
   + CASE WHEN p.skills IS NULL OR p.skills = '[]'::jsonb THEN 1 ELSE 0 END
   + CASE WHEN NOT EXISTS (SELECT 1 FROM education_history eh WHERE eh.user_id = p.id) THEN 1 ELSE 0 END
   + CASE WHEN p.current_job_title IS NULL AND p.role = 'alumni' THEN 1 ELSE 0 END
  ) AS missing_fields_count
FROM profiles p
WHERE p.approval_status = 'approved'
  AND p.last_seen >= now() - interval '30 days'  -- only active users
  AND (
    p.bio IS NULL OR p.bio = '' 
    OR p.skills IS NULL OR p.skills = '[]'::jsonb
    OR NOT EXISTS (SELECT 1 FROM education_history eh WHERE eh.user_id = p.id)
  )
-- Send notification: "Your profile is {completeness}% complete. Add {missing_field} to improve visibility."
```

---

## J. Scoring & Ranking

### J1. Profile Completeness Score (NEW)
**What it does:** Shows users how complete their profile is (0-100%).

**SQL logic:**
```sql
-- 10 fields, each worth 10 points:
SELECT
  p.id,
  (CASE WHEN p.full_name IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.bio IS NOT NULL AND p.bio != '' THEN 10 ELSE 0 END
   + CASE WHEN p.skills IS NOT NULL AND p.skills != '[]'::jsonb THEN 10 ELSE 0 END
   + CASE WHEN p.department IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.graduation_year IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.current_job_title IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.current_company IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.location IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN p.avatar_url IS NOT NULL THEN 10 ELSE 0 END
   + CASE WHEN EXISTS (SELECT 1 FROM education_history eh WHERE eh.user_id = p.id) THEN 10 ELSE 0 END
  ) AS completeness_score
FROM profiles p
```

**RPC:** `get_profile_completeness(p_user_id uuid) RETURNS jsonb`

---

### J2. Job Hotness Score (NEW)
**What it does:** Ranks jobs by "hotness" — how quickly they're getting views and applications.

**SQL logic:**
```sql
-- Score: views in last 7 days × 1 + applications in last 7 days × 5 + referrals × 10
SELECT
  j.id, j.title,
  (SELECT count(*) FROM job_views jv WHERE jv.job_id = j.id AND jv.created_at >= now() - interval '7 days') AS recent_views,
  (SELECT count(*) FROM job_applications ja WHERE ja.job_id = j.id AND ja.created_at >= now() - interval '7 days') AS recent_apps,
  (
    (SELECT count(*) FROM job_views jv WHERE jv.job_id = j.id AND jv.created_at >= now() - interval '7 days') * 1
    + (SELECT count(*) FROM job_applications ja WHERE ja.job_id = j.id AND ja.created_at >= now() - interval '7 days') * 5
    + (SELECT count(*) FROM job_applications ja WHERE ja.job_id = j.id AND ja.referred_by IS NOT NULL AND ja.created_at >= now() - interval '7 days') * 10
  ) AS hotness_score
FROM jobs j
WHERE j.is_active = true AND j.approval_status = 'approved'
ORDER BY hotness_score DESC
```

**RPC:** `get_hot_jobs(p_limit int) RETURNS jsonb`

---

### J3. Mentor Rating Score (NEW)
**What it does:** Ranks mentors by mentee feedback and successful mentorship count.

**SQL logic:**
```sql
SELECT
  mr.mentor_id,
  p.full_name,
  count(*) AS total_mentorships,
  count(*) FILTER (WHERE mr.status = 'completed') AS completed,
  round(avg(
    NULLIF(
      (mr.mentee_feedback::jsonb->>'rating')::numeric,
      NULL
    )
  ), 1) AS avg_rating
FROM mentorship_relationships mr
JOIN profiles p ON p.id = mr.mentor_id
GROUP BY mr.mentor_id, p.full_name
ORDER BY avg_rating DESC NULLS LAST, completed DESC
```

**RPC:** `get_top_mentors(p_limit int) RETURNS jsonb`

---

## K. Network Analysis

### K1. Connection Strength Score (NEW)
**What it does:** Scores how strong the connection is between two alumni (for "people you may know" suggestions).

**SQL logic:**
```sql
-- Score: same department (×3), same batch ±2 (×2), same company (×2), 
-- shared skills (×1), same location (×1), shared group membership (×1)
```

**RPC:** `get_connection_strength(p_user1 uuid, p_user2 uuid) RETURNS int`

---

### K2. "People You May Know" (NEW)
**What it does:** Suggests alumni the user likely knows but isn't connected to.

**SQL logic:**
```sql
-- Score: same department + same batch + shared group membership + same company
-- Exclude: already connected (connections table)
-- Limit: top 10 by score
SELECT
  p.id, p.full_name, p.headline,
  (CASE WHEN p.department = v_department THEN 3 ELSE 0 END
   + CASE WHEN p.graduation_year BETWEEN v_grad_year - 2 AND v_grad_year + 2 THEN 2 ELSE 0 END
   + CASE WHEN lower(p.current_company) = lower(v_current_company) THEN 2 ELSE 0 END
   + (SELECT count(*) FROM (
       SELECT gm1.group_id FROM group_members gm1 WHERE gm1.user_id = v_user_id
       INTERSECT
       SELECT gm2.group_id FROM group_members gm2 WHERE gm2.user_id = p.id
     ) shared) AS connection_score
FROM profiles p
WHERE p.id != v_user_id
  AND p.role = 'alumni' AND p.approval_status = 'approved'
  AND p.id NOT IN (
    SELECT recipient_id FROM connections WHERE requester_id = v_user_id
    UNION
    SELECT requester_id FROM connections WHERE recipient_id = v_user_id
  )
ORDER BY connection_score DESC
LIMIT 10
```

**RPC:** `get_people_you_may_know(p_user_id uuid, p_limit int) RETURNS jsonb`

---

### K3. Alumni Network Map (NEW)
**What it does:** Shows the distribution of alumni across companies, cities, and industries.

**SQL logic (materialized view):**
```sql
CREATE MATERIALIZED VIEW mv_alumni_distribution AS
SELECT
  lower(current_company) AS company,
  lower(current_location) AS city,
  lower(industry) AS industry,
  count(*) AS alumni_count
FROM profiles
WHERE role = 'alumni' AND approval_status = 'approved'
  AND current_company IS NOT NULL
GROUP BY 1, 2, 3;
```

---

## L. Content & Discovery

### L1. Trending Groups (NEW)
**What it does:** Shows groups with the most new members and posts in the last 30 days.

**SQL logic:**
```sql
SELECT
  g.id, g.name, g.category,
  (SELECT count(*) FROM group_members gm WHERE gm.group_id = g.id AND gm.created_at >= now() - interval '30 days') AS new_members,
  (SELECT count(*) FROM group_posts gp WHERE gp.group_id = g.id AND gp.created_at >= now() - interval '30 days') AS new_posts,
  (
    (SELECT count(*) FROM group_members gm WHERE gm.group_id = g.id AND gm.created_at >= now() - interval '30 days') * 2
    + (SELECT count(*) FROM group_posts gp WHERE gp.group_id = g.id AND gp.created_at >= now() - interval '30 days')
  ) AS trending_score
FROM groups g
WHERE g.is_approved = true AND g.is_archived = false
ORDER BY trending_score DESC
```

**RPC:** `get_trending_groups(p_limit int) RETURNS jsonb`

---

### L2. Trending Jobs by Department (NEW)
**What it does:** Shows the most-viewed jobs per department.

**SQL logic:**
```sql
SELECT j.department, j.id, j.title, j.company_name,
  count(jv.id) AS view_count
FROM jobs j
LEFT JOIN job_views jv ON jv.job_id = j.id
WHERE jv.created_at >= now() - interval '7 days'
  AND j.is_active = true
GROUP BY j.department, j.id, j.title, j.company_name
ORDER BY j.department, view_count DESC
-- Then: DISTINCT ON (department) to get top job per department
```

**RPC:** `get_trending_jobs_by_department(p_limit int) RETURNS jsonb`

---

### L3. "Recently Active Alumni" (NEW)
**What it does:** Shows alumni who logged in recently (for the directory "active" badge).

**SQL logic:**
```sql
SELECT id, full_name, headline, last_seen
FROM profiles
WHERE role = 'alumni' AND approval_status = 'approved'
  AND last_seen >= now() - interval '7 days'
  AND show_in_directory = true
ORDER BY last_seen DESC
```

**RPC:** `get_recently_active_alumni(p_limit int) RETURNS jsonb`

---

## M. Accreditation & Compliance Reports

### M1. NIRF Placement Report Export (NEW)
**What it does:** One-click export of placement data in NIRF format.

**SQL logic:**
```sql
-- NIRF requires: number of students placed, median salary, higher studies count
-- Per department, per graduating batch
SELECT
  p.department,
  p.graduation_year AS batch,
  count(DISTINCT p.id) AS total_students,
  count(DISTINCT p.id) FILTER (WHERE ja.status = 'hired') AS placed,
  count(DISTINCT p.id) FILTER (WHERE EXISTS (SELECT 1 FROM higher_studies_records hsr WHERE hsr.alumni_id = p.id)) AS higher_studies,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY j.salary_max) FILTER (WHERE ja.status = 'hired') AS median_salary
FROM profiles p
LEFT JOIN job_applications ja ON ja.applicant_id = p.id
LEFT JOIN jobs j ON j.id = ja.job_id
WHERE p.graduation_year = v_batch_year
GROUP BY p.department, p.graduation_year
```

**RPC:** `export_nirf_placement_report(p_batch_year int) RETURNS jsonb`

> **Note:** Requires the `higher_studies_records` table from PVOS Work Order 046.

---

### M2. NAAC Alumni Outcome Report (NEW)
**What it does:** Exports alumni outcome data for NAAC SSR.

**SQL logic:**
```sql
-- NAAC requires: alumni employment status, notable achievements, contributions to alma mater
SELECT
  p.department,
  p.graduation_year,
  count(DISTINCT p.id) AS total_alumni,
  count(DISTINCT p.id) FILTER (WHERE p.current_job_title IS NOT NULL) AS employed,
  count(DISTINCT p.id) FILTER (WHERE p.is_mentor = true) AS active_mentors,
  count(DISTINCT d.id) AS total_donors,
  sum(d.amount) AS total_donations,
  count(DISTINCT pa.id) AS total_achievements
FROM profiles p
LEFT JOIN donations d ON d.donor_id = p.id
LEFT JOIN profile_achievements pa ON pa.profile_id = p.id
WHERE p.role = 'alumni' AND p.approval_status = 'approved'
GROUP BY p.department, p.graduation_year
```

**RPC:** `export_naac_alumni_report() RETURNS jsonb`

---

## Summary: Feature Count by Family

| Family | Features | Already Built | New (SQL-only) |
|--------|----------|---------------|----------------|
| A. Job Matching | 7 | 3 | 4 |
| B. Mentor Matching | 4 | 1 | 3 |
| C. Event Matching | 4 | 1 | 3 |
| D. Group Matching | 4 | 0 | 4 |
| E. Alumni Directory | 4 | 0 | 4 |
| F. Company Matching | 2 | 0 | 2 |
| G. Placement Matching | 4 | 1 | 3 |
| H. Analytics & Reporting | 6 | 0 | 6 |
| I. Smart Alerts | 5 | 0 | 5 |
| J. Scoring & Ranking | 3 | 0 | 3 |
| K. Network Analysis | 3 | 0 | 3 |
| L. Content & Discovery | 3 | 0 | 3 |
| M. Accreditation Reports | 2 | 0 | 2 |
| **TOTAL** | **51** | **6** | **45** |

**45 new SQL-powered features** can be built without any AI, using the existing database schema + the patterns in Part 4.
