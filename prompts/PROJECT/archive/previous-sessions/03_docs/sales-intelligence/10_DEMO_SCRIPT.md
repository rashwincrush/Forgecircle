# Demo Script

## Demo Story for Indian Institutions

**Narrative Arc:** Institution-owned network → Student discovery → Alumni profile → Jobs → Mentorship → Events → Groups → Messaging → Admin governance → Analytics → Branding → Implementation

**Golden Rule:** Every screen must answer: "What is the buyer value?" and "What is the proof in the repo?"

---

## 5-Minute Quick Demo

**Audience:** Registrar, Management, busy decision-makers
**Goal:** Show the platform exists, works, and is governable.

### Minute 1: Login and Dashboard
- **Screen:** Login page → Student dashboard
- **What to say:** "Your student, Priya, logs in. She sees her dashboard with jobs, events, and mentorship suggestions."
- **Buyer value:** Students get a personalized hub.
- **Proof path:** `routes_inventory.md:35`, `README.md:26-33` (auth proven)
- **Possible question:** "Is this mobile-friendly?" → **Safe answer:** "Yes. Built with responsive React. Tested on mobile Chrome."

### Minute 2: Directory and Mentorship
- **Screen:** Directory search → Mentor profile → Request mentorship
- **What to say:** "She searches for alumni in Computer Science. Finds an alumnus at her target company. Sends a mentorship request."
- **Buyer value:** Structured mentor discovery. No cold LinkedIn messages.
- **Proof path:** `routes_inventory.md:44-49`, `STAGE1_FEATURE_INVENTORY.md:122-139`
- **Possible question:** "How does the mentor know to respond?" → **Safe answer:** "The mentor gets an in-app notification. They accept or decline in their own dashboard."

### Minute 3: Jobs and Application
- **Screen:** Jobs list → Job detail → Apply with resume
- **What to say:** "She also sees a job posted by an alumni employer. She applies with her resume upload. She can track the status."
- **Buyer value:** Structured placement pipeline.
- **Proof path:** `routes_inventory.md:51-74`, `README.md:34-40`
- **Possible question:** "Can employers manage applications?" → **Safe answer:** "Yes. Employer dashboard shows all applicants, allows status updates, and offer letter upload."

### Minute 4: Admin Governance
- **Screen:** Switch to admin window → Approval queue → Activity log
- **What to say:** "Your admin sees the approval queue: pending users, pending jobs, pending mentors. Every action is logged with timestamp and admin name."
- **Buyer value:** Full governance. No shadow IT.
- **Proof path:** `routes_inventory.md:130-148`, `README.md:65-70`
- **Possible question:** "Can we export this data?" → **Safe answer:** "Yes. CSV import and export are built in. Activity logs are exportable."

### Minute 5: Close
- **Screen:** Admin dashboard overview
- **What to say:** "This is not a directory. It is a working alumni ecosystem that your institution owns and governs. What questions do you have?"
- **Buyer value:** Recap of ownership and governance.
- **Proof path:** Full repo evidence.
- **Possible question:** "How long to implement?" → **Safe answer:** "Pilot in 2-4 weeks. Core platform is ready. Data import and onboarding take the most time."

---

## 15-Minute Standard Demo

**Audience:** Director of Alumni Relations, Placement Officer, Dean
**Goal:** Show each module with buyer value and safe proof.

### Section 1: Institution-Owned Network (2 min)
- **Screen:** Landing page → Login → Role selection
- **What to say:** "ForgeCircle is your institution's own network. Not LinkedIn. Not WhatsApp. Every user goes through admin approval. Your data. Your governance."
- **Buyer value:** Ownership, control, brand protection.
- **Proof path:** Approval workflow in auth. `README.md:26-33`.
- **Question:** "Where is the data hosted?" → **Safe answer:** "PostgreSQL database on Supabase. Institution admin controls access. Data can be exported anytime."

