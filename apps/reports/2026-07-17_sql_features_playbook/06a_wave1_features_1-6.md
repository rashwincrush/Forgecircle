# Wave 1 Feature Design Specs — 20-Persona Council

> **Wave:** 1 (Week 1-2) — "Show the data you already have"
> **Features:** 6 (using existing RPCs and dashboard infrastructure, zero new SQL)
> **Personas applied:** All 20 from the Stakeholder Experience Council

---

## Feature 1: Profile Completeness Score (J1)

| Attribute | Value |
|---|---|
| **Dashboard** | Student + Alumni |
| **Effort** | 1 day |
| **Stakeholders** | Student, Alumni, Admin (read-only view) |
| **Data source** | Computed on read from `profiles` table columns |

### Design Recommendations

**@DashboardIntelligence — Hero metric placement:**
- Place as a progress ring (0-100) in the top-right of the dashboard hero section
- Color gradient: red (0-39%), yellow (40-69%), blue (70-89%), green (90-100%)
- Below the ring: "Add 3 items to reach 85%" with a chevron icon

**@FirstTimeUserJourney — Progressive empty state:**
- New user (20% complete): Show preview mode — "Based on Computer Science, you'd see 47 job recommendations. Complete your profile to unlock them."
- Gamified progress bar with specific next actions:
  - "Add skills (+15%) → [Add Skills button]"
  - "Upload resume (+20%) → [Upload button]"
  - "Set graduation year (+10%) → [Set Year button]"
- Each action is ONE TAP away from the score card

**@UXFrictionHunter — Actionable improvement list:**
- The biggest friction: students see "65% complete" but don't know HOW to improve
- Solution: "Improve your score" expandable section below the score:
  - "Add your resume → +15% [Upload button]"
  - "Add 3 more skills → +10% [Add Skills button]"
  - "Add your LinkedIn → +5% [Connect button]"
- Show progress animation when they complete an action (score ticks up 65% → 80%)

**@CopyClarityAuditor — Labels:**
- Title: "Profile Strength" (not "Profile Completeness Score")
- Subtitle: "Stronger profiles get 3x more job matches"
- Action labels: "Add skills" not "Update skills array"; "Upload resume" not "Add document"

**@EmotionalComfort — Framing:**
- Never: "Your profile is incomplete" (judgment)
- Use: "Your profile is 60% strong. Add 3 items to reach 85%." (growth)
- Celebrate completion: confetti animation when crossing 80% threshold

**@MobilePWAReality — Mobile layout:**
- Progress ring shrinks to 64px on mobile (vs 96px desktop)
- Improvement actions as a vertical list, not horizontal cards
- "Boost your profile in 1 minute" button → 3-step guided flow (resume, skills, LinkedIn)

**@PerformancePerception — Loading:**
- Score computes in <50ms (simple column count). Show instantly, no skeleton needed.
- Animate the ring fill on first render (0 → actual score over 800ms) for a "loading into value" effect

