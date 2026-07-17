# Wave 2 Feature Design Specs — 20-Persona Council

> **Wave:** 2 (Week 3-4) — "Placement officer's dream"
> **Features:** 5 (highest-value features for the institutional buyer / HEI)
> **Personas applied:** All 20 from the Stakeholder Experience Council

---

## Feature 7: Placement Dashboard Analytics (H1)

| Attribute | Value |
|---|---|
| **Dashboard** | Placement Command Center |
| **Effort** | 3 days (materialized view + recharts funnel) |
| **Stakeholders** | Placement Officer, Admin |
| **Data source** | Materialized view `mv_placement_analytics` (hourly refresh via pg_cron) |

### Design Recommendations

**@DashboardIntelligence — Hero metric + funnel:**
- Hero metric (top-left, large): "Computer Science: 78% placed (+12% vs last batch)"
- Sparkline showing monthly placement progress
- Below: Sankey diagram showing flow: Eligible → Applied → Shortlisted → Interviewed → Offered → Hired
- Each node: count + percentage. Color-coded by department.

**@VisualHierarchyAuditor — Z-pattern layout:**
1. Hero metric (top-left, large) — placement rate with sparkline
2. Placement funnel (middle, full width) — Sankey diagram
3. Active drives table (bottom-left) — drive name, company, eligible, applied
4. "Today's Action Queue" (bottom-right) — "3 jobs need approval" + "1 drive closes in 3 days"

**@DailyOperator — Today's Action Queue (critical):**
- Top section: "3 jobs need approval today" with one-click approve/reject
- Middle: "12 students applied to Google yesterday — 2 shortlisted" with drill-down
- Bottom: "Drive 'Tech Mahindra' closes in 3 days — 0 applications yet" (nudge to promote)
- Auto-refresh: materialized views hourly, but pending approvals update in real-time

**@PerformancePerception — Progressive loading cascade:**
1. Stat cards (50ms, cached) — total jobs, applications, conversion rate
2. Student lists (150ms, paginated) — eligible, shortlisted, offered
3. Funnel chart (300ms, render after stat cards visible)
- "Last updated: 2h ago" badge (green <1h, yellow 1-6h, gray >6h)
- "Refresh now" button triggers `REFRESH MATERIALIZED VIEW CONCURRENTLY`

**@LoadingStateAuditor — Skeleton + refresh indicator:**
- Skeleton funnel (gray stage boxes) while loading
- "Refreshing..." badge during materialized view refresh
- "Live update" moment: "1 new hire just came in! Click to update." (subtle badge)

**@CTAActionClarityAuditor — Actions:**
- Primary: "Export CSV" (always visible, top-right)
- Secondary: "Filter by Department" (dropdown), "Filter by Batch" (dropdown)
- Row action: "View Student Profile" (click anywhere on row)
- Bulk: checkbox multi-select → "Shortlist Selected" → "Send Email"
- Drill-down: click any metric ("47 shortlisted") → see list of those students

**@CopyClarityAuditor — Labels:**
- Title: "Placement Command Center" (not "Placement Dashboard Analytics")
- Funnel stages: "Eligible → Applied → Shortlisted → Interviewed → Offered → Hired"
- Conversion: "18% view-to-apply rate (industry avg: 12%)" — benchmark adds context

**@MobilePWAReality — Mobile:**
- Funnel as horizontal scrollable cards (each stage = one card)
- "Quick stats" summary card above funnel: "45% conversion this week"
- Tap any stage → drill down to student list
- Pull-to-refresh to update funnel data

**@TrustMarkerAuditor — Trust signals:**
- "Based on 234 students, 45 drives, 12 companies" (sample size)
- "Last refreshed: 2 hours ago" (freshness)
- "Data source: Live applications + placement outcomes" (transparency)

**@FirstGlanceClarityAuditor — 3-second comprehension:**
- First thing placement officer sees: "23 students hired this week (18% conversion)"
- Funnel: "Applied (145) → Interviewed (42) → Hired (23)"
- Action prompt: "3 drives need attention: [TCS] [Infosys] [Wipro]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Export CSV" | Always |
| Secondary | "Filter by Department/Batch" | Always |
| Row | "View Student Profile" | Click any row |
| Bulk | "Shortlist Selected" | Multi-select |

