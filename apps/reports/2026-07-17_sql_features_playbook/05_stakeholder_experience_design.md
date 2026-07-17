# Part 5 — Stakeholder Experience Design: 20-Persona Council Report

> **Created:** 2026-07-17
> **Personas consulted:** 20 (5 parallel councils of 4 personas each)
> **Question:** How should the 45 SQL-powered features be designed and presented so all 6 college stakeholders feel great?
> **Method:** Each persona evaluated the features from their specialty (dashboard design, search, navigation, visual hierarchy, first impressions, empty states, loading states, trust, data tables, copy, CTAs, mobile, performance, friction, emotional comfort, onboarding, daily workflow, lifecycle, behavioral UX)

---

## Personas Consulted

| Council | Personas |
|---------|----------|
| **Council 1: Design & Discovery** | @DashboardIntelligence, @SearchIntelligenceOS, @InformationArchitecture, @VisualHierarchyAuditor |
| **Council 2: Trust & Clarity** | @FirstGlanceClarityAuditor, @EmptyStateAuditor, @LoadingStateAuditor, @TrustMarkerAuditor |
| **Council 3: Interaction & Action** | @DataTableListUX, @NavigationMemoryAuditor, @CopyClarityAuditor, @CTAActionClarityAuditor |
| **Council 4: Lifecycle & Behavior** | @FirstTimeUserJourney, @DailyOperator, @LifecycleUser, @BehavioralUXResearcher |
| **Council 5: Reality & Emotion** | @MobilePWAReality, @PerformancePerception, @UXFrictionHunter, @EmotionalComfort |

---

## Cross-Persona Consensus: 7 Universal Principles

All 20 personas independently converged on these principles:

1. **Transparency beats magic** — Every match score must show WHY (match-reason badges, score breakdown, sample size). Opaque scores destroy trust.
2. **Progressive disclosure** — Show 3-4 high-impact widgets first. Hide complexity behind "Show more." Never dump 45 features on one screen.
3. **Action over data** — Dashboards answer "what should I do next?" not just "what happened?" Every screen has a clear CTA.
4. **Social proof is the engine** — "3 alumni from your batch work here" is more powerful than any match score. Surface it everywhere.
5. **Empty states are onboarding** — Never show a blank "no results." Show what they WOULD see, and how to unlock it.
6. **Growth framing, not judgment** — "60% now, 85% potential if you add Docker" beats "40% match." Frame gaps as opportunities.
7. **The platform evolves with the user** — Student → Alumni → Mentor transitions should be celebrated, not silent database updates.

---

## Per-Stakeholder Experience Design

### Student Experience

**Hero metric:** "47 jobs match your profile (+5 this week)"

**Dashboard layout (Z-pattern):**
1. Hero metric (top-left, large) — jobs matching their education + skills
2. Top 3 job cards (middle row) — each with match score ring + match-reason badges
3. "Jobs Your Peers Moved To" widget (bottom-left, A4) — career trajectory
4. "Alumni at Your Company" widget (bottom-right, E2) — social proof

**Copy renaming (from @CopyClarityAuditor):**
- "Career Trajectory Jobs" → **"Jobs Your Peers Moved To"**
- "Placement Outcome Prediction" → **"Placement Outlook"** (with disclaimer: "historical estimate, not a guarantee")
- Match badges: "CSE" not "Same department: Computer Science"; "5 skills match" not "You have 5 of the required skills"

**CTA hierarchy (from @CTAActionClarityAuditor):**
- Primary: "View Fit" (opens match breakdown modal — educate before asking to commit)
- Secondary: "Save" (low-friction, for later)
- Tertiary: "Apply Now" (only if eligible; disabled with tooltip if not)

**Empty state (from @EmptyStateAuditor + @FirstTimeUserJourney):**
- Show "Preview" mode: "Based on Computer Science, you'd see jobs like [3 placeholder cards]"
- "Your profile is 20% complete. Add your department to unlock 50+ job recommendations."
- Gamified progress bar: "Add skills (+15%), Upload resume (+20%), Set graduation year (+10%)"

