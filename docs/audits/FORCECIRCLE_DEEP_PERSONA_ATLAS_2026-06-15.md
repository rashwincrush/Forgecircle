## 5.3 EVENTS MODULE

### Routes
- `/events/*` — EventsPage hub
- `/events/my-registrations`
- `/events/create`, `/events/new`, `/events/edit/:id`
- `/events/:id/feedback`
- `/admin/events/:id/feedback`
- `/admin/events/moderation`

### Persona: The Social Connector (Alumni/Student)
- **Mental Model:** "What's happening? Can I attend? Will it help my career?"
- **Browse Pattern:** Scrolls card grid, filters by date/topic/format
- **Registration Flow:** One-click for free, multi-step for paid
- **Feedback Mode:** Reflective — rates event, writes review, shares takeaways

### Persona: The Event Architect (Admin)
- **Mental Model:** "I'm creating experiences that build community."
- **Creation Flow:** Title -> Description -> Date/Time -> Capacity -> Image -> Publish
- **Monitoring:** Real-time registration counter, capacity warnings, attendee list
- **Moderation:** Review comments, flag inappropriate content, manage RSVPs

### Button Personas (Events)
- `Register` -> Primary, changes to `Registered` with checkmark, one-click undo
- `Add to Calendar` -> Secondary, generates .ics file
- `Share Event` -> Opens share sheet (copy link, social, email)
- `Cancel Registration` -> Destructive, confirmation with "Spots are limited" warning
- `Create Event` -> Admin-only, prominent on empty state

## 5.4 JOBS MODULE

### Routes
- `/jobs` — Browse
- `/jobs/:id` — Detail
- `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`
- `/jobs/:id/edit`
- `/jobs/applications` — Employer view
- `/my-applications` — Applicant view
- `/jobs/:jobId/manage`, `/jobs/:id/applications`
- `/jobs/:jobId/applicants/:id`

### Persona: The Job Seeker (Student/Alumni)
- **Mental Model:** "Find the right role, apply quickly, track my progress."
- **Browse Pattern:** Filter-heavy (role, location, experience, company), scan-read, bookmark for later
- **Apply Pattern:** Pre-filled profile, upload resume, cover letter optional, submit -> confirmation -> status tracking
- **Anxiety Point:** "Did they see my application?" -> Needs status updates, read receipts

### Persona: The Talent Magnet (Employer)
- **Mental Model:** "Post openings, review candidates, make hires."
- **Post Pattern:** Select company -> fill details -> set requirements -> preview -> publish
- **Review Pattern:** Sort by match score, quick-scan resumes, shortlist/reject/message
- **Success Metric:** Time-to-hire, application quality, candidate engagement

### Persona: The Job Curator (Admin)
- **Mental Model:** "Ensure quality postings, no scams, fair access."
- **Actions:** Review flagged postings, verify company legitimacy, remove expired jobs
- **Table Persona:** Sort by reports, date posted, company verification status

### Button Personas (Jobs)
- `Apply Now` -> Primary, prominent on card AND detail page
- `Save Job` -> Icon toggle, saved state persists across sessions
- `Post a Job` -> Employer/Alumni CTA, sticky on scroll
- `Shortlist` (Employer) -> Status change with candidate notification
- `Reject` (Employer) -> Optional reason, template responses, batch action
- `Withdraw Application` (Applicant) -> Confirmation, reason optional, notification to employer

## 5.5 DIRECTORY MODULE

### Routes
- `/directory` — Browse
- `/directory/:id` — Profile detail

### Persona: The Network Builder (All non-employer roles)
- **Mental Model:** "Find people I know, people I should know, people who can help."
- **Search Pattern:** Name search -> filter by year/major/company/location -> view profile -> connect/message
- **Discovery Pattern:** "People you may know", recently joined, trending profiles
- **Privacy Concern:** "What can they see about me?" -> Needs privacy controls visibility

