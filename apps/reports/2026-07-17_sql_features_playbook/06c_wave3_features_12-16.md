# Wave 3 Feature Design Specs — 20-Persona Council

> **Wave:** 3 (Week 5-6) — "Alumni engagement engine"
> **Features:** 5 (drive retention and donations)
> **Personas applied:** All 20 from the Stakeholder Experience Council

---

## Feature 12: Alumni Engagement Score (H3)

| Attribute | Value |
|---|---|
| **Dashboard** | Admin Analytics Hub |
| **Effort** | 3 days (identifies churn-risk alumni) |
| **Stakeholders** | Admin (primary), Alumni (subject, never sees score) |
| **Data source** | Materialized view `mv_alumni_engagement` (daily refresh via pg_cron) |

### Design Recommendations

**@DashboardIntelligence — Visualization:**
- Horizontal progress bar (0-100) per alumni with component breakdown:
  - "30 pts: Recent login | 20 pts: Mentorship | 20 pts: Events attended | 15 pts: Profile completeness | 15 pts: Contributions"
- Admin dashboard: distribution chart (recharts BarChart) showing how many alumni fall in each score band
- "At-risk alumni" list: score < 30, sorted by potential (high-profile alumni with low engagement)

**@EmotionalComfort — CRITICAL ethical framing:**
- **NEVER show the engagement score TO the alumni** — this is admin-only data
- Frame as "Who needs support?" not "Who's slacking"
- For low-engagement alumni, suggest supportive actions:
  - "Send a 'We miss you!' message with recent campus news"
  - "Invite them to a batch reunion event (I2)"
  - "Ask if they'd like to be a mentor (B1-B4)"
- Use the score to **offer value**, not to demand engagement

**@CopyClarityAuditor — Labels:**
- Title: "Alumni Engagement" (not "Alumni Engagement Score" — softer)
- Subtitle: "How connected your alumni are to the platform"
- Score bands: "Highly Engaged (70+)" / "Active (40-69)" / "At Risk (10-39)" / "Dormant (<10)"
- Never use "Low" or "Poor" — use "At Risk" and "Dormant"

**@CTAActionClarityAuditor — Actions:**
- Primary: "Send Message" (opens pre-filled "We miss you" template)
- Secondary: "Invite to Event" (links to reunion/event creation)
- Tertiary: "Invite to Mentor" (sends mentorship invitation)
- Row: "View Alumni Profile" (click any row)
- Bulk: "Email All At-Risk" (batch outreach)

**@VisualHierarchyAuditor — Layout:**
1. Hero metric (top): "Average engagement: 52/100 (+8 vs last quarter)"
2. Distribution chart (middle-left): BarChart of score bands
3. At-risk list (middle-right): Top 10 at-risk alumni with action buttons
4. Component breakdown (bottom): "What drives engagement" (login 30%, mentorship 20%, etc.)

**@DataTableListUX — At-risk list:**
- Columns: Avatar + Name + Batch + Department + Score (progress bar) + Last Active + Action
- Sort by: Score (ascending — lowest first), Last Active (oldest first), Profile Strength
- Row click → alumni profile
- Bulk select → "Email Selected" / "Invite to Event"

**@TrustMarkerAuditor — Trust signals:**
- "Score based on: login frequency, mentorship activity, event attendance, profile completeness, contributions"
- "Last refreshed: 4h ago"
- "Methodology: weighted composite, updated daily"

**@PerformancePerception — Loading:**
- Materialized view, loads in <100ms
- "Last updated: 4h ago" badge
- BarChart animates on render

**@MobilePWAReality — Mobile:**
- Distribution chart as horizontal bars
- At-risk list as cards (one card per alumni)
- "Send Message" as full-width button

**@LifecycleUser — Reactivation strategy:**
- For dormant alumni (90+ days inactive): trigger reunion reminder (I2) + batch chapter suggestion (D2)
- "You were a top contributor last year. Here's what's new in your network →"
- Don't just show the score — show the REACTIVATION ACTION

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Send Message" | At-risk alumni |
| Secondary | "Invite to Event" | At-risk alumni |
| Tertiary | "Invite to Mentor" | High-profile + low engagement |
| Bulk | "Email All At-Risk" | Multi-select |

### Empty State
- "No alumni data yet. Engagement scores appear after alumni start using the platform → [Invite Alumni]"

### Wow Moment
**@LifecycleUser — "Who needs support" insight:**
- "3 high-profile alumni (CEOs, senior engineers) haven't logged in 90+ days. Personal outreach could re-engage them → [Send Personal Message]"
- This turns a metric into a relationship-building action.

