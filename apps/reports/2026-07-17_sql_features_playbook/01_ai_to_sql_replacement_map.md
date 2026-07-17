# Part 1 — AI Features → Pure SQL Replacement Map

> For each of the 9 AI Edge Functions in ForgeCircle, this file maps the feature to a pure SQL/database implementation. Each entry includes: what the AI does today, what data is available, the SQL alternative (tables, columns, scoring logic, RPC signature), and a deterministic fallback narrative template.

---

## 1. `check-job-fit` → `rpc_get_job_fit_score`

### What AI does today
- Computes `matchPercentage` from skill overlap + department + location + experience
- Writes a 1-2 sentence encouraging summary
- Suggests 2-3 growth actions

### What's actually structured (no AI needed)
- `profiles.skills` (jsonb) vs `jobs.skills` (text[]) → array overlap
- `profiles.department` vs `jobs.department` → exact/partial match
- `profiles.current_location` vs `jobs.location` → exact/partial match
- `profiles.graduation_year` → career stage → `jobs.experience_level` match
- `profiles.current_job_title` presence → "has experience" signal

### SQL alternative

**New RPC:** `get_job_fit_score(p_user_id uuid, p_job_id uuid) RETURNS jsonb`

```sql
-- Scoring (same weights as the existing TypeScript computeMatchPercentage):
--   skills overlap: 70% weight
--   department match: +15%
--   location match: +10%
--   has experience: +5%
-- Returns: { matchPercentage, matchedSkills[], missingSkills[], confidence, matchReasons[] }
```

**Tables read:** `profiles`, `jobs`
**Fallback narrative template:**
```
"You have {matched.length} of {total} required skills{missing.length > 0 ? `. Growth area: ${missing.slice(0,3).join(', ')}.` : '.'}"
```

**Verdict:** ✅ **Already 90% done.** The TypeScript `computeSkillMatch` + `computeMatchPercentage` functions in `check-job-fit/index.ts` can be moved into a SQL RPC. The LLM is only writing the summary — a template handles that.

---

## 2. `find-mentor-match` → `recommend_mentors_for_user` (already exists)

### What AI does today
- Pre-filters mentors via `recommend_mentors_for_user` RPC (deterministic)
- Sends top 3 to LLM
- LLM generates 12-week plan + conversation starters + match reason

### What's actually structured
- `mentor_profiles.areas_of_expertise` (text[]) vs `profiles.skills` (jsonb) → overlap
- `profiles.industry` vs mentor's `profiles.industry` → match
- `profiles.department` vs mentor's `profiles.department` → match
- `mentor_profiles.is_accepting_mentees` → capacity signal

### SQL alternative

**Already built:** `recommend_mentors_for_user` does the scoring. The only missing piece is the 12-week plan.

**New RPC:** `get_mentorship_plan_template(p_mentor_id uuid, p_mentee_id uuid) RETURNS jsonb`

```sql
-- Generates a generic 12-week plan from the matched expertise areas:
-- Week 1-4:  "Foundations of {top_expertise_area}"
-- Week 5-8:  "Applied {second_expertise_area}"
-- Week 9-12: "Career strategy and {industry} navigation"
-- Conversation starters: templated from shared skills/industry
```

**Tables read:** `profiles`, `mentor_profiles`
**Fallback narrative template:**
```
"Mentor match based on {match_reasons[0].label}. Suggested focus: {top_expertise_area}."
```

**Verdict:** ✅ **Already 80% done.** The 12-week plan can be templated from the mentor's `areas_of_expertise` array. Conversation starters can be templated from shared skills.

---

## 3. `generate-alert-suggestions` → `rpc_extract_alert_from_text`

### What AI does today
- Extracts keywords, experience level, job type, location, salary from free-text job description
- Regex handles ~60% of cases; LLM handles the rest

### What's actually structured
When a job is **posted** (not described in free text), all these fields are already columns:
- `jobs.skills` (text[])
- `jobs.experience_level` (text)
- `jobs.job_type` (text)
- `jobs.location` (text)
- `jobs.salary_min`, `jobs.salary_max` (bigint)
- `jobs.department` (text)
- `jobs.industry` (text)

### SQL alternative

**Option A (preferred):** Don't parse free text at all. When a user describes what they want, show them a **filter picker** (department dropdown, skills multi-select, location autocomplete, salary slider) that writes directly to `job_alerts` columns.

**Option B (if free-text input is required):** `extract_alert_from_text(p_text text) RETURNS jsonb`

```sql
-- Pure SQL regex extraction using PostgreSQL's regexp_matches:
--   Keywords: regexp_matches(lower(p_text), '\b(react|node|python|...)\b', 'g')
--   Experience: CASE WHEN p_text ~* 'senior|lead' THEN 'senior' WHEN ...
--   Job type: CASE WHEN p_text ~* 'intern' THEN 'internship' WHEN ...
--   Location: unnest(ARRAY['bangalore','mumbai',...]) checking position(p_text, city)
--   Salary: substring(p_text from '(\d+)\s*lpa')::bigint * 100000
```