**Emotional framing (from @EmotionalComfort):**
- Low match score: "32% match — Great opportunity to grow!" + "See similar jobs with higher match"
- Never show "No recommendations yet" — show "We're learning about your preferences! Complete your profile to unlock recommendations."

**Mobile (from @MobilePWAReality):**
- Swipe-left to apply, swipe-right to save (Tinder/LinkedIn pattern)
- Bottom sheet for filters (not desktop sidebar)
- Match badges as horizontal scrollable chips, max 3 visible + "See more"

**Wow moment:** "Your Peers' Path" widget — "5 CSE 2023 graduates with similar skills are now Senior Software Engineers at Google, Amazon, Flipkart. Here are open jobs matching that trajectory."

---

### Alumni Experience

**Hero metric:** "Your engagement score: 85/100" (progress ring with breakdown)

**Dashboard layout:**
1. Hero metric (top-left) — engagement score with component breakdown
2. Mentorship requests (middle-left) — pending mentee requests with "Accept" CTA
3. Batch chapter activity (middle-right, D2) — recent posts from their batch group
4. "People You May Know" (bottom, K2) — 3 alumni cards with connection strength

**Onboarding (from @FirstTimeUserJourney):**
- First dashboard: "Welcome to your batch chapter! Join Class of 2026 →"
- "3 alumni from your batch are already mentors — want to join them?"
- "Your first 30 days as alumni" checklist: Update job, Set locations, Become a mentor

**Lifecycle evolution (from @LifecycleUser):**
- After 1 year of employment: nudge "You have experience now. 3 students are looking for mentors in your field."
- Show mentorship impact: "Your mentees have a 92% placement rate vs 78% average. You're making a difference!"
- 5-year reunion trigger: "Your 5-year reunion is in 3 months. 12 alumni are attending. RSVP?"

**Trust markers (from @TrustMarkerAuditor):**
- "People You May Know" cards show: same department + same batch + 3 shared connections + "Active this week"
- Only suggest people with ≥2 connection signals (never strangers)

**Dormant reactivation (from @LifecycleUser):**
- 90+ days inactive → reunion reminder + batch chapter suggestion + "You were a top contributor last year"

**Wow moment:** Graduation celebration flow — "Congratulations! You've graduated! 🎉" + timeline of their journey + "Your alumni network is waiting: 234 alumni from your batch are already here" + "Become a mentor?"

---

### Placement Officer Experience

**Hero metric:** "Computer Science: 78% placed (+12% vs last batch)"

**Dashboard layout:**
1. Hero metric (top-left) — placement rate with sparkline
2. Placement funnel (middle, H1/H4) — Sankey diagram: Eligible → Applied → Shortlisted → Interviewed → Offered → Hired
3. Active drives table (bottom-left) — drive name, company, eligible students, applied count
4. "Today's Action Queue" (bottom-right) — "3 jobs need approval" + "1 drive closes in 3 days"

**Daily workflow (from @DailyOperator):**
- Top: "3 jobs need approval today" with one-click approve/reject
- Middle: "12 students applied to Google yesterday — 2 shortlisted" with drill-down
- Bottom: "Drive 'Tech Mahindra' closes in 3 days — 0 applications yet" (nudge to promote)

**Student table (from @DataTableListUX):**
- Fit score column with visual progress bar (green >80, yellow 60-80, red <60)
- Hover tooltip: score breakdown (Department ✓, CGPA ✓, Batch ✓, Backlogs ✗)
- Smart Sort presets: "Highest match", "Most likely to accept", "Needs attention", "Recent applicants"
- Bulk actions: checkbox multi-select → "Shortlist Selected" → "Send Email"

**Funnel chart (from @DashboardIntelligence):**
- Sankey diagram showing flow, color-coded by department
- Hover shows conversion rate + industry benchmark
- Click any stage to drill down to student list

**Accreditation (from @InformationArchitecture):**
- Sub-section under Analytics, not top-level
- "Generate NIRF Report 2024-25" button (not "Export") → progress spinner → PDF preview → download
- "Last generated: [date] at [time]" freshness indicator