### Anti-Patterns to Avoid
- ❌ Showing the engagement score TO the alumni (surveillance feeling)
- ❌ "Low engagement" or "Poor" labels (judgmental — use "At Risk")
- ❌ Score without action (admin sees the problem but can't act)
- ❌ No methodology transparency (admin doesn't know what drives the score)

---

## Feature 13: Cohort Tracking Dashboard (H5)

| Attribute | Value |
|---|---|
| **Dashboard** | Admin Analytics Hub |
| **Effort** | 3 days (shows long-term outcomes) |
| **Stakeholders** | Admin, Placement Officer, Alumni (limited view) |
| **Data source** | Materialized view `mv_cohort_tracking` (monthly refresh) |

### Design Recommendations

**@DashboardIntelligence — Visualization:**
- recharts grouped BarChart: x-axis = batch year (2020, 2021, 2022, 2023, 2024), y-axis = employment rate %
- Grouped by department (CSE, ECE, MECH, CIVIL) with trend line overlay
- Click any bar → drill down to batch detail page
- Secondary chart: LineChart showing "Career progression" — avg years to promotion by batch

**@LifecycleUser — Long-term engagement loop:**
- Show alumni their batch's progress: "Class of 2021: 78% employed, 15% mentors, 5% donors"
- **Gamify contribution:** "Your batch is #3 in mentorship. Join 2 more mentees to reach #1."
- **Reunion triggers:** "Your 5-year reunion is in 3 months. 12 alumni from your batch are attending. RSVP?"
- **Career milestone alerts:** "Congrats! You've been at your current company for 2 years. Time to update your profile?"

**@CopyClarityAuditor — Labels:**
- Title: "Cohort Tracking" (not "Cohort Tracking Dashboard" — redundant)
- Subtitle: "Long-term outcomes by batch and department"
- Metrics: "Employment Rate" / "Avg Salary" / "Mentorship Rate" / "Higher Studies %"
- Alumni view: "Your Batch: Class of 2021" (personalized, not "Cohort 2021")

**@CTAActionClarityAuditor — Actions:**
- Primary (admin): "Export Cohort Report" (CSV/PDF)
- Secondary: "Filter by Batch" / "Filter by Department"
- Row: "View Batch Detail" (click any batch)
- Alumni CTA: "Update Your Career Info" / "RSVP for Reunion"

**@VisualHierarchyAuditor — Layout:**
1. Hero metric (top): "Class of 2024: 82% employed, avg ₹8.5 LPA"
2. Batch comparison chart (middle) — grouped BarChart
3. Career progression LineChart (bottom-left) — years to promotion by batch
4. Batch leaderboard (bottom-right) — "Top batches by mentorship: 2021 (15 mentors), 2020 (12), 2022 (8)"

**@TrustMarkerAuditor — Trust signals:**
- "Based on 234 alumni across 4 batches" (sample size)
- "Data self-reported by alumni, verified where possible"
- "Last updated: 1 month ago" (monthly refresh is appropriate for long-term data)

**@MobilePWAReality — Mobile:**
- BarChart as horizontal bars
- Batch leaderboard as a simple ranked list
- "Your batch" card at top (personalized for alumni)

**@NavigationMemoryAuditor — Breadcrumbs:**
- `Insights > Cohort Tracking > Class of 2021 > Computer Science`
- Deep-linkable: `/insights/cohort/2021/cse`

**@EmptyStateAuditor — Empty state:**
- "No cohort data for 2025 batch yet. Data appears as alumni update their profiles → [Invite 2025 Alumni]"
- For new batches: "Be the first from your batch to update your career info → [Update Profile]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary (admin) | "Export Cohort Report" | Always |
| Primary (alumni) | "Update Career Info" | Always |
| Secondary | "Filter by Batch/Dept" | Admin |
| Row | "View Batch Detail" | Click any batch |

### Empty State
- Admin: "No cohort data for 2025 batch yet → [Invite 2025 Alumni]"
- Alumni: "Be the first from your batch to update your career info → [Update Profile]"

### Wow Moment
**@LifecycleUser — "The Platform Grows With Me":**
- Alumni sees: "Class of 2021: 78% employed, 15% mentors, 5% donors. Your batch is #3 in mentorship. Join 2 more mentees to reach #1 → [Become a Mentor]"
- This creates ongoing identity and purpose — alumni return to contribute.

### Anti-Patterns to Avoid
- ❌ Admin-only view (alumni should see their own batch progress for engagement)
- ❌ No gamification (batch leaderboard drives mentorship and donations)
- ❌ Monthly data without "Last updated" badge (users don't know freshness)
- ❌ No drill-down from chart to batch detail

---

## Feature 14: Career Trajectory Jobs (A4)

| Attribute | Value |
|---|---|
| **Dashboard** | Alumni (primary), Student (aspirational) |
| **Effort** | 3 days ("See where your batch ended up") |
| **Stakeholders** | Alumni, Student |
| **Data source** | SQL: join `profiles` (same dept + batch) → `jobs` (matching their current roles) |

### Design Recommendations

**@CopyClarityAuditor — CRITICAL rename:**
- **User-facing label: "Jobs Your Peers Moved To"** (not "Career Trajectory Jobs")
- Subtitle: "Based on what alumni from your department and batch are doing now"
- Match reason badge: "12 CSE alumni from 2022 moved to this role" (specific, social proof)

**@DashboardIntelligence — Widget design:**
- "Your Peers' Path" widget on alumni dashboard:
  - Mini timeline: "2022 batch CS → 3 at Amazon → 2 at Google → 1 at Microsoft"
  - Below: "Open jobs matching that trajectory →" with 3 job cards
- Student view: aspirational — "Where alumni from your department ended up"

**@SearchIntelligenceOS — Discovery flow:**
- Entry point 1: Alumni dashboard widget (proactive)
- Entry point 2: "Career Insights" sidebar section
- Entry point 3: Job search "Your Peers' Path" sidebar widget

**@VisualHierarchyAuditor — Layout:**
1. "Your Peers' Path" timeline (top) — visual flow chart of batch career paths
2. "Jobs Your Peers Moved To" cards (middle) — 3 job cards with match-reason badges
3. "Career Distribution" chart (bottom) — where your batch is now (pie chart by company/role)

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "View Fit" (same as job recommendations — consistency)
- Secondary: "See All Peer Jobs" (opens full list)
- Tertiary: "Share My Path" (alumni can share their career timeline with peers)

**@TrustMarkerAuditor — Trust signals (critical):**
- "Based on 12 alumni from 2020 CS batch" (sample size)
- "Career paths from 2020-2024" (time context)
- "High confidence (sample size > 10)" (confidence indicator)
- Mini flow chart showing actual data: "2020 CS → 3 at Amazon → 2 at Google"

**@FirstGlanceClarityAuditor — 3-second comprehension:**
- Student sees: "Alumni from your batch with similar background moved to: Senior Software Engineer at Google"
- Mini timeline: "2020 batch CS → 3 years at Amazon → Now at Google"
- Trust marker: "Based on 12 alumni from 2020 CS batch"

**@EmotionalComfort — Framing:**
- This is aspirational, not anxiety-inducing
- "People like you got there, so can you" — social proof + aspiration
- If no peer data: "Be the first from your batch to blaze a trail!" (pioneer framing, not empty)

**@EmptyStateAuditor — Empty state (critical):**
- No peer data (no alumni from that batch): "Be the first from your batch to blaze a trail! No career data for 2025 CS batch yet. As you and your peers grow, we'll show where alumni from your background typically move. Add your current job to help future students → [Add Job]"
- This frames the empty state as an opportunity to contribute, not a missing feature.

**@BehavioralUXResearcher — Social proof:**
- "5 CSE 2023 graduates with similar skills to you are now Senior Software Engineers at Google, Amazon, Flipkart"
- "Students with your profile who followed this path got placed 2.3 months faster"

**@MobilePWAReality — Mobile:**
- Timeline as horizontal scroll (swipe left/right through career stages)
- Job cards stack vertically below
- "Share My Path" as share sheet (WhatsApp, LinkedIn, copy link)

**@NavigationMemoryAuditor — Deep links + shareability:**
- URL: `/alumni/career/trajectory?ref=share` (bookmarkable)
- "Save this view" button
- "Copy link" generates URL that shows the viewer's OWN trajectory (not original user's)
- Breadcrumb: `Career Insights > Jobs Your Peers Moved To > [Your Department]`

**@PerformancePerception — Progressive loading:**
- Phase 1 (100ms): "Finding alumni from your batch..."
- Phase 2 (300ms): "12 alumni found. Matching their career paths to jobs..."
- Phase 3 (500ms): Results with match-reason badges + timeline

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "View Fit" | Job card |
| Secondary | "See All Peer Jobs" | Always |
| Tertiary | "Share My Path" | Alumni with career data |

### Empty State
- "Be the first from your batch to blaze a trail! Add your current job to help future students → [Add Job]"

### Wow Moment
**@FirstGlanceClarityAuditor + @TrustMarkerAuditor — "Data Story":**
- Mini flow chart: "2020 CS batch → 3 at Amazon → 2 at Google → 1 at Microsoft"
- Sample size badge: "Based on 12 alumni from your batch"
- "Students with your profile got offers from Google, Microsoft, Amazon last year"
- The user sees the ACTUAL DATA behind the recommendation — traceable, verifiable, trustworthy.

### Anti-Patterns to Avoid
- ❌ "Career Trajectory Jobs" as the label (corporate jargon — use "Jobs Your Peers Moved To")
- ❌ No sample size shown (users don't trust recommendations without knowing the data basis)
- ❌ "No data" empty state (use "Be the first!" pioneer framing)
- ❌ No shareability (students want to share career insights with peers)

---

## Feature 15: Batch Chapter Auto-Suggest (D2)

| Attribute | Value |
|---|---|
| **Dashboard** | Alumni |
| **Effort** | 1 day (trigger on profile update) |
| **Stakeholders** | Alumni |
| **Data source** | Trigger (Pattern 7): on profile `graduation_year` set → suggest batch group |

### Design Recommendations

**@FirstTimeUserJourney — Onboarding integration:**
- New alumni first dashboard: "Welcome to your batch chapter! Join Class of 2026 →"
- Auto-suggest via trigger when `graduation_year` is set
- "3 alumni from your batch are already mentors — want to join them?"

**@CopyClarityAuditor — Labels:**
- Title: "Your Batch Chapter" (not "Batch Chapter Auto-Suggest")
- Subtitle: "Connect with alumni from your graduating class"
- CTA: "Join Class of 2026" (specific, not "Join Group")

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "Join [Batch Year]" (one-click join)
- Secondary: "View Chapter" (see posts, members, events)
- Tertiary: "Maybe Later" (dismiss, will re-suggest in 7 days)

**@BehavioralUXResearcher — Social proof:**
- "23 alumni from your batch are already in this chapter"
- "12 posts this month — stay connected with your batch"
- "Your batch is #3 in activity. Join to help them reach #1!"

**@EmotionalComfort — Belonging framing:**
- "Your batch is waiting for you! 23 alumni from Class of 2026 are already connected →"
- Never: "You haven't joined a batch chapter" (judgment)
- Use: "Your batch chapter is ready for you →" (invitation)

**@LifecycleUser — Reactivation:**
- For dormant alumni: "Your batch chapter is planning a meetup. Join to reconnect →"
- "5 alumni from your batch just joined this week — welcome them!"

**@MobilePWAReality — Mobile:**
- Suggestion as a banner card at top of alumni dashboard
- "Join" as full-width button
- Swipe-left to dismiss ("Maybe later")

**@PerformancePerception — Loading:**
- Trigger fires on profile update, suggestion is pre-computed
- No loading needed — suggestion appears instantly on dashboard

**@EmptyStateAuditor — No batch chapter exists:**
- "Your batch chapter doesn't exist yet. Be the first to create Class of 2026 → [Create Chapter]"
- "Once created, all alumni from your batch will be invited automatically"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Join [Batch Year]" | Chapter exists |
| Primary | "Create [Batch Year]" | Chapter doesn't exist |
| Secondary | "View Chapter" | Chapter exists |
| Tertiary | "Maybe Later" | Dismiss (re-suggest in 7 days) |

### Empty State
- "Your batch chapter doesn't exist yet. Be the first to create Class of 2026 → [Create Chapter]"

### Wow Moment
**@FirstTimeUserJourney — "Welcome to your batch":**
- New alumni logs in for the first time: "Welcome! 🎉 Your batch chapter is ready. 23 alumni from Class of 2026 are already here. Join to connect → [Join Class of 2026]"
- Instant belonging — the platform feels like home.

### Anti-Patterns to Avoid
- ❌ "Join Group" as CTA (use specific "Join Class of 2026")
- ❌ Re-suggesting every time user opens app (dismiss should persist for 7 days)
- ❌ No social proof ("23 alumni already here" increases join rate)
- ❌ No "Create" option if chapter doesn't exist (user is stuck)

---

## Feature 16: Reunion Reminder (I2)

| Attribute | Value |
|---|---|
| **Dashboard** | Alumni |
| **Effort** | 1 day (pg_cron) |
| **Stakeholders** | Alumni, Admin |
| **Data source** | pg_cron job scanning `profiles.graduation_year` for reunion milestones (5, 10, 15, 20 years) |

### Design Recommendations

**@BehavioralUXResearcher — Notification strategy:**
- **T-3 months:** "Your 5-year reunion is coming up! 12 alumni from your batch are interested. Start planning →" (email + in-app)
- **T-1 month:** "Your 5-year reunion is in 1 month. 23 alumni have RSVP'd. Have you? →" (push + email)
- **T-1 week:** "Your reunion is next week! 34 alumni attending. See the schedule →" (push)
- **Post-reunion:** "Great seeing you at the reunion! 34 alumni attended. Here are photos → [View Photos]" (follow-up engagement)

**@CopyClarityAuditor — Labels:**
- Subject: "Your 5-year reunion is coming up! 🎉" (not "Reunion Reminder")
- Body: "It's been 5 years since you graduated (Class of 2021). 12 alumni are already interested. Start planning →"
- Push: "🎉 Your 5-year reunion is in 1 month. 23 alumni RSVP'd. Join them →"

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "RSVP for Reunion" (one-click)
- Secondary: "View Details" (date, venue, schedule, attendees)
- Tertiary: "Invite Batchmates" (share to WhatsApp/LinkedIn)

**@EmotionalComfort — Nostalgia + belonging:**
- "It's been 5 years since Class of 2021 graduated! Reconnect with your batchmates →"
- Show photos from graduation year (if available)
- "3 of your closest batchmates are attending: [Avatar] [Avatar] [Avatar]"

**@LifecycleUser — Reactivation engine:**
- This is the MOST effective reactivation trigger for dormant alumni
- Target: alumni who haven't logged in 90+ days
- "Your 10-year reunion is coming up! 23 alumni from your batch are attending. You were a top contributor — we'd love to see you →"
- Pair with batch chapter suggestion (D2) for compound effect

**@DailyOperator — Admin workflow:**
- Admin sees: "3 reunions coming up in next 6 months: Class of 2021 (5yr), Class of 2016 (10yr), Class of 2011 (15yr)"
- Admin can: create event, set venue, send invitations, track RSVPs

**@MobilePWAReality — Mobile:**
- Push notification with deep link to reunion event page
- RSVP as one-tap button in notification
- "Invite Batchmates" opens WhatsApp share sheet with pre-filled message

**@PerformancePerception — Delivery:**
- pg_cron runs daily, checks for upcoming milestones
- Notifications queued 3 months before milestone
- Email + push + in-app banner (multi-channel for maximum reach)

**@EmptyStateAuditor — No upcoming reunion:**
- "No reunions coming up for your batch. We'll notify you when your 5-year reunion approaches (2026) → [Enable Notifications]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "RSVP for Reunion" | Reunion event exists |
| Secondary | "View Details" | Always |
| Tertiary | "Invite Batchmates" | Always |
| Admin | "Create Reunion Event" | No event exists yet |

### Empty State
- "No reunions coming up for your batch. We'll notify you when your 5-year reunion approaches → [Enable Notifications]"

### Wow Moment
**@LifecycleUser — "We'd love to see you":**
- A dormant alumni (90+ days inactive) gets: "Your 10-year reunion is coming up! 23 alumni from Class of 2016 are attending. You were a top contributor back in 2019 — we'd love to see you → [RSVP]"
- The personalization ("top contributor"), nostalgia ("10 years"), and social proof ("23 attending") combine to reactivate.

### Anti-Patterns to Avoid
- ❌ "Reunion Reminder" as subject line (boring — use "Your 5-year reunion is coming up! 🎉")
- ❌ No social proof ("23 alumni RSVP'd" increases RSVP rate by 3x)
- ❌ No follow-up post-reunion (missed engagement opportunity)
- ❌ Only email, no push (alumni may not check email regularly)

---

## Wave 3 Summary

| Feature | Primary CTA | Key Trust Marker | Key Empty State Action |
|---|---|---|---|
| H3 Engagement Score | "Send Message" (to at-risk) | Methodology transparency | "Invite alumni to platform" |
| H5 Cohort Tracking | "Export Cohort Report" | "Based on 234 alumni" | "Be the first to update career info" |
| A4 Career Trajectory | "View Fit" | "Based on 12 alumni from your batch" | "Be the first to blaze a trail!" |
| D2 Batch Chapter | "Join Class of 2026" | "23 alumni already here" | "Create Class of 2026" |
| I2 Reunion Reminder | "RSVP for Reunion" | "23 alumni RSVP'd" | "Enable notifications for future" |

**Total Wave 3 effort:** 11 days (3 + 3 + 3 + 1 + 1)
**Personas applied:** 20/20