**Tables read:** none (pure function)
**Fallback narrative:** N/A (returns structured data)

**Verdict:** ✅ **Option A is the best UX.** Free-text parsing is a workaround for bad UI. A structured filter picker eliminates the AI need entirely.

---

## 4. `generate-profile` → `rpc_generate_profile_template`

### What AI does today
- Generates `headline`, `bio`, `suggestedSkills` for onboarding

### What's actually structured
- `profiles.department` → "Software Engineer" / "Mechanical Engineer" etc.
- `profiles.degree_program` → "B.Tech Computer Science"
- `profiles.graduation_year` → "{year} graduate"
- `profiles.current_job_title` → if present, use it
- `profiles.skills` → if present, use them; else suggest from department

### SQL alternative

**New RPC:** `generate_profile_template(p_user_id uuid) RETURNS jsonb`

```sql
-- Headline template:
--   "{current_job_title} at {current_company}" (if employed)
--   "{degree_program} graduate, {department}" (if student/fresher)
-- Bio template:
--   "{full_name} is a {degree_program} graduate from {institution_name}, "
--   "class of {graduation_year}. Specializes in {department}."
-- Suggested skills:
--   SELECT skill FROM department_default_skills WHERE department = p.department
--   (requires a new lookup table: department_default_skills)
```

**New table needed:** `department_default_skills(department text, skill text, priority int)` — a curated mapping of "Computer Science → [Python, Java, SQL, Data Structures, Algorithms]"

**Tables read:** `profiles`, `education_history`, `department_default_skills` (new)
**Fallback narrative:** templated from above

**Verdict:** ✅ **High feasibility.** The headline and bio are highly templatable. Suggested skills need a lookup table (one-time data entry per department).

---

## 5. `ai-job-post-assistant` → KEEP AI (with SQL pre-fill)

### What AI does today
- Helps employers write better job postings (title, description, requirements)

### What's actually structured
- `jobs.title`, `jobs.description`, `jobs.requirements`, `jobs.skills`, `jobs.department`, `jobs.experience_level`

### SQL alternative

**Partial:** Pre-fill structured fields from a template:

**New RPC:** `get_job_post_template(p_department text, p_experience_level text) RETURNS jsonb`

```sql
-- Returns a template job posting:
--   title: "{department} - {experience_level} role"
--   description: standard template for the department
--   requirements: standard requirements for the experience level
--   skills: SELECT skill FROM department_default_skills WHERE department = p_department
```

**But:** The LLM genuinely adds value here for natural language polish — making the description sound professional, suggesting better phrasing. This is one of the 2-3 features where AI is the right tool.

**Verdict:** ⚠️ **KEEP AI, but pre-fill with SQL template** so the LLM has a starting point (reduces tokens).

---

## 6. `admin-narrative` → `rpc_get_admin_narrative`

### What AI does today
- Generates an executive summary for the admin dashboard (greeting + sections with stats)

### What's actually structured
Everything. The AI is literally counting rows and writing sentences about the counts.

### SQL alternative

**New RPC:** `get_admin_narrative(p_admin_id uuid) RETURNS jsonb`

```sql
-- Returns:
-- {
--   greeting: "Hello {first_name}, here's your platform summary for {date}.",
--   sections: [
--     {
--       title: "User Growth",
--       stats: { total_alumni: 1234, new_this_week: 12, pending_approvals: 3 },
--       summary: "12 new alumni joined this week. 3 approvals pending."
--     },
--     {
--       title: "Job Activity",
--       stats: { total_jobs: 456, new_this_week: 8, pending_approvals: 2 },
--       summary: "8 new jobs posted. 2 pending approval."
--     },
--     ...
--   ]
-- }
-- All counts are pure SQL aggregations with WHERE created_at >= now() - interval '7 days'
```

**Tables read:** `profiles`, `jobs`, `events`, `activity_events`, `job_applications`, `mentorship_requests`
**Fallback narrative:** templated strings with interpolated counts

**Verdict:** ✅ **Trivially replaceable.** This is the clearest case — the AI is just counting and templating.

---

## 7. `smart-digest-summary` → `rpc_get_notification_digest`

### What AI does today
- Summarizes the user's unread notifications into a daily digest (summary, highlights, action items, categories)

### What's actually structured
- `notifications.type` (enum-ish)
- `notifications.title`, `notifications.body`
- `notifications.created_at`, `notifications.read`
- Group by type → count per type → templated summary

### SQL alternative

**New RPC:** `get_notification_digest(p_user_id uuid) RETURNS jsonb`

```sql
-- Returns:
-- {
--   summary: "You have {unread_count} unread notifications.",
--   highlights: [top 3 by priority/type],
--   actionItems: [notifications where type IN ('job_application', 'mentorship_request', 'event_invite')],
--   categories: [{ type: 'job', count: 5 }, { type: 'event', count: 2 }, ...],
--   unreadCount: 7,
--   totalCount: 15
-- }
-- All via GROUP BY notifications.type with COUNT(*), filtered by user_id and read = false
```

