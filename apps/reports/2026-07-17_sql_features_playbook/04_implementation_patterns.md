# Part 4 — Reusable SQL Implementation Patterns

> Every feature in Parts 2 and 3 is built from the same 8 reusable SQL patterns. This file documents each pattern with a copy-paste-ready template.

---

## Pattern 1: Array Overlap Scoring

**Use case:** Match user skills/interests against job/event/group tags.

```sql
-- For text[] columns (jobs.skills, events.tags, groups.tags, mentor_profiles.areas_of_expertise)
SELECT count(*) AS overlap_count
FROM (
  SELECT unnest(target_array) AS item
  INTERSECT
  SELECT unnest(source_array)
) overlap;

-- For jsonb array columns (profiles.skills, profiles.interests)
SELECT count(*) AS overlap_count
FROM (
  SELECT jsonb_array_elements_text(profiles.skills) AS skill
  INTERSECT
  SELECT unnest(jobs.skills)
) overlap;

-- Scoring with weight:
CASE WHEN overlap_count > 0 THEN least(weight, overlap_count) ELSE 0 END
```

**Indexes needed:** GIN index on the array column (see Part 1 audit — `jobs.skills` and `profiles.skills` already have GIN indexes).

---

## Pattern 2: Weighted Exact-Match Scoring

**Use case:** Department, industry, location matching with different weights.

```sql
SELECT
  (CASE WHEN lower(p.department) = lower(j.department) THEN 3
        WHEN lower(p.department) ILIKE '%' || lower(j.department) || '%' THEN 2
        WHEN lower(j.department) ILIKE '%' || lower(p.department) || '%' THEN 2
        ELSE 0 END) AS dept_score,
  (CASE WHEN lower(p.industry) = lower(j.industry) THEN 2 ELSE 0 END) AS industry_score,
  (CASE WHEN lower(p.location) = lower(j.location) THEN 1
        WHEN lower(p.location) ILIKE '%' || lower(j.location) || '%' THEN 1
        ELSE 0 END) AS location_score,
  (dept_score + industry_score + location_score) AS total_score
```

**Indexes needed:** Trigram GIN indexes for ILIKE performance (already exist on profiles columns).

---

## Pattern 3: Cohort/Batch Derivation from Graduation Year

**Use case:** Ashwin's original example — derive career stage, batch, or seniority from graduation_year.

```sql
-- Career stage:
CASE
  WHEN p.graduation_year >= extract(year from now())::int - 1 THEN 'entry'
  WHEN p.graduation_year >= extract(year from now())::int - 4 THEN 'mid'
  WHEN p.graduation_year >= extract(year from now())::int - 10 THEN 'senior'
  ELSE 'veteran'
END AS career_stage

-- Batch proximity (for "similar batch" matching):
CASE
  WHEN p.graduation_year = v_target_year THEN 5
  WHEN abs(p.graduation_year - v_target_year) <= 2 THEN 3
  WHEN abs(p.graduation_year - v_target_year) <= 5 THEN 1
  ELSE 0
END AS batch_proximity_score

-- Should transition from student to alumni:
p.graduation_year = extract(year from now())::int
```

**Indexes needed:** B-tree index on `profiles.graduation_year` (does not exist yet — recommended in schema audit).

---

## Pattern 4: Match Reasons JSON (for UI Badges)

**Use case:** Every match score should return explainable reasons for the UI to display as badges.

```sql
SELECT
  jsonb_agg(
    jsonb_build_object(
      'field', reason_field,
      'label', reason_label,
      'weight', reason_weight
    )
  ) AS match_reasons
FROM (VALUES
  ('department', 'Same department: Computer Science', 3),
  ('skills', '5 matching skills: Python, SQL, React...', 2),
  ('location', 'Same location: Bangalore', 1)
) AS reasons(reason_field, reason_label, reason_weight)
WHERE reason_weight > 0
```

**Convention:** Always return `match_reasons` as a JSONB array of `{field, label, weight}` objects. The UI renders these as colored badges.

---

## Pattern 5: Materialized Views for Expensive Aggregates

**Use case:** Analytics dashboards, reports, distribution maps that don't need real-time data.

```sql
-- Create:
CREATE MATERIALIZED VIEW mv_example AS
SELECT ... GROUP BY ...;

-- Create unique index (required for CONCURRENTLY refresh):
CREATE UNIQUE INDEX idx_mv_example_id ON mv_example(id);

-- Refresh (non-blocking, can run while queries are in progress):
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_example;

-- Schedule refresh with pg_cron:
SELECT cron.schedule(
  'refresh_mv_example',
  '0 * * * *',  -- every hour
  'REFRESH MATERIALIZED VIEW CONCURRENTLY mv_example;'
);
```