### Profile Card Persona (Directory listing)
- **Elements:** Avatar, name, headline, company, year, location, mutual connections, action buttons
- **Hover State:** Expand to show expertise tags, availability, last active
- **Action Buttons:** `Message` (if connected), `Connect` (if not), `View Profile`

### Profile Detail Persona
- **Layout:** Header (cover image, avatar, name, actions), About, Experience, Education, Skills, Contact
- **Contact Section:** Locked for non-connections (shows "Connect to see contact info")
- **Action Bar:** Message, Connect, Share, Bookmark

### Button Personas (Directory)
- `Connect` -> Primary, sends request with optional note
- `Message` -> Secondary (only if connected), opens Messages
- `Share Profile` -> Copy link, social share, email
- `Request Introduction` -> If mutual connection exists

## 5.6 MENTORSHIP MODULE

### Routes
- `/mentorship` — Hub with tabs
- `/mentorship/info`
- `/mentorship/mentor/:id` — Mentor profile

### Tabs within MentorshipLayout
- `?tab=find` — Find Mentors
- `?tab=requests&sub=sent` — My Sent Requests
- `?tab=requests&sub=received` — Requests to Me
- `?tab=mentee` — My Mentors (as mentee)
- `?tab=mentor` — My Mentees (as mentor)
- `?tab=settings&mode=mentor` — Mentor Settings
- `?tab=settings&mode=mentee` — Mentee Settings

### Persona: The Mentee (Student/Alumni)
- **Mental Model:** "I need guidance. Who can help me? How do I ask without being annoying?"
- **Discovery Pattern:** Browse mentor cards -> filter by expertise -> read reviews -> check availability -> craft request
- **Request Pattern:** Select topic -> write goals -> specify time commitment -> submit
- **Active Relationship:** Chat, schedule sessions, track progress, give feedback

### Persona: The Mentor (Alumni/Admin)
- **Mental Model:** "I want to give back, but I have limited time."
- **Setup Pattern:** Create mentor profile -> set expertise -> set availability -> set max mentees
- **Request Management:** Review requests -> accept/decline with reason -> onboard mentee
- **Active Relationship:** Guide, chat, schedule, celebrate milestones, gently end when goals met

### Persona: The Mentorship Admin
- **Mental Model:** "Pairing people is an art. I need data to do it well."
- **Actions:** Review mentor applications, monitor active pairs, intervene in conflicts, celebrate successes
- **Dashboard:** Match rate, satisfaction scores, active pairs, completion rate

### Button Personas (Mentorship)
- `Request Mentorship` -> Primary on mentor card, opens structured request form
- `Accept Request` -> Primary, with option to set first meeting
- `Decline Request` -> Destructive, requires reason (template options: "At capacity", "Not a good fit", "Too busy")
- `Schedule Session` -> Opens calendar picker, sends invite to both parties
- `End Mentorship` -> Requires completion feedback from both sides, celebration modal if successful
- `Become a Mentor` -> CTA for eligible alumni, opens profile setup wizard

## 5.7 GROUPS/CHAPTERS MODULE

### Routes
- `/groups/*` — GroupsPage hub
- `/groups/:id/manage` — Group management

### Persona: The Community Member
- **Mental Model:** "My people. My interests. My alumni chapter."
- **Browse Pattern:** Discover groups -> join -> read posts -> engage -> create content
- **Engagement Pattern:** Likes, comments, shares, event RSVPs within group

### Persona: The Group Admin
- **Mental Model:** "I'm the host. I set the tone, enforce rules, grow the community."
- **Actions:** Approve members, moderate posts, pin announcements, create events, manage settings
- **Analytics:** Member growth, post engagement, active vs lurker ratio

### Button Personas (Groups)
- `Join Group` -> Instant for open, "Request Pending" for private
- `Create Post` -> Rich text, image upload, poll creation, @mentions
- `Pin Post` -> Admin-only, sticky at top with pin icon
- `Remove Member` -> Admin-only, confirmation, optional reason
- `Leave Group` -> Confirmation, option to hide from profile