**Tables read:** `notifications`
**Fallback narrative:** templated from counts

**Verdict:** ✅ **Trivially replaceable.** GROUP BY + COUNT + template.

---

## 8. `send-weekly-digest` → `rpc_get_weekly_job_digest`

### What AI does today
- Sends weekly job digest email with AI-generated intro

### What's actually structured
- `job_alerts` (user's saved alert criteria)
- `jobs` created in the last 7 days matching the alert criteria
- Count of matching jobs

### SQL alternative

**New RPC:** `get_weekly_job_digest(p_user_id uuid) RETURNS jsonb`

```sql
-- Returns:
-- {
--   intro: "Hi {first_name}, {new_jobs_count} new jobs matched your alerts this week.",
--   jobs: [top 10 matching jobs with title, company, location, salary],
--   alertCount: 3,
--   totalMatches: 15
-- }
-- Matching logic: jobs.created_at >= now() - interval '7 days'
--   AND (jobs.skills && user's job_alert_keywords
--        OR jobs.department = user's alert_department
--        OR jobs.location ILIKE user's alert_location)
```

**Tables read:** `job_alerts`, `jobs`, `profiles`
**Fallback narrative:** "Hi {name}, {count} new jobs matched your alerts this week."

**Verdict:** ✅ **Trivially replaceable.** The intro is just a count + name interpolation.

---

## 9. `graduation-transition-agent` → `rpc_transition_graduating_students`

### What AI does today
- Transitions students to alumni when graduation_year = current year
- Suggests job alert updates via AI

### What's actually structured
- `profiles.graduation_year` = `extract(year from now())` → should transition
- `profiles.role` = 'student' → change to 'alumni'
- `job_alerts.keywords` → expand based on `profiles.department` (add department-specific skills)

### SQL alternative

**New RPC:** `transition_graduating_students() RETURNS jsonb`

```sql
-- 1. Find all students where graduation_year = extract(year from now())
-- 2. UPDATE profiles SET role = 'alumni' WHERE id IN (those students)
-- 3. For each transitioned student, UPDATE job_alerts SET keywords = 
--    array_union(keywords, department_default_skills WHERE department = student's department)
-- 4. Return { processed: count, transitioned: [...], alerts_updated: count }
```

**Tables read/written:** `profiles`, `job_alerts`, `department_default_skills` (new)
**Fallback narrative:** N/A (batch operation, no narrative needed)

**Verdict:** ✅ **Trivially replaceable.** This is the only AI function with NO fallback today — and it's the easiest to replace with pure SQL. This is a P1 fix candidate.

---

## Summary: AI Replacement Feasibility

| AI Function | SQL Replacement | Effort | Keep AI? |
|-------------|----------------|--------|----------|
| `check-job-fit` | `get_job_fit_score` RPC | LOW | Optional (narrative only) |
| `find-mentor-match` | `recommend_mentors_for_user` + `get_mentorship_plan_template` | LOW | Optional (narrative only) |
| `generate-alert-suggestions` | Filter picker UI (no parsing needed) | LOW | No |
| `generate-profile` | `generate_profile_template` RPC + `department_default_skills` table | MEDIUM | No |
| `ai-job-post-assistant` | `get_job_post_template` RPC (pre-fill only) | LOW | **YES** (polish) |
| `admin-narrative` | `get_admin_narrative` RPC | LOW | No |
| `smart-digest-summary` | `get_notification_digest` RPC | LOW | No |
| `send-weekly-digest` | `get_weekly_job_digest` RPC | LOW | No |
| `graduation-transition-agent` | `transition_graduating_students` RPC | LOW | No |

**Result: 8 of 9 AI functions can be fully replaced with SQL. 1 (`ai-job-post-assistant`) should keep AI for natural language polish but pre-fill with SQL template.**

---

## New Table Required

### `department_default_skills`
A curated lookup table mapping each department to its default skills. This is the only new table needed for the SQL replacements.

```sql
CREATE TABLE public.department_default_skills (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  department text NOT NULL,
  skill text NOT NULL,
  priority int DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  UNIQUE(department, skill)
);

-- Example seed data:
INSERT INTO public.department_default_skills (department, skill, priority) VALUES
  ('Computer Science', 'Python', 1),
  ('Computer Science', 'Java', 2),
  ('Computer Science', 'SQL', 3),
  ('Computer Science', 'Data Structures', 4),
  ('Computer Science', 'Algorithms', 5),
  ('Mechanical Engineering', 'AutoCAD', 1),
  ('Mechanical Engineering', 'SolidWorks', 2),
  ('Mechanical Engineering', 'Thermodynamics', 3),
  ('Electronics', 'VLSI', 1),
  ('Electronics', 'Embedded Systems', 2),
  ('Electronics', 'Verilog', 3);
```

This table powers: `generate_profile_template`, `transition_graduating_students`, and `get_job_post_template`.
