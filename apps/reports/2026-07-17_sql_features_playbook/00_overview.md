# ForgeCircle SQL Features Playbook — Overview

> **Created:** 2026-07-17
> **Project:** PROJ-FORGECIRCLE
> **Author:** @SaaSArchitect + @DatabaseRLS + @FounderCTO
> **Mode:** Forge OS Library Discovery Mode → Build Playbook
> **Status:** Read-only audit + build playbook. No code changes made. Each feature includes the exact SQL/RPC/table design needed to implement it without AI.

---

## The Premise

ForgeCircle currently has **9 AI-powered Edge Functions** (out of 25 total). Most of them do work that could be done with **pure SQL** — using array overlaps, weighted scoring, ILIKE matching, enum equality, cohort math, and materialized views. The AI is mostly used for narrative generation ("write a friendly summary") on top of structured data that's already deterministic.

This playbook answers two questions:

1. **Audit:** For each existing AI feature, what is the pure-SQL/database alternative?
2. **Expand:** Beyond what's currently AI, what *other* features can we build with pure SQL/database that would otherwise tempt us to use AI?

The pattern Ashwin already proved (year + batch + department job matching) is the template: **structured columns + weighted scoring = no AI needed.**

---

## File Structure

| File | Contents |
|------|----------|
| `00_overview.md` | This file — audit summary, principles, file index |
| `01_ai_to_sql_replacement_map.md` | Each of the 9 AI features → pure SQL alternative (tables, columns, scoring logic, RPC signature, fallback narrative) |
| `02_sql_features_catalog_part1.md` | All possible SQL-powered features — Matching & Recommendation family (jobs, mentors, events, groups, alumni, companies, placements) |
| `03_sql_features_catalog_part2.md` | All possible SQL-powered features — Analytics, Alerts, Scoring, Cohort, Network, Content families |
| `04_implementation_patterns.md` | Reusable SQL patterns (array overlap, weighted scoring, cohort derivation, match-reasons JSON, materialized views, triggers, scheduled refresh) |
| `05_stakeholder_experience_design.md` | 20-persona council report — how all 45 features should be designed/presented so every stakeholder feels great (dashboard layout, copy, CTAs, empty states, mobile, trust markers, wow moments) |
| `06a_wave1_features_1-6.md` | Wave 1 (Week 1-2) feature design specs — Profile Score, Recommended Jobs/Mentors/Events, Alumni at Company, People You May Know — with all 20 personas applied per feature |
| `06b_wave2_features_7-11.md` | Wave 2 (Week 3-4) feature design specs — Placement Analytics, Dept Report, Job Funnel, Drive Matching, Deadline Alert — with all 20 personas applied per feature |
| `06c_wave3_features_12-16.md` | Wave 3 (Week 5-6) feature design specs — Engagement Score, Cohort Tracking, Career Trajectory, Batch Chapter, Reunion Reminder — with all 20 personas applied per feature |
| `06d_wave4_features_17-20.md` | Wave 4 (Week 7-8) feature design specs — NIRF Report, NAAC Report, Mentorship Impact, Placement Outlook — with all 20 personas applied per feature |

---

## Audit Summary — What Exists Today

### AI Edge Functions (9 total)

| # | Function | AI Used For | Has Deterministic Fallback? | SQL Replacement Feasibility |
|---|----------|-------------|----------------------------|-----------------------------|
| 1 | `check-job-fit` | Skill match %, summary, suggested actions | ✅ Hybrid v2 (deterministic scoring + AI narrative) | **HIGH** — `recommend_jobs_for_user` already does the scoring |
| 2 | `find-mentor-match` | Mentor ranking, 12-week plan, conversation starters | ✅ Hybrid v2 (deterministic RPC pre-filter + AI narrative) | **HIGH** — `recommend_mentors_for_user` already does the ranking |
| 3 | `generate-alert-suggestions` | Extract keywords/exp/location/salary from free text | ✅ Hybrid v2 (regex first, LLM fallback) | **MEDIUM** — regex handles ~60%; structured job fields could replace more |
| 4 | `generate-profile` | Headline, bio, suggested skills for onboarding | ✅ Via llmProxy | **MEDIUM** — can template from `department + current_job_title + skills` |
| 5 | `ai-job-post-assistant` | Job posting structure extraction + improvement | ✅ Via llmProxy | **LOW** — genuinely benefits from LLM for natural language polish |
| 6 | `admin-narrative` | Executive summary for admin dashboard | ✅ Returns stats-only fallback | **HIGH** — pure SQL aggregations + templated narrative |
| 7 | `smart-digest-summary` | Daily notification digest summary | ✅ Via llmProxy | **HIGH** — group notifications by type, count, templated summary |
| 8 | `send-weekly-digest` | AI intro for weekly job digest email | ✅ Generic intro if no Groq | **HIGH** — count new jobs matching user's alerts, templated intro |
| 9 | `graduation-transition-agent` | Transition students → alumni, suggest alert updates | ❌ **NO fallback** | **HIGH** — `graduation_year = extract(year from now())` + alert keyword expansion |