## 5.8 ALUMNI GIVING MODULE

### Routes
- `/alumni-giving` — Browse campaigns
- `/alumni-giving/:itemId` — Campaign detail
- `/alumni-giving/my-contributions` — Personal history
- `/admin/alumni-giving` — Admin management

### Persona: The Contributor (Alumni)
- **Mental Model:** "Giving back to the place that shaped me."
- **Browse Pattern:** Scroll campaigns -> read impact stories -> view progress -> donate
- **Donation Pattern:** Select amount (presets + custom) -> payment info -> confirmation -> receipt
- **Emotion:** Pride, nostalgia, generosity, social proof ("234 alumni have contributed")

### Persona: The Campaign Manager (Admin)
- **Mental Model:** "I need to inspire people to give, then track every dollar."
- **Actions:** Create campaign -> set goal -> upload media -> publish -> monitor -> thank donors -> close
- **Critical Metrics:** Amount raised, donor count, average donation, recurring rate

### Button Personas (Giving)
- `Contribute Now` -> Primary, prominent on campaign card and detail
- `Set Up Recurring` -> Secondary, subscription-style UI
- `Share Campaign` -> Social proof emphasis ("Help us reach our goal!")
- `Download Receipt` -> Post-donation, tax-related, needs official formatting
- `Verify Payment` (Admin) -> Dual-approval workflow, audit trail

## 5.9 MESSAGING MODULE

### Route: `/messages`

### Persona: The Conversationalist (All roles)
- **Mental Model:** "LinkedIn messaging but warmer, more trusted."
- **Conversation List:** Recent, unread count, preview, timestamp, search
- **Chat Window:** Real-time, file sharing, mentorship context, connection status
- **New Conversation:** Search users, connection gate, first message guidance

### Persona: The Moderator (Admin)
- **Mental Model:** "Private messages can still violate policies."
- **Actions:** Review reported messages, view context, take action (warn, suspend, ban)
- **Privacy Balance:** See reported messages + surrounding context, NOT all messages

### Button Personas (Messaging)
- `Send` -> Primary, disabled when empty, Enter key shortcut
- `Attach File` -> Paperclip icon, drag-and-drop zone, size/type validation
- `Report Message` -> In message dropdown menu, requires reason selection
- `Block User` -> Confirmation, affects all future interactions
- `Mark as Read/Unread` -> Toggle, affects badge count

## 5.10 NEWS MODULE

### Routes
- `/news` — Browse
- `/news/:slug` — Article detail
- `/admin/news` — Admin management

### Persona: The Reader (All roles)
- **Mental Model:** "What's happening in my alumni community?"
- **Browse Pattern:** Scroll feed -> filter by category -> read article -> share/comment
- **Reading Pattern:** Skim headlines -> read summaries -> deep dive -> engage

### Persona: The Editor (Admin)
- **Mental Model:** "The voice of the institution. Every word matters."
- **Creation Pattern:** Title -> category -> featured image -> body -> SEO meta -> schedule/publish
- **Analytics:** Views, shares, time on page, top referrers

### Button Personas (News)
- `Read More` -> Card expansion or navigation to detail page
- `Share Article` -> Copy link, social, email with preview
- `Bookmark` -> Save for later, reading list
- `Publish` (Admin) -> Confirmation with "Notify subscribers?" toggle
- `Schedule` (Admin) -> Date/time picker, timezone aware

## 5.11 ADMIN CONSOLE MODULE

### Routes
- `/admin/users`, `/admin/settings`, `/admin/analytics`, `/admin/csv`
- `/admin/data-tools`, `/admin/verify`, `/admin/groups`
- `/admin/email-templates`, `/admin/payments`, `/admin/campaigns`
- `/admin/messaging`, `/admin/feedback`, `/admin/insights`
- `/admin/support`, `/admin/support/:ticketId`
- `/admin/mentor-approvals`, `/admin/events/moderation`
- `/admin/alumni-giving`