### Section 2: Student Discovery (2 min)
- **Screen:** Student dashboard → Directory search → Filter by batch/department/company
- **What to say:** "Priya, a final-year student, searches for Computer Science alumni in Chennai. She finds 12 profiles. She views one. Contact info unlocks only after a mutual connection."
- **Buyer value:** Students find mentors safely. Privacy is controlled.
- **Proof path:** `routes_inventory.md:44-49`, directory views.
- **Question:** "Can students message anyone?" → **Safe answer:** "Direct messages require a connection first. Group messages are within groups they belong to."

### Section 3: Alumni Profile (1 min)
- **Screen:** Alumni profile view → Connection request
- **What to say:** "Alumni control what is public: name, photo, company, skills. Private contact info unlocks only after connection."
- **Buyer value:** Alumni privacy respected. Institution controls verification.
- **Proof path:** Profile settings, privacy controls.
- **Question:** "Can alumni hide their profile?" → **Safe answer:** "Privacy settings allow alumni to control visibility. Admin can override in exceptional cases."

### Section 4: Jobs or Career Opportunities (3 min)
- **Screen:** Jobs list → Job detail (employer view) → Post job → Admin approval → Student application → Employer management → Offer letter upload
- **What to say:** "An alumni employer posts a job. The placement officer approves it. Priya applies. The employer sees her application, updates status, and uploads an offer letter. Your TPO sees the full pipeline."
- **Buyer value:** End-to-end placement tracking. No lost opportunities.
- **Proof path:** `routes_inventory.md:51-74`.
- **Question:** "Can students accept offer letters?" → **Safe answer:** "Employers can upload offer letters. The candidate view/accept UI is in development. We expect it soon."
- **Time allocation:** 3 minutes

### Section 5: Mentorship Workflow (3 min)
- **Screen:** Mentorship hub → Find mentors → Mentor profile → Send request → Mentor accepts → Relationship chat
- **What to say:** "Priya finds a mentor. She sends a structured request. The mentor gets a notification. They accept. A dedicated chat channel opens. Admin approved the mentor registration earlier."
- **Buyer value:** Structured mentorship. No ad-hoc messaging.
- **Proof path:** `routes_inventory.md:101-117`, `README.md:42-47`.
- **Question:** "Can they schedule video calls?" → **Safe answer:** "The UI for session scheduling exists. It requires Google Calendar API configuration. We can guide you through that if needed."
- **Time allocation:** 3 minutes

### Section 6: Events/Community Engagement (2 min)
- **Screen:** Events list → Event detail → RSVP → My registrations → Event feedback
- **What to say:** "The alumni cell creates a Chennai chapter meet. Alumni RSVP with one click. Capacity is enforced. Attendance is tracked. Feedback is collected after the event."
- **Buyer value:** No more Excel or Google Forms. Real-time tracking.
- **Proof path:** `routes_inventory.md:75-89`, `README.md:48-53`.
- **Question:** "Do alumni get email reminders?" → **Safe answer:** "In-app notifications are live. Email reminders activate when you configure an email provider like SendGrid."
- **Time allocation:** 2 minutes

### Section 7: Groups (1 min)
- **Screen:** Groups list → Group detail → Post and comment → Pinned document
- **What to say:** "Batch groups, department groups, chapter groups. Public or private. Posts, comments, and pinned documents stay forever. New members see history."
- **Buyer value:** Persistent community. No lost WhatsApp history.
- **Proof path:** `routes_inventory.md:90-99`, `README.md:54-59`.
- **Question:** "Can anyone create a group?" → **Safe answer:** "Alumni and students can create groups. Admin can approve, archive, or delete any group."
- **Time allocation:** 1 minute

### Section 8: Messaging (1 min)
- **Screen:** Messages → Conversation list → Chat window → File attachment
- **What to say:** "Alumni and students message inside the platform. File attachments use private storage. Every conversation is auditable."
- **Buyer value:** No personal phone numbers shared. Safe environment.
- **Proof path:** `routes_inventory.md:118-123`, `README.md:60-64`.
- **Question:** "Is it encrypted?" → **Safe answer:** "Attachments use private storage with signed URLs. Messages are protected by Row-Level Security. We do not claim end-to-end encryption."
- **Time allocation:** 1 minute