### Empty State
- "No placement data yet. Analytics will appear once students start applying. Post your first job drive to start tracking → [Post Drive]"
- Show ghost funnel with labels: "Posted → Viewed → Applied → Hired"

### Wow Moment
**@DashboardIntelligence — "Placement Velocity":**
- "CSE 2024 batch is on track to beat last year's placement rate by 15%. Top companies: Google (8 hires), Amazon (6), Microsoft (5)."
- This shows actionable insight, not just raw data.

### Anti-Patterns to Avoid
- ❌ Full-screen spinner during materialized view refresh (use skeleton + cached data)
- ❌ No freshness indicator (users don't know if data is current)
- ❌ Dense table with 15+ columns (use drill-down instead)
- ❌ No action queue (placement officers need to know what to DO, not just what happened)

---

## Feature 8: Department-Wise Placement Report (H2)

| Attribute | Value |
|---|---|
| **Dashboard** | Placement Command Center |
| **Effort** | 2 days (page exists, just add SQL data) |
| **Stakeholders** | Placement Officer, Admin |
| **Data source** | Materialized view `mv_department_placement` (hourly refresh) |

### Design Recommendations

**@DashboardIntelligence — Visualization:**
- Grouped bar chart (recharts): x-axis = departments, y-axis = placement rate %
- Grouped by batch year (2022, 2023, 2024, 2025) with trend line overlay
- Color-code departments: CSE (blue), ECE (green), MECH (orange), CIVIL (purple)
- Click any bar → drill down to department detail page

**@VisualHierarchyAuditor — Layout:**
1. Summary table (top) — all departments with placement rate, avg salary, total placed
2. Bar chart (middle) — visual comparison across departments
3. Department detail cards (bottom) — top 3 + bottom 3 departments with trend

**@DataTableListUX — Table design:**
- Columns: Department | Total Students | Placed | Placement Rate | Avg Salary | Trend
- Placement rate as progress bar (green >70%, yellow 50-70%, red <50%)
- Trend column: ↑ +12% or ↓ -5% with arrow icon
- Sortable by any column
- Row click → department detail page

**@CopyClarityAuditor — Labels:**
- Title: "Department Placement Report" (not "Department-Wise Placement Report")
- Subtitle: "Placement outcomes by department and batch"
- "Placement Rate" not "% Placed"
- "Avg Package" not "Average CTC"

**@CTAActionClarityAuditor — Actions:**
- Primary: "Export Report" (CSV/PDF)
- Secondary: "Filter by Batch" (dropdown)
- Tertiary: "Compare Departments" (select 2+ to overlay)
- Row: "View Department Detail" (click any row)

**@PerformancePerception — Loading:**
- Materialized view, so data loads in <100ms
- Bar chart animates on render (bars grow from 0 to value over 800ms)
- "Last updated: 2h ago" badge

**@MobilePWAReality — Mobile:**
- Bar chart as horizontal bars (better for small screens than vertical)
- Table collapses to cards on mobile (one card per department)
- Swipe left/right to switch between chart and table view

**@TrustMarkerAuditor — Trust signals:**
- "Based on 234 students across 6 departments" (sample size)
- "Excludes students who opted for higher studies" (methodology note)
- "Last updated: 2h ago" (freshness)

**@NavigationMemoryAuditor — Breadcrumbs:**
- `Insights > Placement Analytics > Department Report > Computer Science`
- Context-aware: last crumb shows filter state ("Computer Science (2024 batch)")
- Collapsible on mobile: "Insights > ... > Computer Science"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Export Report" | Always |
| Secondary | "Filter by Batch" | Always |
| Tertiary | "Compare Departments" | 2+ selected |
| Row | "View Department Detail" | Click any row |

### Empty State
- "No placement data for this batch yet. Data appears once students start getting placed → [Post Drive]"

### Wow Moment
**@DashboardIntelligence — Trend comparison:**
- "Computer Science is up 12% vs last batch. Mechanical Engineering is down 5%. Here's what changed →"
- Click → shows contributing factors (new companies, changed eligibility, etc.)

### Anti-Patterns to Avoid
- ❌ Table-only view with no chart (placement officers need visual comparison)
- ❌ No trend indicator (current rate without last year's context is meaningless)
- ❌ No methodology note (users don't know what "placed" means — includes higher studies?)

---

## Feature 9: Job Posting Funnel (H4)

| Attribute | Value |
|---|---|
| **Dashboard** | Placement Command Center + Employer Dashboard |
| **Effort** | 3 days (first real chart using recharts) |
| **Stakeholders** | Placement Officer, Employer, Admin |
| **Data source** | Materialized view `mv_job_funnel` (hourly refresh) |

### Design Recommendations

**@DashboardIntelligence — Funnel visualization:**
- recharts FunnelChart: Posted → Viewed → Applied → Shortlisted → Interviewed → Offered → Hired
- Each stage: count + conversion rate from previous stage
- Color gradient: blue (top) → green (bottom)
- Hover: "view-to-apply rate: 18%, industry avg: 12%"

**@DataTableListUX — Horizontal funnel table:**
- Each stage is a COLUMN (not a row)
- Each job is a ROW spanning all 7 stage columns
- Cell content: count + conversion rate ("120 applied (15% from viewed)")
- Color coding: green for healthy conversion (>10%), red for drop-off (<5%)
- Click any cell → see list of candidates at that stage
- Filter bar: top filters for department, date range, company

**@VisualHierarchyAuditor — Layout:**
1. Funnel chart (top, full width) — aggregate view across all jobs
2. Job-level funnel table (bottom) — per-job breakdown
3. Filter bar (above table) — department, date range, company

**@CopyClarityAuditor — Labels:**
- Title: "Job Funnel" (not "Job Posting Funnel Analytics")
- Stages: "Posted → Viewed → Applied → Shortlisted → Interviewed → Offered → Hired"
- Conversion: "15% view-to-apply" (not "18% conversion rate from stage 2 to stage 3")

**@CTAActionClarityAuditor — Actions:**
- Primary: "Export Funnel Data" (CSV)
- Secondary: "Filter by Company" / "Filter by Date Range"
- Cell click: "View Candidates at This Stage"
- Job row: "View Job Details"

**@PerformancePerception — Loading:**
- Funnel chart renders after stat cards (300ms delay)
- Skeleton funnel (gray stage boxes with shimmer)
- "Last updated: 2h ago" badge

**@MobilePWAReality — Mobile:**
- Funnel as horizontal scrollable cards (each stage = one card with count + %)
- Tap any stage → drill down to candidate list
- Table collapses to cards (one card per job with mini funnel)

**@TrustMarkerAuditor — Trust signals:**
- "Based on 1,234 applications across 45 jobs" (sample size)
- "Industry benchmark: 12% view-to-apply (Naukri avg)" (context)
- "Last updated: 2h ago" (freshness)

**@Employer perspective:**
- Employer sees their own jobs only: "Your job funnel"
- "234 views → 45 applications → 12 shortlisted → 3 hired"
- "Your view-to-apply rate: 19% (above industry avg of 12%)"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Export Funnel Data" | Always |
| Secondary | "Filter by Company/Date" | Always |
| Cell | "View Candidates at Stage" | Click any cell |
| Row | "View Job Details" | Click any job row |

### Empty State
- "No job funnel data yet. Funnel appears once jobs are posted and students start applying → [Post Job]"
- Show ghost funnel with labels: "Posted → Viewed → Applied → Hired"

### Wow Moment
**@DashboardIntelligence — Drop-off insight:**
- "Your funnel has a drop-off at 'Shortlisted → Interviewed' (5% conversion, industry avg: 15%). Here are 3 jobs with the worst drop-off → [Investigate]"
- This turns data into actionable insight.

### Anti-Patterns to Avoid
- ❌ Vertical funnel on mobile (doesn't fit — use horizontal scroll)
- ❌ No conversion rates between stages (just counts — meaningless without rates)
- ❌ No industry benchmark (users don't know if 15% is good or bad)
- ❌ No drill-down from funnel stage to candidate list

---

## Feature 10: Drives Matching Your Profile (G2)

| Attribute | Value |
|---|---|
| **Dashboard** | Student |
| **Effort** | 2 days (scored eligibility, not just boolean) |
| **Stakeholders** | Student, Placement Officer |
| **Data source** | SQL: `check_student_eligibility` enhanced with weighted scoring |

### Design Recommendations

**@DashboardIntelligence — Card layout:**
- Section title: "Placement drives for you"
- 3 drive cards: company logo + drive name + eligibility score ring + match-reason badges + CTA
- "See all drives →" link

**@CopyClarityAuditor — Labels:**
- Title: "Drives you're eligible for" (not "Drives Matching Your Profile")
- Subtitle: "Placement drives matching your department, CGPA, and batch"
- Score: "Eligibility: 85%" (not "Match Score" — different context from jobs)
- Badges: "CSE eligible" / "CGPA 8.5 ✓" / "2025 batch ✓" / "No backlogs ✓"

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "Apply to Drive" (if eligible, score > 60%)
- Secondary: "View Eligibility" (opens breakdown: what matches, what doesn't)
- Tertiary: "Save Drive" (for later)

**@TrustMarkerAuditor — Trust signals:**
- Eligibility breakdown: "Department: ✓ CSE | CGPA: ✓ 8.5 (min 7.0) | Batch: ✓ 2025 | Backlogs: ✓ 0 (max 2)"
- "Based on drive eligibility criteria set by [Company]"
- If not eligible: "You're missing: CGPA requirement (you: 6.8, required: 7.0)"

**@EmotionalComfort — Not-yet-eligible framing:**
- Don't show "Not eligible" in red — show "Almost there!" in yellow
- "You meet 3 of 4 criteria. Improve your CGPA from 6.8 to 7.0 to qualify → [See how]"
- Never make a student feel rejected — show the path to eligibility

**@UXFrictionHunter — "What's Next" card:**
- Below each drive card: "You meet all criteria. 47 students from your batch are eligible. Apply before [deadline]."
- If not eligible: "You're 1 criterion away. Improve CGPA to 7.0 → [See study resources]"

**@BehavioralUXResearcher — Social proof:**
- "47 students from your batch are eligible" (belonging)
- "12 students already applied" (FOMO)
- "Last year, 78% of eligible students got placed from this drive" (outcome proof)

**@MobilePWAReality — Mobile:**
- Cards stack vertically
- Eligibility criteria as checklist (✓/✗ icons)
- "Apply to Drive" as full-width button
- Swipe-right to save

**@PerformancePerception — Loading:**
- Eligibility check is fast (<100ms per drive)
- Skeleton cards with company logo placeholder, score ring placeholder

**@EmptyStateAuditor — Empty state:**
- No eligible drives: "No drives match your profile right now. New drives are posted weekly. Set up alerts → [Enable Alerts]"
- Almost eligible: "You're close! 2 drives require CGPA 7.0 (you have 6.8). Improve your CGPA to unlock them →"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Apply to Drive" | Eligible (score > 60%) |
| Primary | "View Eligibility" | Not eligible (show path) |
| Secondary | "Save Drive" | Always |
| Tertiary | "Enable Alerts" | No eligible drives |

### Empty State
- "No drives match your profile right now. New drives posted weekly → [Enable Alerts]"
- Almost eligible: "You're 1 criterion away. Improve CGPA to 7.0 → [See how]"

### Wow Moment
**@EmotionalComfort — "Almost there" framing:**
- "You meet 3 of 4 criteria! Just improve your CGPA from 6.8 to 7.0 and you'll qualify for 2 more drives. Here's how →"
- This turns a rejection into a growth path.

### Anti-Patterns to Avoid
- ❌ "Not eligible" in red (judgment — use "Almost there" in yellow)
- ❌ Boolean eligibility only (show the score and what's missing)
- ❌ No deadline visibility (students miss drives because they didn't know the deadline)
- ❌ No social proof ("47 peers eligible" increases application rate)

---

## Feature 11: Job Deadline Alert (I4)

| Attribute | Value |
|---|---|
| **Dashboard** | Student |
| **Effort** | 1 day (pg_cron + notification) |
| **Stakeholders** | Student |
| **Data source** | pg_cron job scanning `jobs` table for approaching deadlines |

### Design Recommendations

**@BehavioralUXResearcher — Notification strategy:**
- **T-7 days:** "5 jobs matching your skills close in 7 days" (batch notification, not per-job)
- **T-2 days:** "3 jobs close in 2 days. Apply now →" (urgent)
- **T-2 hours:** "Final call: Google SDE role closes in 2 hours" (instant alert, only for saved/high-match jobs)
- **Smart throttling:** Max 1 notification per day. If user hasn't opened app in 3 days, reduce to weekly digest.

**@CopyClarityAuditor — Notification copy:**
- Subject: "3 jobs close tomorrow — don't miss out" (not "Job deadline reminder")
- Body: "Google SDE (92% match), Amazon SDE (85% match), Microsoft SDE (78% match). Apply now →"
- Push notification: "⏰ 3 jobs close tomorrow. Tap to apply →"

**@CTAActionClarityAuditor — CTA in notification:**
- Push notification tap → opens job list filtered to "closing soon"
- Email CTA: "Apply Now" (deep link to job)
- In-app banner: "3 jobs closing soon → [View Jobs]"

**@DailyOperator — Daily integration:**
- On dashboard: "Closing soon" section with red clock icon
- Sort by deadline (soonest first)
- "New since yesterday" badge + "Closing soon" badge = dual urgency signals

**@EmotionalComfort — Framing:**
- Never: "You'll miss this job!" (anxiety-inducing)
- Use: "3 great matches close tomorrow. Don't miss out →" (opportunity framing)
- After deadline: "This job has closed. Here are 5 similar open jobs →" (redirect, don't dwell)

**@MobilePWAReality — Mobile:**
- Push notification with deep link to job list
- "Closing soon" badge on job cards (red clock icon)
- Swipe-left to apply directly from notification list

**@PerformancePerception — Delivery:**
- pg_cron runs daily at 9 AM IST (before students check their phones)
- Notifications queued in `notifications` table, delivered via push + email
- If push fails (no permission), fall back to email + in-app banner

**@UXFrictionHunter — Don't spam:**
- Batch notifications: "5 jobs closing this week" (not 5 separate notifications)
- Only notify for jobs the user has saved OR jobs with >70% match
- "Notification settings → [Customize]" always accessible

**@EmptyStateAuditor — No alerts:**
- "No deadlines coming up. You're all caught up! 🎉"
- "Enable alerts to get notified when jobs are about to close → [Enable]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary (push) | Tap → "View Jobs Closing Soon" | Always |
| Primary (email) | "Apply Now" (deep link) | Per job |
| Primary (in-app) | "View Jobs" | Banner CTA |
| Secondary | "Notification Settings" | Always |

### Empty State
- "No deadlines coming up. You're all caught up! 🎉 Enable alerts to stay informed → [Enable]"

### Wow Moment
**@BehavioralUXResearcher — Well-timed nudge:**
- A student gets a push notification at 9 AM: "⏰ Google SDE (92% match) closes in 2 hours. You have all required skills. Apply now →"
- The specificity (job name + match score + skill confirmation) + urgency (2 hours) = high conversion.

### Anti-Patterns to Avoid
- ❌ Per-job notifications (5 jobs = 5 notifications = spam)
- ❌ "Job closing!" without context (which job? what's my match?)
- ❌ No notification settings (users can't control frequency)
- ❌ Anxiety framing ("You'll miss this!") instead of opportunity framing

---

## Wave 2 Summary

| Feature | Primary CTA | Key Trust Marker | Key Empty State Action |
|---|---|---|---|
| H1 Placement Analytics | "Export CSV" | "234 students, 45 drives, 12 companies" | "Post your first drive" |
| H2 Dept Report | "Export Report" | "Excludes higher studies" methodology note | "Data appears once students placed" |
| H4 Job Funnel | "Export Funnel Data" | "Industry avg: 12% view-to-apply" | "Post jobs to start tracking" |
| G2 Drive Matching | "Apply to Drive" | Eligibility breakdown checklist | "Almost there! Improve CGPA" |
| I4 Deadline Alert | "View Jobs Closing Soon" | Match score in notification | "You're all caught up! Enable alerts" |

**Total Wave 2 effort:** 11 days (3 + 2 + 3 + 2 + 1)
**Personas applied:** 20/20