### Persona: The Operator (Admin/Super Admin)
- **Mental Model:** "Every screen is a control panel. Every action affects real people."
- **Navigation Pattern:** Sidebar admin section -> specific module -> filter -> act -> verify
- **Cognitive Load:** HIGH — must understand consequences of every action
- **Trust Requirement:** All actions need audit trails, undo where possible, confirmation for irreversible

### Button Personas (Admin Console)
- `Approve` -> Requires reason, batch capability, auto-notify user
- `Reject` -> Requires mandatory reason, template options, appeal path
- `Suspend` -> Duration selector, reason required, auto-restore date
- `Delete` -> Multi-step confirmation, "This affects X users" warning, undo window
- `Export` -> Format selection (CSV, JSON, PDF), date range, column picker
- `Impersonate` -> DANGER: password re-auth, audit log, time limit, "You're acting as [User]" banner

---

# 6. ATOMIC COMPONENT PERSONAS

## 6.1 Buttons (Atoms)

Every button in the system must answer: **Who presses this? When? Why? What do they expect?**

| Button Type | Persona | Interaction Expectation | Visual Treatment |
|-------------|---------|------------------------|------------------|
| **Primary CTA** | Task-Oriented User | "This is the main thing I came here to do" | High contrast, prominent, single per screen |
| **Secondary CTA** | Browser/Explorer | "I might want to do this too" | Outlined or ghost, less prominent |
| **Tertiary/Link** | Power User | "I know what I'm doing, just give me the link" | Text only, underlined on hover |
| **Destructive** | Anxious User | "Am I sure? Can I undo?" | Red, confirmation required, undo offered |
| **Icon Button** | Mobile-First User | "I need this to be tappable" | 44px minimum, tooltip on desktop |
| **Toggle/Switch** | Power User | "I want to flip this quickly" | Immediate feedback, no page reload |
| **Loading** | Task-Oriented User | "Something is happening, don't panic" | Spinner + disabled state, progress if known |
| **Disabled** | Anxious User | "Why can't I click this? What do I need to do?" | Tooltip explaining WHY disabled |

## 6.2 Forms (Molecules)

| Form Element | Persona | UX Requirement |
|--------------|---------|----------------|
| **Text Input** | Power User | Tab navigation, auto-focus, auto-save draft |
| **Password** | Security-Conscious | Show/hide toggle, strength meter, breach check |
| **Search** | Browser | Type-ahead, recent searches, clear button, no results state |
| **Select/Dropdown** | Task-Oriented | Keyboard navigation, type-to-filter, clear option |
| **Date Picker** | Mobile-First | Native picker on mobile, calendar grid on desktop, timezone awareness |
| **File Upload** | Anxious User | Drag zone, progress bar, format validation, preview, remove option |
| **Rich Text** | Content Creator | Format toolbar, markdown support, paste-from-Word, image embed |
| **Checkbox/Radio** | Power User | Click label to select, group keyboard navigation |
| **Slider** | Visual Learner | Immediate value feedback, min/max labels |

## 6.3 Tables (Organisms)

| Table Feature | Persona | UX Requirement |
|---------------|---------|----------------|
| **Sortable Header** | Power User | Click to sort, indicator of current sort, multi-column sort |
| **Filter Row** | Browser | Inline filters per column, "Clear all" button, filter count badge |
| **Row Selection** | Power User | Checkbox per row, shift+click range select, select-all, bulk actions bar |
| **Pagination** | Browser | Page numbers, "Show all", items-per-page selector, jump to page |
| **Empty State** | Anxious User | Friendly illustration, "No results yet" copy, CTA to create/add |
| **Loading State** | Task-Oriented | Skeleton rows, not spinner (preserves layout) |
| **Actions Column** | Power User | Hover to reveal, overflow menu for many actions, confirmation for destructive |