**Wow moment:** "Placement Velocity" widget — "CSE 2024 batch is on track to beat last year's placement rate by 15%. Top companies: Google (8 hires), Amazon (6), Microsoft (5)."

---

### Admin Experience

**Hero metric:** "Platform health: 92/100" (gauge with 3 segments: User growth, Engagement, Placement outcomes)

**Dashboard layout:**
1. Hero metric (top-left) — platform health gauge
2. User growth chart (middle-left) — line chart with recharts
3. Pending approvals (middle-right) — table with one-click actions
4. "Needs attention" alerts (bottom) — "5 job alerts failed to send yesterday"

**Analytics (from @DashboardIntelligence):**
- Alumni Engagement Score (H3): horizontal progress bar with component breakdown
- Cohort Tracking (H5): grouped bar chart (batch × department) with trend line
- Mentorship Effectiveness (H6): grouped bar chart (mentored vs non-mentored)
- Alumni Distribution (K3): heatmap choropleth of India

**Engagement score usage (from @EmotionalComfort):**
- Frame as "Who needs support?" not "Who's slacking"
- Suggest actions: "Send 'We miss you' message" / "Invite to reunion" / "Ask to be a mentor"
- NEVER show the engagement score TO the alumni — admin-only data

**Refresh strategy (from @PerformancePerception):**
- Stat cards: cached, load in 50ms
- Lists: paginated, load in 150ms
- Charts: render after cards visible, 300ms
- "Last updated: 2h ago" badge on all materialized view data (green <1h, yellow 1-6h, gray >6h)

**Wow moment:** "One-Click NIRF Report" — generates the full NIRF placement report as a downloadable PDF in 30 seconds. Turns a 2-day manual effort into a single click.

---

### Employer Experience

**Hero metric:** "234 candidates viewed your jobs this week"

**Dashboard layout:**
1. Hero metric (top-left) — candidate views with trend
2. Job funnel (middle, H4) — views → applications → shortlisted → hired
3. Top applicants list (bottom) — 3-5 high-match candidates with scores

**CTAs (from @CTAActionClarityAuditor):**
- Primary: "Post a Job" (always visible)
- Secondary: "View Applicants" per job
- Row action: "View Candidate Profile"
- Bulk: "Shortlist Selected" → "Send Interview Invite"

---

## Feature-by-Feature UX Specifications

### Match Score Visualization (all A, B, C, D features)

**Design (from @VisualHierarchyAuditor):**
- Circular progress ring (0-100) in top-right of each card
- Color gradient: red (0-49), yellow (50-74), blue (75-89), green (90-100)
- Hover: shows breakdown (skills 70%, department 15%, location 10%, alumni 5%)
- Click: opens "Match Score Breakdown" modal with growth suggestions

**Match-reason badges (from @DashboardIntelligence + @CopyClarityAuditor):**
- Pill-shaped, max 3 visible + "See N more"
- 3 colors only: green (weight 3), blue (weight 2), gray (weight 1)
- Short labels: "CSE", "5 skills match", "Bangalore", "3 alumni here"
- Click badge: tooltip "Why this matters" (e.g., "Department match has 3x weight because alumni from your department have 40% higher placement success")

### Alumni Directory (E1-E4)

**Search experience (from @SearchIntelligenceOS):**
- Tier 1: Single search bar with autocomplete ("alumni at Google" → instant results)
- Tier 2: "Find Alumni Like Me" button → modal with pre-filled filters from profile
- Tier 3: Full faceted search panel (department, batch slider, company, location, industry, skills multi-select)

**Table design (from @DataTableListUX):**
- Card-list hybrid, 48px row height
- Columns: Avatar + Name + Headline + Company + Location + Batch + Badges
- Expandable row: click to reveal full profile preview (no page navigation)
- Quick actions: "Connect" inline, "Message" in overflow
- Smart row highlighting: green tint for same department, blue tint for same batch

### Empty States (all features)