### Section 9: Admin Governance (2 min)
- **Screen:** Admin dashboard → User approval queue → Activity logs → CSV export
- **What to say:** "Your Registrar sees everything: who joined, who approved them, what jobs were posted, what events happened. Exportable for NAAC."
- **Buyer value:** Full visibility. Accreditation support.
- **Proof path:** `routes_inventory.md:130-148`, `README.md:65-70`.
- **Question:** "Can we see real-time analytics?" → **Safe answer:** "Backend analytics RPCs exist. The dashboard displays data. Some metrics are being refined from mock to real data. We are transparent about this."
- **Time allocation:** 2 minutes

### Section 10: Close and Next Steps (1 min)
- **What to say:** "This is a working alumni ecosystem — not a directory. Which of these workflows would make the biggest difference for your institution?"
- **CTA:** Schedule pilot scope discussion.

---

## 30-Minute Deep Demo

**Audience:** Full buying committee (Registrar, Dean, Placement Officer, IT Admin, IQAC Coordinator)
**Goal:** Deep module walkthrough with role switching and technical Q&A.

**Structure:**
1. **Introduction and context (3 min)** — Same as 15-minute opener
2. **Student journey (5 min)** — Dashboard, directory, jobs, mentorship, events, groups
3. **Alumni journey (5 min)** — Profile, mentorship requests received, job posting, group creation, event RSVP
4. **Employer journey (5 min)** — Registration, company profile, job posting, application management, offer letter upload
5. **Admin governance deep dive (7 min)** — User approvals, content moderation, activity logs, CSV import/export, data verification, email templates, analytics dashboard (explain real vs mock data honestly)
6. **Technical architecture (3 min)** — React + PostgreSQL, RLS, private storage, E2E tests
7. **Implementation path (2 min)** — Pilot approach, data import, onboarding

**Additional screens for deep demo:**
- **Security settings:** Password reset, security questions, data export request
- **Notification preferences:** Toggle job alerts, event invites, mentorship requests
- **Email template management:** Admin creates and edits templates (backend complete, UI present)
- **Data verification dashboard:** Admin validates and cleans data

---

## Demo Safety Checklist

Before every demo, verify:
- [ ] Groq API key configured? → If yes, show AI features. If no, skip them.
- [ ] SendGrid/SMTP configured? → If yes, mention email notifications. If no, say "in-app notifications live; email requires configuration."
- [ ] Google Calendar configured? → If yes, show scheduling. If no, say "scheduling UI ready; calendar integration requires setup."
- [ ] Analytics dashboard showing real or mock data? → Be honest: "Backend RPCs exist; dashboard is being refined."
- [ ] Offer letter candidate view accessible? → If UI incomplete, say "employer upload works; candidate view is in development."

---

## Safe Answers to Common Demo Questions

**Q: Is this AI-powered?**
> "AI-assisted features are built in and activate when a Groq API key is configured. They are optional. The core platform works completely without them."

**Q: Can we white-label this with our branding?**
> "The platform currently uses ForgeCircle branding. Custom branding would require a technical scoping discussion."

**Q: How many users can it handle?**
> "Built on PostgreSQL and Supabase, which scale to millions of users. Your institution size is well within standard limits."

**Q: What happens if an alumnus wants to delete their data?**
> "Users can request data export from their security settings. Full deletion workflow is on the roadmap. Admin can deactivate accounts immediately."

**Q: Can we integrate with our existing LMS?**
> "Direct LMS integration requires API scoping. The platform is web-native and can be accessed via subdomain or link from your existing portal."

**Q: Is there a mobile app?**
> "The platform is a responsive web application. It works on mobile browsers. A native mobile app is not currently in the codebase."

**Q: Can parents access this?**
> "No parent role exists in the current platform. Access is scoped to student, alumni, employer, admin, and super_admin."