## 6.4 Cards (Molecules)

| Card Type | Persona | UX Requirement |
|-----------|---------|----------------|
| **Event Card** | Social Connector | Image, date badge, title, location, capacity indicator, CTA button |
| **Job Card** | Job Seeker | Company logo, title, tags, salary hint, posted date, bookmark + apply |
| **Profile Card** | Network Builder | Avatar, name, headline, mutual connections, quick actions |
| **Mentor Card** | Mentee | Avatar, expertise tags, availability, rating, response time, request CTA |
| **News Card** | Reader | Featured image, category tag, title, excerpt, read time, date |
| **Group Card** | Community Member | Cover image, member count, last activity, join button |
| **Campaign Card** | Contributor | Impact image, progress bar, goal, days remaining, contribute CTA |

## 6.5 Modals/Dialogs (Organisms)

| Modal Type | Persona | UX Requirement |
|------------|---------|----------------|
| **Confirmation** | Anxious User | Clear question, consequences stated, primary action obvious, cancel easy |
| **Form Modal** | Task-Oriented | Same form standards as page, auto-focus first field, Escape to cancel |
| **Detail Modal** | Browser | Rich content, expandable, related links, "Open in full page" option |
| **Success** | Everyone | Celebration micro-interaction, clear next steps, dismissible |
| **Error** | Anxious User | Friendly tone, actionable fix, contact support option, no blame |
| **Onboarding** | Newcomer | Step indicator, skip option, progress save, celebration at end |

## 6.6 Notifications (Atoms/Molecules)

| Notification Type | Persona | UX Requirement |
|---------------------|---------|----------------|
| **Toast** | Task-Oriented | Auto-dismiss 5s, action button if applicable, never block interaction |
| **Banner** | All | Dismissible, persistent if critical, color-coded by severity |
| **Badge** | Browser | Red dot for new, number for count, max 99+ |
| **In-App Alert** | Anxious User | Modal or banner, requires acknowledgment, explains what to do |
| **Email** | Offline User | Same info as in-app, deep link to action, plain text fallback |
| **Push** | Mobile-First | Short, actionable, opens directly to relevant screen |

---

# 7. EMOTIONAL JOURNEY TOUCHPOINT MATRIX

## 7.1 First-Time User Journey

| Touchpoint | Screen/Element | Emotion | Desired Design Response |
|------------|----------------|---------|----------------------|
| Landing | `/` (HomePage) | Curious | Clean value prop, social proof, clear CTA |
| Register | `/register` | Hopeful | Simple form, role selection, expectation setting |
| Verify Email | `/verify-email` | Impatient | Clear instructions, resend option, "Check spam" tip |
| Complete Profile | `/complete-profile` | Overwhelmed | Stepper, progress bar, save & continue, skip with warning |
| First Dashboard | `/dashboard` | Excited | Welcome message, getting started checklist, empty states with CTAs |
| First Action | Varies | Proud | Celebration toast, "You did it!" reinforcement |

## 7.2 Daily User Journey (Alumni)

| Touchpoint | Screen/Element | Emotion | Desired Design Response |
|------------|----------------|---------|----------------------|
| Login | `/login` | Routine | Quick auth, "Welcome back, [Name]" |
| Dashboard | `/dashboard` | Curious | New content since last visit, personalized feed |
| Check Messages | `/messages` | Social | Unread badges, conversation previews, quick reply |
| Browse Jobs | `/jobs` | Hopeful | New listings since last visit, saved searches, recommendations |
| Read News | `/news` | Informed | Trending articles, personalized based on interests |
| Logout | Navigation | Satisfied | "See you soon!", session summary if applicable |

## 7.3 Crisis Journey (Admin)