**Universal pattern (from @EmptyStateAuditor + @EmotionalComfort):**
- Never blank. Never "No results found."
- Show what they WOULD see (preview mode with placeholder cards)
- Show social proof: "500+ jobs posted this week"
- Specific CTA: "Add your skills to unlock recommendations" (not "Complete your profile")
- For missing peer data (A4): "Be the first from your batch to blaze a trail!"

### Loading States (all features)

**Pattern (from @LoadingStateAuditor + @PerformancePerception):**
- Skeleton screens with shimmer effect (not spinners)
- Progressive loading cascade: stat cards (50ms) → lists (150ms) → charts (300ms)
- For complex queries (A4): "Finding alumni from your batch..." → "12 alumni found. Matching career paths..." → results
- Materialized view freshness badge: "Updated 2h ago" (green/yellow/gray)
- Optimistic UI for actions: "Applied!" shows immediately, submits in background

### Mobile Experience (all features)

**Pattern (from @MobilePWAReality):**
- Bottom sheet for filters (not desktop sidebar)
- Horizontal scrollable funnel for placement chart
- Match badges as horizontal chips (max 3 + "See more")
- Swipe-left to apply, swipe-right to save (job cards)
- Pull-to-refresh for analytics dashboards
- Haptic feedback on successful actions

---

## Copy Renaming Guide

| Technical Name | User-Facing Label | Why |
|---|---|---|
| Career Trajectory Jobs (A4) | "Jobs Your Peers Moved To" | Relatable, not corporate jargon |
| Placement Outcome Prediction (G4) | "Placement Outlook" + disclaimer | Avoids implying guarantee |
| recommend_jobs_for_user | "Jobs matching your profile" | User doesn't see RPC name |
| Match reason: "Same department: Computer Science" | "CSE" | Scannable badge |
| Match reason: "5 of 7 skills match" | "5 skills match" | Concise |
| Match reason: "3 alumni work at this company" | "3 alumni here" | Social proof in 3 words |
| Empty: "No recommendations yet" | "Add your skills to unlock recommendations" | Actionable, not rejecting |
| CTA: "Learn More" | "View Fit" / "Connect" / "Apply Now" | Action-specific |
| Accreditation: "Export NIRF Report" | "Generate NIRF Report 2024-25" | Active, not passive |

---

## CTA Hierarchy by Surface

| Surface | Primary CTA | Secondary CTA | Tertiary |
|---|---|---|---|
| Student job card | "View Fit" (match breakdown modal) | "Save" | "Apply Now" (if eligible) |
| Alumni directory card | "Connect" (if ≥3 mutual connections) | "View Profile" | "Message" (if connected) |
| Mentor card | "Request Mentorship" | "View Profile" | — |
| Event card | "RSVP" | "Add to Calendar" | "Share" |
| Group card | "Join Group" | "View Posts" | — |
| Placement student table | "Shortlist" | "View Profile" | "Send Message" |
| Accreditation portal | "Generate NIRF Report" | "Preview Report" | "Download CSV" |
| Admin approvals | "Approve" / "Reject" | "View Details" | — |

**Context-aware CTA changes (from @CTAActionClarityAuditor):**
- "People You May Know" card: "View Profile" (no mutuals) → "Connect" (3+ mutuals) → "Request Sent" (pending) → "Message" (connected)

---

## Anti-Patterns to Avoid (All 20 Personas)

1. **The "Data Dump Dashboard"** — 20+ widgets on one screen. Use progressive disclosure instead.
2. **The "Black Box Score"** — "78% match" with no explanation. Always show match-reason badges.
3. **The "Sad Empty State"** — "No results found 😢". Show preview + actionable CTA instead.
4. **The "Fake Progress Bar"** — Progress bar that completes before data loads. Use skeleton screens.
5. **The "Overconfident AI"** — "87% chance of hire". Frame as "match score" not "prediction".
6. **The "Rainbow Badge"** — 10+ badge colors. Use 3 colors only (green/blue/gray by weight).
7. **The "Desktop-First Filter Sidebar"** on mobile — Use bottom sheets instead.
8. **The "Notification Spam"** — 10 alerts for 10 jobs. Batch: "5 new jobs matching your skills".
9. **The "Blank Slate Dashboard"** for new users — Show preview mode + social proof.
10. **The "One-Size-Fits-All Dashboard"** — Adapt to graduation year, profile completeness, lifecycle stage.
11. **The "Gamification Overload"** — Don't add streaks/points to job applications. Gamify only profile completion + mentorship.
12. **The "Reset on Back"** — Losing scroll position/filters when navigating back. Preserve state.