**When to use:** Any feature that aggregates across thousands of rows (placement reports, alumni distribution, job funnels, engagement scores).

**When NOT to use:** Real-time features (job alerts, notification digests) — use direct queries instead.

---

## Pattern 6: Scheduled Jobs with pg_cron

**Use case:** Alerts, reminders, transitions, profile completion nudges.

```sql
-- Enable pg_cron (Supabase supports this):
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Schedule a daily job:
SELECT cron.schedule(
  'job_deadline_alerts',
  '0 9 * * *',  -- 9 AM daily
  $$
    INSERT INTO notifications (user_id, type, title, body, metadata)
    SELECT sj.user_id, 'job_deadline', 'Job deadline approaching',
           j.title || ' closes in 3 days',
           jsonb_build_object('job_id', j.id)
    FROM saved_jobs sj
    JOIN jobs j ON j.id = sj.job_id
    WHERE j.deadline BETWEEN now() + interval '2 days' AND now() + interval '4 days'
      AND NOT EXISTS (SELECT 1 FROM job_applications ja WHERE ja.job_id = sj.job_id AND ja.applicant_id = sj.user_id)
  $$
);

-- Unschedule:
SELECT cron.unschedule('job_deadline_alerts');
```

**Convention:** Always check for existing notifications before inserting (idempotency) to avoid duplicate alerts.

---

## Pattern 7: Triggers for Auto-Actions

**Use case:** Auto-create job alerts for final-year students, auto-suggest batch chapter groups on join.

```sql
CREATE OR REPLACE FUNCTION auto_action_on_profile_change()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp AS $$
BEGIN
  -- Auto-create job alert for final-year students
  IF NEW.graduation_year = extract(year from now())::int + 1
     AND NEW.role = 'student'
     AND NOT EXISTS (SELECT 1 FROM job_alerts WHERE user_id = NEW.id) THEN
    INSERT INTO job_alerts (user_id, keywords, department, experience_level, is_active)
    SELECT NEW.id, array_agg(skill), NEW.department, 'entry', true
    FROM department_default_skills WHERE department = NEW.department;
  END IF;

  -- Auto-suggest batch chapter group
  IF NEW.role = 'alumni' AND NEW.approval_status = 'approved' THEN
    INSERT INTO group_suggestions (user_id, group_id, reason)
    SELECT NEW.id, g.id, 'Your batch chapter: Class of ' || NEW.graduation_year::text
    FROM groups g
    WHERE g.category = 'Batch Chapter'
      AND (g.name ILIKE '%' || NEW.graduation_year::text || '%'
           OR g.tags @> ARRAY[NEW.graduation_year::text])
      AND g.is_approved = true AND g.is_archived = false
      AND NOT EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = g.id AND gm.user_id = NEW.id);
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_auto_action_on_profile
AFTER INSERT OR UPDATE OF graduation_year, role, approval_status ON profiles
FOR EACH ROW EXECUTE FUNCTION auto_action_on_profile_change();
```

**Security:** Always `SECURITY DEFINER` with `SET search_path = public, pg_temp`. Revoke from `PUBLIC`, grant to `authenticated` and `service_role`.

---

## Pattern 8: Deterministic Fallback Narrative Templates

**Use case:** When replacing AI narrative with SQL, use template strings with interpolated values.

```sql
-- In a RPC that returns a narrative:
SELECT
  CASE
    -- Job fit narrative
    WHEN match_percentage >= 80 THEN
      'Excellent match! You have ' || matched_count || ' of ' || total_count ||
      ' required skills' ||
      CASE WHEN missing_count > 0 THEN '. Growth area: ' || array_to_string(missing_skills[1:3], ', ') || '.'
           ELSE '.' END
    WHEN match_percentage >= 50 THEN
      'Good match. You have ' || matched_count || ' of ' || total_count ||
      ' required skills. Consider developing: ' || array_to_string(missing_skills[1:3], ', ') || '.'
    ELSE
      'This role requires skills you haven''t listed yet: ' || array_to_string(missing_skills[1:5], ', ') || '.'
  END AS narrative

-- Admin dashboard narrative:
SELECT
  'Hello ' || first_name || ', here''s your platform summary for ' ||
  to_char(now(), 'DD Mon YYYY') || '. ' ||
  new_users_count || ' new users this week, ' ||
  pending_approvals || ' approvals pending, ' ||
  new_jobs || ' new jobs posted.' AS greeting

-- Weekly digest intro:
SELECT
  'Hi ' || first_name || ', ' || matching_jobs_count ||
  ' new jobs matched your alerts this week.' AS digest_intro
```

**Convention:** Keep narratives under 2 sentences. The structured data (match_score, match_reasons, stats) is the primary value — the narrative is just a friendly wrapper.

---

## Implementation Priority

Based on impact and effort:

### P0 — Quick wins (1-2 days each, replace existing AI)
1. `transition_graduating_students` RPC — replaces `graduation-transition-agent` (the only AI function with NO fallback)
2. `get_admin_narrative` RPC — replaces `admin-narrative`
3. `get_notification_digest` RPC — replaces `smart-digest-summary`
4. `get_weekly_job_digest` RPC — replaces `send-weekly-digest` AI intro

### P1 — High-value new features (3-5 days each)
5. `department_default_skills` table + `generate_profile_template` RPC — replaces `generate-profile`
6. `get_job_fit_score` RPC — replaces `check-job-fit` AI narrative
7. `get_mentorship_plan_template` RPC — replaces `find-mentor-match` AI plan
8. `recommend_groups_for_user` RPC — new feature, no AI equivalent
9. `get_people_you_may_know` RPC — new feature, no AI equivalent

### P2 — Analytics & reporting (5-10 days each)
10. Materialized views: `mv_placement_analytics`, `mv_department_placement`, `mv_cohort_tracking`
11. `export_nirf_placement_report` RPC
12. `export_naac_alumni_report` RPC
13. `get_alumni_engagement_scores` RPC

### P3 — Alerts & triggers (2-3 days each)
14. `auto_create_final_year_job_alert` trigger
15. Job deadline approaching alert (pg_cron)
16. Alumni reunion reminder (pg_cron)
17. Profile completion nudge (pg_cron)

### P4 — Advanced matching (5-10 days each)
18. `recommend_jobs_by_career_trajectory` RPC
19. `recommend_jobs_by_salary_range` RPC
20. `predict_placement_probability` RPC
21. `get_mentorship_effectiveness_report` RPC

---

## New Indexes to Create

Before implementing any of the above, create these indexes (from the schema audit):

```sql
-- GIN indexes for array overlap queries:
CREATE INDEX idx_events_tags_gin ON public.events USING GIN (tags) WHERE tags IS NOT NULL;
CREATE INDEX idx_groups_tags_gin ON public.groups USING GIN (tags) WHERE tags IS NOT NULL;
CREATE INDEX idx_mentor_profiles_expertise_gin ON public.mentor_profiles USING GIN (areas_of_expertise) WHERE areas_of_expertise IS NOT NULL;
CREATE INDEX idx_placement_eligibility_dept_gin ON public.placement_eligibility_rules USING GIN (eligible_departments) WHERE eligible_departments IS NOT NULL;
CREATE INDEX idx_placement_eligibility_batches_gin ON public.placement_eligibility_rules USING GIN (eligible_batches) WHERE eligible_batches IS NOT NULL;
CREATE INDEX idx_resume_profiles_desired_jobs_gin ON public.resume_profiles USING GIN (desired_job_titles) WHERE desired_job_titles IS NOT NULL;
CREATE INDEX idx_resume_profiles_preferred_locations_gin ON public.resume_profiles USING GIN (preferred_locations) WHERE preferred_locations IS NOT NULL;

-- B-tree indexes for cohort/batch queries:
CREATE INDEX idx_profiles_graduation_year ON public.profiles (graduation_year) WHERE graduation_year IS NOT NULL;
CREATE INDEX idx_profiles_department ON public.profiles (department) WHERE department IS NOT NULL;
CREATE INDEX idx_jobs_department ON public.jobs (department) WHERE department IS NOT NULL;
CREATE INDEX idx_jobs_industry ON public.jobs (industry) WHERE industry IS NOT NULL;
```

---

## Security Checklist for New RPCs

Every new RPC in this playbook must follow this pattern:

```sql
CREATE OR REPLACE FUNCTION public.example_rpc(p_param uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  -- 1. Validate caller
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- 2. Validate input
  IF p_param IS NULL THEN
    RAISE EXCEPTION 'Parameter required';
  END IF;

  -- 3. Check authorization (if accessing other users' data)
  IF p_param != v_user_id AND NOT EXISTS (
    SELECT 1 FROM profiles WHERE id = v_user_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Not authorized';
  END IF;

  -- 4. Execute logic
  -- ...

  -- 5. Return result
  RETURN jsonb_build_object('success', true, 'data', result);
END;
$$;

-- 6. Revoke from PUBLIC and anon, grant to authenticated
REVOKE EXECUTE ON FUNCTION public.example_rpc(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.example_rpc(uuid) TO authenticated, service_role;
```

---

## Audit Trail Pattern

Every RPC that modifies data should log to `activity_events`:

```sql
INSERT INTO activity_events (
  actor_id, action, target_type, target_id, metadata, created_at
) VALUES (
  v_user_id, 'rpc.example_rpc', 'profile', p_param,
  jsonb_build_object('result', result), now()
);
```

This maintains the audit trail that `graduation-transition-agent` and other admin functions already use.