| Touchpoint | Screen/Element | Emotion | Desired Design Response |
|------------|----------------|---------|----------------------|
| Alert | Notification/Email | Alarmed | Severity indicator, one-click to relevant admin screen |
| Investigate | `/admin/messaging` or `/admin/users` | Focused | Filter presets, recent activity, audit trail |
| Take Action | Modal/Form | Authoritative | Clear consequences, confirmation required, undo window |
| Verify | Activity Logs | Relieved | Confirmation of action, system status returned to green |
| Report | (Internal) | Proud | Incident summary, time to resolution, lessons learned |

## 7.4 Transaction Journey (Alumni Giving)

| Touchpoint | Screen/Element | Emotion | Desired Design Response |
|------------|----------------|---------|----------------------|
| Discover | `/alumni-giving` | Inspired | Impact stories, progress bars, social proof |
| Learn More | `/alumni-giving/:itemId` | Connected | Detailed story, fund allocation transparency, donor wall |
| Contribute | Donation Form | Generous | Amount presets, recurring toggle, "Your impact" calculator |
| Payment | Checkout | Trusting | Secure badges, multiple payment methods, no hidden fees |
| Confirmation | Success Screen | Proud | Thank you message, share option, tax receipt, impact summary |
| Follow Up | Email Receipt | Appreciated | Official receipt, campaign updates option, next campaign suggestion |

---

# 8. ACCESSIBILITY & INCLUSIVE PERSONAS

## 8.1 Screen Reader User
- **Needs:** Semantic HTML, ARIA labels, focus management, skip links, alt text
- **Critical Screens:** All — especially auth, forms, tables, navigation
- **Button Requirements:** Descriptive labels ("Apply for Software Engineer role at Google" not "Apply")
- **Table Requirements:** Proper `<th>` scope, caption, row headers
- **Modal Requirements:** Focus trap, Escape to close, return focus to trigger

## 8.2 Keyboard-Only User
- **Needs:** Full keyboard navigation, visible focus indicators, logical tab order
- **Critical Screens:** Admin tables, form-heavy screens, navigation
- **Shortcuts:** `/` for search, `?` for help, `j/k` for next/previous item (power user)

## 8.3 Low Vision User
- **Needs:** Minimum 4.5:1 contrast, scalable fonts (up to 200%), zoom-friendly layouts
- **Critical Screens:** Text-heavy screens (news, job descriptions, messages)
- **Settings:** Text size toggle, high contrast mode

## 8.4 Color Blind User
- **Needs:** Color not sole indicator, patterns/icons + color, labels on charts
- **Critical Screens:** Analytics dashboards, status indicators, heat maps
- **Pattern:** Use icon + color + text for all status indicators

## 8.5 Motor Impairment User
- **Needs:** Large touch targets (44px minimum), generous spacing, no time limits
- **Critical Screens:** All mobile screens, drag-and-drop interfaces
- **Alternative:** Keyboard shortcuts, voice navigation support

## 8.6 Cognitive Load Sensitivity
- **Needs:** Clear language, consistent patterns, error prevention, undo capability
- **Critical Screens:** Complex workflows (event creation, job posting, mentorship request)
- **Pattern:** Progress indicators, inline help, confirmation for irreversible actions

---

# 9. ANTI-PERSONAS (Who NOT to Design For)

## 9.1 The Malicious Actor
- **Don't Design For:** Easy bulk deletion without confirmation, unchecked admin powers, exposed PII
- **Design Against:** Rate limiting, audit logs, confirmation dialogs, RLS policies, activity monitoring

## 9.2 The Drive-By Spammer
- **Don't Design For:** One-click mass messaging, unverified posting, easy account creation
- **Design Against:** Connection requirements for messaging, approval gates, captcha, rate limits

## 9.3 The Data Scraper
- **Don't Design For:** Unauthenticated directory access, bulk profile export, public API without limits
- **Design Against:** Authentication required, pagination, RLS policies, bot detection