---

## Top 10 Wow Moments (Ranked by Stakeholder Impact)

| # | Wow Moment | Stakeholder | Features |
|---|---|---|---|
| 1 | "Your Peers' Path" — see where alumni with your background actually ended up | Student | A4 + A5 |
| 2 | Graduation celebration flow with timeline + "Become a mentor?" | Student→Alumni | Transition + B1 |
| 3 | "One-Click NIRF Report" — 2-day manual effort → 30 seconds | Placement/Admin | M1 + H2 |
| 4 | "Placement Velocity" — "on track to beat last year by 15%" | Placement | H1 + H2 |
| 5 | "The Platform Already Knows Me" — instant value on signup | Student | J1 + A1 + D2 |
| 6 | "Match Score Breakdown" with growth path — "Add Docker to reach 95%" | Student | A1 + J1 |
| 7 | "Swipe to Apply" on mobile — fluid, game-like job hunting | Student | A1-A7 (mobile) |
| 8 | "Your batch is #3 in mentorship" — gamified cohort contribution | Alumni | H5 + B1 |
| 9 | "The Nudge That Changed My Career" — social proof gives confidence to apply | Student | A3 + A4 |
| 10 | "Smart Resume" — "You were viewing 47 students for [Drive]. Continue?" | Placement | G3 + Navigation |

---

## Implementation Priority (UX Layer)

### Phase 1: Trust & Clarity (Week 1-2)
- Add match-reason badges to existing recommendation cards (all roles)
- Rename features per Copy Guide (A4 → "Jobs Your Peers Moved To", G4 → "Placement Outlook")
- Implement "View Fit" CTA on job cards (replaces "Learn More")
- Add Profile Completeness Score widget (J1) with actionable improvement list
- Fix all empty states (preview mode + social proof + specific CTA)

### Phase 2: Analytics & Mobile (Week 3-4)
- Start using recharts for placement funnel (H1/H4) — Sankey diagram
- Implement mobile bottom sheet for alumni directory filters (E1-E4)
- Add "Updated 2h ago" freshness badges on analytics
- Implement skeleton screens for all loading states
- Add "Today's Action Queue" for placement officer dashboard

### Phase 3: Discovery & Lifecycle (Week 5-6)
- Build "Jobs Your Peers Moved To" (A4) with "Your Peers' Path" widget
- Build "People You May Know" (K2) with context-aware CTAs
- Implement graduation celebration flow
- Add batch chapter auto-suggestion trigger (D2)
- Implement "Find Alumni Like Me" guided journey (E1)

### Phase 4: Accreditation & Advanced (Week 7-8)
- Build Accreditation Portal with "Generate NIRF Report" button
- Add Cohort Tracking Dashboard (H5) with recharts grouped bar chart
- Implement Alumni Engagement Score (H3) for admin
- Add swipe-to-apply on mobile job cards
- Implement smart notification throttling (I1-I4)

---

## The Big Picture

The 45 SQL features are technically powerful. But their success depends entirely on **presentation**. The 20 personas agree:

**Don't build 45 dashboards. Build 7 dashboard surfaces with 45 widgets, each with:**
- A hero metric that answers "what should I care about right now?"
- 3-4 high-impact cards with match-reason badges (transparency)
- Clear CTAs that adapt to user state (action over data)
- Empty states that show preview + social proof (never blank)
- Skeleton loading that sets expectations (never fake progress bars)
- Mobile-first design with bottom sheets and swipe gestures (India is mobile-first)
- Growth framing on every score ("60% now, 85% potential") not judgment ("40% match")

**The platform that wins is not the one with the most features. It's the one where a student opens the app, sees "47 jobs match your profile," understands WHY in 3 seconds, and knows exactly what to do next.**