**@TrustMarkerAuditor — Trust signals:**
- "Based on 12 profile fields" (transparency about what's measured)
- Tooltip on each component: "Skills: 4 of 8 added (50%)"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Boost Profile" (opens 3-step guided flow) | Score < 80% |
| Secondary | "View Profile" | Always |
| Tertiary | "Edit Profile" | Score ≥ 80% |

### Empty State
- **Score 0-20%:** "Welcome! Let's build your profile. Add your department to get started →"
- **Preview cards:** Show 3 ghost job cards with lock icon + "Complete profile to unlock"

### Wow Moment
**@UXFrictionHunter — "One-Tap Profile Boost":**
- "Boost your profile in 1 minute" button opens a 3-step guided flow:
  1. Upload resume (drag-drop or camera scan)
  2. Add 3 skills (auto-suggested from `department_default_skills`)
  3. Add LinkedIn (OAuth, no typing)
- After completing: confetti animation + "Your profile is now 85% complete! You'll appear in more searches."

### Anti-Patterns to Avoid
- ❌ Showing score without telling user HOW to improve
- ❌ "Profile incomplete" framing (judgment, not growth)
- ❌ Requiring navigation to a separate page to improve the score (actions must be inline)

---

## Feature 2: Recommended Jobs (A1-A3)

| Attribute | Value |
|---|---|
| **Dashboard** | Student |
| **Effort** | Already live — just add match-reason badges |
| **Stakeholders** | Student |
| **Data source** | `recommend_jobs_for_user` RPC (already deployed) |

### Design Recommendations

**@DashboardIntelligence — Card layout:**
- Hero metric (top): "47 jobs match your profile (+5 this week)"
- 3 top match cards in horizontal row (the "3-card rule")
- Each card: company logo + job title + match score ring (top-right) + match-reason badges + CTA
- "See all 47 jobs →" button below

**@VisualHierarchyAuditor — Match score visualization:**
- Circular progress ring (0-100) in top-right of each card
- Color: red (0-49), yellow (50-74), blue (75-89), green (90-100)
- Hover: shows breakdown (skills 70%, department 15%, location 10%, alumni 5%)
- Click ring: opens "Match Score Breakdown" modal

**@CopyClarityAuditor — Match-reason badges:**
- Pill-shaped, max 3 visible + "See N more"
- 3 colors only: green (weight 3), blue (weight 2), gray (weight 1)
- Short labels:
  - "CSE" (not "Same department: Computer Science")
  - "5 skills match" (not "You have 5 of the required skills")
  - "Bangalore" (not "Matches your preferred location: Bangalore")
  - "3 alumni here" (not "3 alumni work at this company")

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "View Fit" (opens match breakdown modal — educate before commit)
- Secondary: "Save" (low-friction, adds to saved_jobs)
- Tertiary: "Apply Now" (only if eligible; disabled with tooltip if not)

**@TrustMarkerAuditor — Trust signals:**
- Match breakdown: "Skills: 50% + Department: 15% + Location: 10% + Experience: 3%"
- Matched skills list: "5 of 7 skills match: Python, SQL, React, Node.js, Git"
- Missing skills: "Missing: Docker, AWS (add these to improve your match)"
- Confidence: "High confidence (based on your completed profile)"

**@SearchIntelligenceOS — Ranking:**
- Composite score displayed as ring (0-100) with segments
- Secondary sort: by "Alumni at this company" count (A3) as tiebreaker — social proof
- "Your Peers' Path" widget (A4 preview): "5 CSE 2023 graduates with similar skills are now at Google, Amazon, Flipkart"

**@EmotionalComfort — Low match framing:**
- "32% match — Great opportunity to grow!" (not "32% match")
- Context: "This role requires skills you haven't listed yet. If you're interested in learning these, this could be a perfect stretch role."
- "See similar jobs with higher match →" button (links to A7)

**@BehavioralUXResearcher — Social proof:**
- "3 alumni from your batch work at this company" (reduces perceived risk)
- "5 students from your department applied today" (FOMO + belonging)
- "Students with your profile got offers from Google, Microsoft last year" (normative behavior)

**@MobilePWAReality — Mobile:**
- Cards stack vertically (not horizontal row)
- Match badges as horizontal scrollable chips (max 3 visible + "See more")
- Swipe-left to apply, swipe-right to save (Tinder/LinkedIn pattern)
- Haptic feedback on successful apply

**@PerformancePerception — Loading:**
- Skeleton cards with shimmer effect (title line 80% width, company line 50%, badge placeholders)
- RPC takes 200-500ms — skeleton fills the gap
- Pre-fetch on app open (background, non-blocking), cache in IndexedDB with 1-hour TTL
- "3 new jobs added" toast if refresh differs from cache

**@DailyOperator — "What's new since yesterday":**
- "New" badge on jobs posted in last 24 hours
- "Application updates" section: "You applied to 5 jobs this week. 2 shortlisted, 1 rejected."
- "Peer activity" social proof: "3 students from your batch applied today"

**@LoadingStateAuditor — Progressive loading:**
- Phase 1 (100ms): "Finding jobs matching your profile..."
- Phase 2 (300ms): "47 jobs found. Ranking by match..."
- Phase 3 (500ms): Results with match-reason badges

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "View Fit" | Always |
| Secondary | "Save" | Always |
| Tertiary | "Apply Now" | If eligible (profile > 60%) |

### Empty State
- **No skills, no department:** "Add your department and skills to unlock personalized job recommendations. Based on Computer Science, you'd see 47 jobs → [Set Department]"
- **Preview mode:** Show 3 ghost job cards with lock icons + "Complete profile to unlock"

### Wow Moment
**@VisualHierarchyAuditor — "Match Score Breakdown" modal:**
- Radial chart showing score composition (skills 70%, department 15%, location 10%, alumni 5%)
- "Your Peer Comparison": "Students with your profile have a 65% match rate. You're at 82% because you have 2 extra skills: React, TypeScript."
- "Growth Suggestion": "Add these 3 skills to reach 95% match: Docker, AWS, GraphQL"

### Anti-Patterns to Avoid
- ❌ "78% match" with no explanation (black box score)
- ❌ "Apply Now" as primary CTA before user understands the match
- ❌ 10+ match-reason badges in different colors (rainbow badge)
- ❌ "No jobs found" empty state (show preview instead)

---

## Feature 3: Recommended Mentors (B1)

| Attribute | Value |
|---|---|
| **Dashboard** | Student |
| **Effort** | Already live — just add match-reason badges |
| **Stakeholders** | Student, Alumni (as mentors) |
| **Data source** | `recommend_mentors_for_user` RPC (already deployed) |

### Design Recommendations

**@DashboardIntelligence — Card layout:**
- Section title: "Mentors who can guide you"
- 3 mentor cards in horizontal row
- Each card: avatar + name + headline + company + match score ring + match-reason badges + CTA

**@CopyClarityAuditor — Match-reason badges:**
- "Same dept: CSE" (green, weight 3)
- "Works at Google" (blue, weight 2)
- "5 shared skills" (blue, weight 2)
- "Same city: Bangalore" (gray, weight 1)

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "Request Mentorship" (opens a short form: "What do you want to learn?")
- Secondary: "View Profile" (see full mentor profile, mentee reviews, expertise areas)
- Tertiary: "Message" (only if already connected)

**@TrustMarkerAuditor — Trust signals:**
- Mentor rating: "4.8/5 (12 reviews)" — from J3 data
- Mentee success: "3 of 5 mentees got placed at top companies"
- Activity signal: "Active this week" (green dot)
- Profile completeness: "Profile 90% complete"

**@BehavioralUXResearcher — Social proof:**
- "12 students from your department requested this mentor" (social validation)
- "Mentored students have 65% higher placement rate" (outcome proof)

**@EmotionalComfort — Framing:**
- Title: "Mentors who can guide you" (not "Recommended Mentors" — too transactional)
- Subtitle: "Alumni from your department who've been where you are"
- Low match: "This mentor has different expertise — great for exploring new paths!"

**@MobilePWAReality — Mobile:**
- Cards stack vertically
- Avatar + name on first line, headline on second, badges as horizontal chips
- "Request Mentorship" as full-width button at bottom of card

**@PerformancePerception — Loading:**
- Skeleton cards with avatar placeholder (circle), name line, headline line, badge placeholders
- Shimmer effect over 1.5s

**@EmptyStateAuditor — Empty state:**
- No mentors found: "No mentors match your profile yet. Try adding more skills or expanding your interests → [Add Skills]"
- Alternative: "Browse all mentors → [Browse]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Request Mentorship" | Not yet requested |
| Secondary | "View Profile" | Always |
| Tertiary | "Message" | Already connected |

### Empty State
- "No mentors match your profile yet. Add more skills to find mentors in your field → [Add Skills]"
- Alternative: "Browse all mentors →"

### Wow Moment
**@BehavioralUXResearcher — "The Nudge That Changed My Career":**
- Show mentor's mentee outcomes: "3 of this mentor's mentees now work at Google, Microsoft, Amazon"
- "Students with your profile who had a mentor got placed 2.3 months faster on average"

### Anti-Patterns to Avoid
- ❌ Showing mentor score without context ("87% match" — for what?)
- ❌ "Connect" as CTA (too casual for mentorship — use "Request Mentorship")
- ❌ No mentor reviews or ratings visible (trust gap)

---

## Feature 4: Recommended Events (C1)

| Attribute | Value |
|---|---|
| **Dashboard** | Student |
| **Effort** | Already live — just add match-reason badges |
| **Stakeholders** | Student, Alumni |
| **Data source** | `recommend_events_for_user` RPC (already deployed) |

### Design Recommendations

**@DashboardIntelligence — Card layout:**
- Section title: "Events you might like"
- 3 event cards in horizontal row
- Each card: event banner image + title + date + location + match score ring + match-reason badges + CTA

**@CopyClarityAuditor — Match-reason badges:**
- "Your dept: CSE" (green)
- "5 peers attending" (blue — social proof)
- "Tags: AI, ML" (gray — tag overlap)
- "Bangalore" (gray — location)

**@CTAActionClarityAuditor — CTA hierarchy:**
- Primary: "RSVP" (one-click, optimistic UI)
- Secondary: "Add to Calendar" (generates .ics file)
- Tertiary: "Share" (copy link / share to WhatsApp)

**@BehavioralUXResearcher — Social proof:**
- "5 students from your department are attending" (FOMO + belonging)
- "12 alumni from your batch registered" (network effect)
- "Last year, 89% of attendees found it valuable" (normative)

**@DailyOperator — "What's new":**
- "New event" badge on events posted in last 48 hours
- "Filling fast" badge when 80%+ capacity reached
- "Tomorrow" / "This week" time labels for urgency

**@MobilePWAReality — Mobile:**
- Cards stack vertically with banner image at top
- Date as a calendar chip (e.g., "JUL 23" in a colored square)
- "RSVP" as full-width button
- Swipe-right to save to calendar

**@PerformancePerception — Loading:**
- Skeleton cards with image placeholder, title line, date line
- RSVP uses optimistic UI: "Going!" shows immediately, syncs in background

**@EmptyStateAuditor — Empty state:**
- "No events match your interests yet. Add tags to your profile to get event recommendations → [Add Tags]"
- Alternative: "Browse all events →"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "RSVP" | Not yet registered |
| Secondary | "Add to Calendar" | Always |
| Tertiary | "Share" | Always |

### Empty State
- "No events match your interests yet. Add tags like 'AI', 'Career Fair' to get recommendations → [Add Tags]"

### Wow Moment
**@BehavioralUXResearcher — Social proof cascade:**
- "5 students from your department are attending. Last year, attendees had 30% higher placement rates."

### Anti-Patterns to Avoid
- ❌ No social proof on event cards (just title + date)
- ❌ "Learn More" as CTA (use "RSVP" — action-specific)
- ❌ No urgency indicators ("Filling fast", "Tomorrow")

---

## Feature 5: Alumni at This Company (E2)

| Attribute | Value |
|---|---|
| **Dashboard** | Alumni |
| **Effort** | 2 days |
| **Stakeholders** | Alumni, Student |
| **Data source** | SQL query: `profiles WHERE current_company = $1 AND id != $2` |

### Design Recommendations

**@DashboardIntelligence — Widget placement:**
- On alumni dashboard: "Alumni at your company" widget (bottom-right)
- Shows 3 alumni cards with avatar, name, title, batch, "Connect" button
- "See all 12 alumni at Amazon →" link

**@SearchIntelligenceOS — Discovery flow:**
- Entry point 1: Dashboard widget (proactive — shows alumni at user's company)
- Entry point 2: Search bar autocomplete ("alumni at Google" → instant results)
- Entry point 3: Job card "3 alumni here" badge → click to see alumni list

**@DataTableListUX — List design:**
- Card-list hybrid, 48px row height
- Columns: Avatar + Name + Title + Batch + Badges (same dept, shared skills)
- Expandable row: click to reveal profile preview (no page navigation)
- Quick actions: "Connect" inline, "Message" in overflow

**@CopyClarityAuditor — Labels:**
- Title: "Alumni at Amazon" (not "Alumni at This Company" — use the actual company name)
- Subtitle: "12 alumni from your college work here"
- Badge: "Same dept: CSE" / "2020 batch" / "5 shared skills"

**@CTAActionClarityAuditor — Context-aware CTAs:**
- No mutual connections: "View Profile" (low commitment)
- 3+ mutual connections: "Connect" (higher confidence)
- Already connected: "Message" (actionable)
- Request sent: "Request Sent" (disabled, with "Cancel" option)

**@TrustMarkerAuditor — Trust signals:**
- "Same department: Computer Science, 2020 batch"
- "3 shared connections: [A] [B] [C]"
- "Active this week" (green dot)
- Profile completeness: "Profile 80% complete"

**@UXFrictionHunter — Minimum connection signals:**
- Only show alumni with ≥2 connection signals (same dept + same batch, or same company + shared skills)
- Never show strangers with zero connection — feels like a broken feature

**@MobilePWAReality — Mobile:**
- Bottom sheet for filters (department, batch, location)
- Cards stack vertically
- Swipe-right to connect, swipe-left to view profile

**@PerformancePerception — Loading:**
- Skeleton list with avatar circles, name lines, title lines
- Query is fast (<200ms) — show results almost instantly

**@EmptyStateAuditor — Empty state:**
- "No alumni at Amazon yet. Be the first! Update your current company → [Update Profile]"
- Alternative: "Browse alumni by industry → [Browse]"

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Connect" | 3+ mutual connections |
| Primary | "View Profile" | 0-2 mutual connections |
| Secondary | "Message" | Already connected |

### Empty State
- "No alumni at Amazon yet. Be the first! Update your current company → [Update]"

### Wow Moment
**@SearchIntelligenceOS — "Your Company Network":**
- "You're not alone at Amazon! 12 alumni from your college work here. 3 are from your department. Connect with them →"

### Anti-Patterns to Avoid
- ❌ Showing alumni with zero connection signals (feels like strangers)
- ❌ "Connect" CTA when there are no mutual connections (premature)
- ❌ Full page navigation to view profile (use expandable row or modal)

---

## Feature 6: People You May Know (K2)

| Attribute | Value |
|---|---|
| **Dashboard** | Alumni |
| **Effort** | 3 days |
| **Stakeholders** | Alumni, Student |
| **Data source** | SQL: weighted match on department + batch + skills + company + location |

### Design Recommendations

**@DashboardIntelligence — Widget placement:**
- On alumni dashboard: "People you may know" section
- 3 alumni cards with connection strength indicator
- "See all suggestions →" link

**@SearchIntelligenceOS — Guided discovery:**
- Not a search bar — a proactive recommendation
- Show 3 cards with different connection angles:
  - Card 1: "From your batch" (2022 graduates)
  - Card 2: "In your city" (Bangalore-based)
  - Card 3: "Same department" (CSE alumni)

**@CopyClarityAuditor — Labels:**
- Title: "People you may know" (not "Recommended Connections" — too LinkedIn)
- Subtitle: "Alumni from your network you haven't connected with yet"
- Match reason: "Same dept: CSE, 2020 batch" / "3 shared connections" / "Works at Google"

**@CTAActionClarityAuditor — Context-aware CTAs (critical):**
- 0 mutual connections: "View Profile" (low commitment)
- 1-2 mutual connections: "Connect" (medium confidence)
- 3+ mutual connections: "Connect" (high confidence, highlighted button)
- Already connected: "Message" (actionable)
- Request sent: "Request Sent" (disabled + "Cancel")

**@TrustMarkerAuditor — Multi-layer trust signals:**
- Primary reason: "Same department: Computer Science, 2020 batch"
- Secondary: "3 shared connections: [A] [B] [C]"
- Activity: "Active this week" (green dot)
- Profile: "Profile 80% complete"
- All signals visible on the card — no need to click through

**@UXFrictionHunter — Minimum threshold:**
- Only suggest alumni with ≥2 connection signals
- If zero match: don't show the card at all (better to show fewer, higher-quality suggestions)
- "No new suggestions right now. Check back after more alumni join →"

**@BehavioralUXResearcher — Social proof:**
- "3 mutual connections: [Avatar] [Avatar] [Avatar]" (show actual photos, not just names)
- "12 alumni from your batch are already connected"

**@NavigationMemoryAuditor — Deep links:**
- Each suggestion card should be bookmarkable: `/alumni/suggestions?ref=dashboard`
- "Save this suggestion for later" option

**@MobilePWAReality — Mobile:**
- Cards stack vertically
- Mutual connection avatars as horizontal scroll
- "Connect" as full-width button
- Swipe-right to connect, swipe-left to dismiss

**@PerformancePerception — Loading:**
- Skeleton cards with avatar, name, headline, connection placeholders
- Pre-fetch on app open, cache for 1 hour

**@EmptyStateAuditor — Empty state:**
- "No new suggestions right now. Complete your profile to help us find your network → [Complete Profile]"
- Alternative: "Browse alumni by department → [Browse]"

**@EmotionalComfort — Framing:**
- Never: "You have no connections" (isolating)
- Use: "Your network is growing! Here are 3 alumni you might know."

### CTA Hierarchy
| Priority | CTA | Condition |
|---|---|---|
| Primary | "Connect" | 3+ mutual connections (highlighted) |
| Primary | "Connect" | 1-2 mutual connections (standard) |
| Primary | "View Profile" | 0 mutual connections |
| Secondary | "Message" | Already connected |
| State | "Request Sent" | Pending (disabled + cancel) |

### Empty State
- "No new suggestions right now. Add more to your profile to help us find your network → [Complete Profile]"

### Wow Moment
**@CTAActionClarityAuditor — Adaptive CTA:**
- The CTA changes based on connection strength, making the platform feel intelligent:
  - "View Profile" → "Connect" → "Request Sent" → "Message"
- This progression makes the user feel the platform understands their relationship state

### Anti-Patterns to Avoid
- ❌ Suggesting people with zero connection signals (feels like strangers, not "people you may know")
- ❌ Static "Connect" CTA regardless of connection strength (missed opportunity for adaptive UX)
- ❌ Showing the same suggestions every time (rotate and refresh)
- ❌ No "Dismiss" / "Not interested" option (suggestions pile up)

---

## Wave 1 Summary

| Feature | Primary CTA | Key Trust Marker | Key Empty State Action |
|---|---|---|---|
| J1 Profile Score | "Boost Profile" | "Based on 12 profile fields" | "Add department to unlock" |
| A1-A3 Jobs | "View Fit" | Match breakdown + missing skills | "Add skills to unlock 47 jobs" |
| B1 Mentors | "Request Mentorship" | "4.8/5 (12 reviews)" + mentee outcomes | "Add skills to find mentors" |
| C1 Events | "RSVP" | "5 peers attending" | "Add tags to get recommendations" |
| E2 Alumni at Company | "Connect" / "View Profile" | "Same dept + 3 shared connections" | "Be the first! Update company" |
| K2 People You May Know | "Connect" (adaptive) | Multi-layer: dept + batch + mutuals | "Complete profile to find network" |

**Total Wave 1 effort:** 6 days (1 + 0 + 0 + 0 + 2 + 3)
**Personas applied:** 20/20