## 9.4 The Indecisive Forever-Browser
- **Don't Design For:** Infinite options without guidance, no clear CTAs, ambiguous navigation
- **Note:** While we want to help browsers, the UI must still guide toward action. Empty states need CTAs.

---

# 10. CROSS-MODULE PERSONA INTERSECTION MATRIX

## 10.1 Multi-Hat User Scenarios

| User | Hat 1 | Hat 2 | Hat 3 | Context Switching Need |
|------|-------|-------|-------|----------------------|
| Alumni Mentor | Alumni | Mentor | Mentee | Mentorship tab switcher, dual dashboard widgets |
| Admin Alumni | Admin | Alumni | — | Admin sidebar section, "View as Alumni" toggle |
| Employer Alumni | Employer | Alumni | — | Role context switch, different sidebar per context |
| Super Admin | super_admin | All | — | Impersonation mode, "Acting as" banner |

## 10.2 Notification Cross-Module Persona

| Trigger Module | Recipient Role | Notification Type | Action Destination |
|----------------|----------------|-------------------|-------------------|
| Jobs (New Application) | Employer | Email + In-App | `/jobs/applications` |
| Jobs (Status Change) | Student/Alumni | In-App + Email | `/my-applications` |
| Events (Registration) | Admin | In-App | `/admin/events/:id/feedback` |
| Events (Reminder) | Attendee | Email + Push | `/events/:id` |
| Mentorship (New Request) | Mentor | In-App + Email | `/mentorship?tab=requests&sub=received` |
| Mentorship (Accepted) | Mentee | In-App + Email | `/mentorship?tab=mentee` |
| Messages (New DM) | Any | In-App + Push + Email (if away) | `/messages` |
| Groups (New Post) | Member | In-App (batchable) | `/groups/:id` |
| News (New Article) | All | In-App (digestible) | `/news/:slug` |
| Admin (User Reported) | Admin | In-App + Email | `/admin/messaging` |
| Admin (New User Pending) | Admin | In-App | `/admin/users` |

---

# 11. QUICK REFERENCE: PERSONA-TO-ROUTE MAPPING

## 11.1 By Role

### Super Admin (Sovereign Priya)
**Every route + Admin Console:** All `/admin/*` routes, impersonation capability, raw data access, system settings

### Admin (Operational Arjun)
**All user routes + Admin Console:** `/admin/users`, `/admin/settings`, `/admin/analytics`, `/admin/events/*`, `/admin/messaging`, `/admin/support`, `/admin/alumni-giving`, content creation routes

### Alumni (Engaged Ananya)
**Full Community Access:** `/dashboard`, `/directory`, `/events`, `/jobs` (browse + post), `/mentorship` (mentor + mentee), `/groups`, `/news`, `/messages`, `/alumni-giving`, `/profile`

### Student (Aspiring Rahul)
**Browse + Apply:** `/dashboard`, `/directory`, `/events`, `/jobs` (browse + apply), `/mentorship` (mentee only), `/groups`, `/news`, `/messages`, `/profile`

### Employer (Recruiter Sarah)
**Jobs + Company Only:** `/dashboard`, `/jobs` (browse + post + manage applications), `/messages`, `/company/edit`, `/profile`

## 11.2 By Behavioral Persona

| Behavioral Persona | Favorite Screens | Pain Point Screens | Key UX Needs |
|--------------------|------------------|-------------------|--------------|
| **Power User** | Admin tables, Analytics, Bulk operations | Wizards, tutorials, multi-step flows | Keyboard nav, batch actions, raw data |
| **Browser** | Directory, News, Groups, Events | Empty states without CTAs, dead ends | Rich previews, infinite scroll, breadcrumbs |
| **Task-Oriented** | Job apply, Event register, Post job | Upsells, unrelated content | Direct paths, progress indicators, email confirmations |
| **Mobile-First** | Messages, Notifications, News feed | Hover-dependent UIs, tiny touch targets | Large buttons, pull-to-refresh, native pickers |
| **Anxious User** | Mentorship request, First message, Job apply | Irreversible actions without warning | Undo capability, reassurance copy, clear consequences |
| **Multi-Hat** | Mentorship (dual role), Admin/Alumni | Confusing context, mixed permissions | Role indicators, separate notification streams |