### Deterministic RPCs Already Built (4 with scoring logic)

| RPC | Scoring Weights | Status |
|-----|-----------------|--------|
| `recommend_jobs_for_user` | dept ×3, industry ×2, skills ×2, location ×1, experience ×1 | ✅ Live |
| `recommend_mentors_for_user` | expertise ×3, industry ×2, dept ×1, capacity ×1 | ✅ Live |
| `recommend_events_for_user` | tags/interests ×2, dept ×2, industry ×2, location ×1 | ✅ Live |
| `search_jobs_with_education` | degree-level + department structured match | ✅ Live (drift issue — see RCA) |
| `check_student_eligibility` | Rule-based: min_cgpa, max_backlogs, eligible_departments[], eligible_batches[] | ✅ Live |

### Database Schema Available for SQL Features

- **180+ tables**, **844 functions** (most are CRUD/triggers)
- **27 array columns** across profiles, jobs, events, groups, mentor_profiles, placement_eligibility_rules, resume_profiles, job_applications — all usable for overlap/intersection scoring
- **21 enum columns** — all usable for exact-match scoring
- **25+ date/timestamp columns** — all usable for cohort/batch/time-based logic
- **GIN indexes** on `jobs.skills`, `profiles.skills`, trigram indexes on 10 profile text columns
- **No materialized views** yet — opportunity for pre-computed analytics
- **No pgvector** — all matching is deterministic SQL

---

## Core Principles

### 1. Structured columns beat free-text AI
If the data is in a column (`department`, `graduation_year`, `skills[]`, `industry`), SQL can match it. AI is only needed when the data is in unstructured text (`description`, `bio`, `requirements`).

### 2. Weighted scoring is just `CASE WHEN ... THEN N` arithmetic
Every "AI match score" is reproducible as a sum of weighted boolean/overlap expressions. The pattern is:

```sql
(CASE WHEN exact_match THEN 3
      WHEN partial_match THEN 2 ELSE 0 END
 + CASE WHEN array_overlap > 0 THEN least(2, overlap_count) ELSE 0 END
 + ...) AS match_score
```

### 3. Match reasons are free
The same `CASE WHEN` expressions that compute the score can build a `jsonb_agg(jsonb_build_object('field',..., 'label',...))` array — giving the UI its explanation badges for zero extra cost.

### 4. Cohort math is `extract(year from now()) - graduation_year`
Year/batch/department matching — Ashwin's original example — is a one-liner:

```sql
CASE
  WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
  WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
  ELSE 'senior'
END
```

### 5. AI should be the *enrichment*, not the *engine*
If the engine (scoring, ranking, filtering) is deterministic, the AI only needs to write a 2-sentence narrative. And if the AI is down, a templated narrative from the structured data is a perfectly good fallback.

### 6. Materialized views for expensive aggregates
Any analytics feature that would tempt you to call an LLM to "summarize the data" can be pre-computed as a materialized view refreshed every hour/day by `pg_cron`.

---

## Cost Impact (Estimate, Not Verified)

Based on the hybrid conversion commit messages (which claim ~75% LLM cost reduction on 3 functions), extending the same pattern to all 9 AI functions could eliminate LLM calls entirely for 6-7 of them, keeping AI only for:

- `ai-job-post-assistant` — genuinely benefits from natural language polish on job descriptions
- `tone-rewrite` — genuinely a language task (rewriting messages in different tones)
- Optional enrichment on `check-job-fit` and `find-mentor-match` (the 2-sentence narrative)

**Estimated LLM call reduction: 85-90%** if all SQL alternatives in this playbook are implemented.

> ⚠️ **ClaimSafety note:** This is an estimate based on commit message claims that were not verified by smoke tests (E2E tests skipped due to missing `CANONICAL_TEST_PASSWORD`). Actual savings require deployment + production traffic analysis.