---

# 12. PERSONA-BASED UX CHECKLIST

Use this checklist when designing ANY new feature, page, or component:

## 12.1 For Every New Page/Screen
- [ ] Which role(s) access this? What's their mental model?
- [ ] What's the primary behavioral persona? (Power User, Browser, Task-Oriented, Mobile-First, Anxious)
- [ ] What's the emotional state? (Excited, anxious, focused, relaxed)
- [ ] What's the empty state persona? (Newcomer, lapsed, no results)
- [ ] Is it accessible to screen reader, keyboard-only, low vision users?
- [ ] What's the mobile persona? (Does it work on touch, small screens?)

## 12.2 For Every New Button/Action
- [ ] Who presses this? What's their goal?
- [ ] Is it reversible? If not, is there confirmation?
- [ ] What's the disabled state? Why might it be disabled?
- [ ] What's the loading state? How long might it take?
- [ ] What's the success state? Is there celebration/confirmation?
- [ ] What's the error state? Is it friendly and actionable?

## 12.3 For Every New Form
- [ ] Which persona fills this? (Expert, novice, anxious, rushed)
- [ ] Are there templates/examples for complex fields?
- [ ] Is inline validation used? (Not just post-submit)
- [ ] Can the user save a draft?
- [ ] Is the submit button behavior clear? (Primary, disabled until valid)
- [ ] Are error messages specific and helpful?

## 12.4 For Every New Table/List
- [ ] Does it support sorting? Filtering? Searching?
- [ ] Can power users select multiple rows for batch actions?
- [ ] What's the loading state? (Skeleton, not spinner)
- [ ] What's the empty state? (Friendly, with CTA if applicable)
- [ ] Are actions accessible via keyboard?

## 12.5 For Every New Notification
- [ ] Is it actionable? (Deep link to relevant screen)
- [ ] Is it dismissible? (If not critical)
- [ ] Is it aggregated? (Don't spam with 50 individual toasts)
- [ ] Is it multi-channel? (In-app + email + push as appropriate)
- [ ] Does it respect Do Not Disturb / quiet hours?

---

# 13. BEST PRACTICES FROM RESEARCH

### Nielsen Norman Group Insights Applied:
1. **Personas are living documents** — update as user research comes in
2. **Concrete over abstract** — "Priya" is more memorable than "Admin user, 35-45"
3. **Relevant details only** — favorite wine doesn't matter; device preference does
4. **Team creation** — involve developers, QA, product in persona definition
5. **Analytics segmentation** — validate personas with real behavior data

### Atomic Design Methodology Applied:
1. **Atoms** (buttons, inputs, labels) have nano-personas
2. **Molecules** (search bar, form fields) have micro-personas
3. **Organisms** (tables, cards, modals) have component personas
4. **Templates** (page layouts) have screen personas
5. **Pages** (specific screens) have contextual personas

### Enterprise SaaS Behavioral Spectrum Applied:
1. **Power users** need efficiency over guidance
2. **Occasional users** need guidance over efficiency
3. **All users** need consistency and predictability
4. **Mobile users** need touch-optimized, offline-resilient experiences
5. **Anxious users** need reassurance and safety nets

---

*Generated: 2026-06-15*
*Methodology: NN/G Persona Framework + Atomic Design + Enterprise SaaS Behavioral Spectrum + Emotional Journey Mapping*
*Evidence Source: Complete codebase audit of App.js (80+ routes), Navigation.js (14 menu items), AuthContext.js (21 permissions, 5 roles), all module components*
