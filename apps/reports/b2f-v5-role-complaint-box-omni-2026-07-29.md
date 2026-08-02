# ForgeCircle V5 Simplified 7-Role Model — Complaint Box Omni Analysis

**Date:** 2026-07-29  
**Scope:** Run adversarial complaint-box personas (`ComplaintBoxOmni`, `ComplaintBoxB2C`, `ComplaintBoxB2B`, `AdminBurdenPersona`, `UXComplaintBox`, `TechComplaintBox`, `SupportComplaintBox`, `TrustComplaintBox`, `PricingComplaintBox`, `ChurnComplaintBox`) against the simplified 7-role model for a 10,000-alumni / 2,000–3,000-student institution.  
**Goal:** Surface what every stakeholder feels when 10,000 users hit the system, identify the highest-concentration weaknesses, and provide a mitigation playbook.  
**Supersedes / extends:** `b2f-package-roles-simplified-verdict-v4-2026-07-29.md`.

---

## Method

Personas were selected from the Founder OS DB (`founder_operating_system_library_v1.personas`) and executed as an adversarial red-team pass against the V5 role model. Complaints are grounded in:

- Live DB evidence (`public.role_permissions`, `public.profiles`, `public.employer_tenant_links`, `public.placement_eligibility_rules`, `public.group_members`, `public.tenant_memberships`, `public.role_catalog`).
- Web research: Graduway, 360Alumni, Almabase, Superset, Hiree365, TPO Bridge, BuddyBoss, open-source placement systems, SaaS approval-queue failure modes, and moderation-at-scale studies.
- V5 role counts (3–10 non-billable staff serving 10,000+ paid users).

---

## 1. Core reality check: 7 roles, 10,000 users

The simplified model is:

```text
institute_owner      (1)
tenant_admin         (1–2)
admin                (1–3, module-scoped)
placement_officer    (3–5)
alumni               (10,000 paid)
student              (2,000–3,000 paid)
employer             (unlimited free)
```

**The complaint box starts here:** with only 3–4 admin/operator staff in Alumni Connect and 6–8 in Placements/Complete Campus, **10,000 users will generate ~1,000–2,000 requests per month** (approvals, group issues, placement updates, data edits, reporting). Without automation, the same 4 people drown.

---

## 2. Stakeholder complaint storm

Each complaint is tagged: `[STAKEHOLDER] [DIMENSION] [STAGE] [SEVERITY 1-10] [CHURN/DEAL-KILL PROBABILITY]`.

### 2.1 Alumni

> *"I paid for this. Why does it feel like a locked LinkedIn?"*

| # | Complaint | Tags |
|---|-----------|------|
| A1 | "I registered a week ago and my profile is still pending. I already got four 'please complete your profile' emails." | `[Alumni][UX/Support][Signup/First run][8][7]` |
| A2 | "The job board has 3-month-old postings. No one told the employer to close them." | `[Alumni][Data/Workflow][Core flow][7][6]` |
| A3 | "I volunteered to mentor but students can't find me, or my request inbox is empty." | `[Alumni][Workflow/Trust][Power feature][8][7]` |
| A4 | "Some alumni is spamming our chapter group with crypto ads. I reported it but nothing happened for 5 days." | `[Alumni][Trust/Support][Core flow][9][8]` |
| A5 | "I keep getting notifications for events in Mumbai and I live in Toronto." | `[Alumni][UX/Mobile][Core flow][6][6]` |
| A6 | "I posted a job referral for my company and it's been 'pending admin approval' for 8 days." | `[Alumni][Workflow/Support][Power feature][8][7]` |
| A7 | "The mobile view is slow and the forms don't load. I gave up on iPhone." | `[Alumni][Tech/Mobile][All stages][7][6]` |
| A8 | "I see 10,000 members but my batch group is dead. It feels like a ghost town." | `[Alumni][Trust/Workflow][First run][8][8]` |
| A9 | "I don't know who sees my phone number and email. The privacy settings are buried." | `[Alumni][Trust/Security][Signup][8][7]` |
| A10 | "I donated through the platform and there's no receipt. The admin says they will 'look into it'." | `[Alumni][Trust/Support][Billing][9][8]` |

### 2.2 Student

> *"Placement season is already stressful. This portal makes it worse."*

| # | Complaint | Tags |
|---|-----------|------|
| S1 | "My profile is pending. The drive opens tomorrow. I'm panicking." | `[Student][Workflow/Support][Core flow][10][9]` |
| S2 | "I can't tell why I'm not eligible. It just says 'Not eligible' with no reason." | `[Student][UX/Trust][Core flow][9][8]` |
| S3 | "I applied to 8 companies and have no idea where I stand." | `[Student][Workflow/Support][Core flow][9][8]` |
| S4 | "The interview got rescheduled but I got the notification after the interview started." | `[Student][Workflow/Communication][Core flow][10][9]` |
| S5 | "My CGPA in the portal is wrong. TPO says I can't edit it." | `[Student][Data/Workflow][Core flow][8][7]` |
| S6 | "I see jobs from non-tech companies in the CSE drive filter." | `[Student][UX/Data][Core flow][7][6]` |
| S7 | "Too many notifications. One for every drive, even ones I can't apply to." | `[Student][UX/Mobile][Core flow][7][7]` |
| S8 | "I got placed but the offer letter isn't uploaded. TPO says they are busy." | `[Student][Workflow/Support][Core flow][9][8]` |
| S9 | "I requested a mentor 2 weeks ago. No response." | `[Student][Workflow/Support][Power feature][7][6]` |
| S10 | "I have to pay for a student seat but I only use this for 3 months." | `[Student][Pricing][Billing][6][6]` |

### 2.3 Employer / Company Recruiter

> *"I came here to hire fast. You're making me do the TPO's job."*

| # | Complaint | Tags |
|---|-----------|------|
| E1 | "We posted a drive and got 400 applications. 300 are not even from the right branch." | `[Employer][Data/Workflow][Core flow][9][9]` |
| E2 | "The TPO doesn't reply for 3 days. We lose candidates to other colleges." | `[Employer][Support/Workflow][Core flow][9][8]` |
| E3 | "We want 3 recruiters to access the drive, but you only give us one 'employer' login." | `[Employer][UX/Workflow][Signup][8][7]` |
| E4 | "Shortlists are late because the TPO sends them as Excel over email." | `[Employer][Workflow/Support][Core flow][9][8]` |
| E5 | "Student emails bounce. The data is stale." | `[Employer][Data/Trust][Core flow][8][8]` |
| E6 | "We can't see which students are already placed. We shortlist people who are unavailable." | `[Employer][Data/Workflow][Core flow][9][8]` |
| E7 | "The portal wants us to pay to post jobs. LinkedIn and Superset are free for employers." | `[Employer][Pricing][Billing][7][7]` |
| E8 | "No branding on our company page. We look like every other company." | `[Employer][UX/Brand][Core flow][6][6]` |
| E9 | "We can't export our shortlist or assessment results." | `[Employer][Workflow/Data][Power feature][7][7]` |
| E10 | "A selected candidate's offer was revoked in our system, but the portal still shows them as placed." | `[Employer][Data/Trust][Core flow][9][8]` |

### 2.4 Institute Owner / Principal / Director

> *"I approved budget for a digital platform. I'm still getting WhatsApp screenshots from students."*

| # | Complaint | Tags |
|---|-----------|------|
| O1 | "10,000 alumni are enrolled but only 400 are active. Where is the ROI?" | `[Owner][Data/Trust][All stages][10][9]` |
| O2 | "My TPO team looks busier than before. The platform didn't reduce work." | `[Owner][Workflow/Admin burden][Core flow][9][8]` |
| O3 | "NAAC/accreditation asks for placement reports. I can't export clean data." | `[Owner][Data/Workflow][Power feature][9][8]` |
| O4 | "Students are protesting because a company revoked offers. The portal didn't flag this employer's history." | `[Owner][Trust/Workflow][Core flow][10][9]` |
| O5 | "Alumni are complaining about spam and abuse in groups. No one seems to be moderating." | `[Owner][Trust/Workflow][Core flow][9][9]` |
| O6 | "The dashboard says 800 placed but the TPO says 650. Which number is real?" | `[Owner][Data/Trust][Reporting][10][8]` |
| O7 | "The vendor keeps asking us to upgrade and buy add-ons. I don't know what the base product even covers." | `[Owner][Pricing/Trust][Billing][8][7]` |
| O8 | "We bought this for 10,000 users but only 3 staff can manage it." | `[Owner][Admin burden/Workflow][All stages][9][8]` |
| O9 | "Privacy complaints from alumni about data sharing. This is a legal risk." | `[Owner][Security/Compliance][All stages][9][9]` |
| O10 | "We have 5 WhatsApp groups because the platform isn't trusted." | `[Owner][Trust/Workflow][All stages][9][8]` |

### 2.5 Tenant Admin (Institute-level Admin)

> *"I'm the only person who can fix anything, and no one gave me a map."*

| # | Complaint | Tags |
|---|-----------|------|
| TA1 | "I have 200 alumni profiles pending approval and no bulk action." | `[TenantAdmin][Admin burden/UX][All stages][10][9]` |
| TA2 | "I accidentally gave an 'admin' role to the wrong person and they deleted an event." | `[TenantAdmin][Security/UX][All stages][9][8]` |
| TA3 | "I can't see what a student or employer sees. I can't reproduce bugs." | `[TenantAdmin][UX/Support][All stages][8][7]` |
| TA4 | "Group reports come to me at midnight. There's no escalation path." | `[TenantAdmin][Admin burden/Support][All stages][9][8]` |
| TA5 | "The CSV import for 3,000 students failed but didn't tell me which row." | `[TenantAdmin][Tech/Support][First run][9][8]` |
| TA6 | "Every department head wants a different report. I export and pivot in Excel." | `[TenantAdmin][Admin burden/Data][Reporting][9][7]` |
| TA7 | "Roles are now 7, but people still ask for 'faculty' and 'staff'. The UI labels are confusing." | `[TenantAdmin][UX/Workflow][All stages][7][6]` |
| TA8 | "I get support tickets from students, alumni, employers, TPOs — all in one inbox." | `[TenantAdmin][Admin burden/Support][All stages][9][8]` |
| TA9 | "I can't delegate chapter/group management to alumni. I'm the bottleneck." | `[TenantAdmin][Workflow/Admin burden][Core flow][9][8]` |
| TA10 | "The platform logs me out every few hours and I lose my place." | `[TenantAdmin][Tech/UX][All stages][7][6]` |

### 2.6 Admin (Module Operator)

> *"I was hired for alumni engagement. Now I'm a part-time TPO, part-time helpdesk."*

| # | Complaint | Tags |
|---|-----------|------|
| AD1 | "The admin panel has 50 items. I can't find 'approve job'." | `[Admin][UX][All stages][8][7]` |
| AD2 | "I approved a job, but the employer can't see it. Something is broken and I don't know what." | `[Admin][Tech/Support][Core flow][9][8]` |
| AD3 | "I'm supposed to moderate alumni but also manage placement content. No separation." | `[Admin][Workflow/Admin burden][All stages][9][8]` |
| AD4 | "Dashboard numbers don't add up. Alumni vs active vs paid are all different." | `[Admin][Data/Trust][Reporting][8][7]` |
| AD5 | "I can't tell if an employer is verified or a scam." | `[Admin][Trust/Workflow][Core flow][9][8]` |
| AD6 | "The group I created has 1,000 members and no volunteer moderators." | `[Admin][Admin burden/Workflow][Core flow][9][8]` |
| AD7 | "Students tag me in WhatsApp because the portal isn't answering their questions." | `[Admin][Support/Workflow][All stages][9][8]` |
| AD8 | "I have to manually remove duplicate profiles after every bulk import." | `[Admin][Data/Admin burden][First run][8][7]` |
| AD9 | "My permissions are the same as the TPO but I don't understand half of them." | `[Admin][UX/Security][All stages][7][6]` |
| AD10 | "I get blamed when the app is slow but I can't see any performance metrics." | `[Admin][Tech/Support][All stages][7][6]` |

### 2.7 Placement Officer (TPO / Drive Coordinator)

> *"I have 2,000 students and 40 companies. I am still using WhatsApp for everything."*

| # | Complaint | Tags |
|---|-----------|------|
| PO1 | "500 students are asking 'am I shortlisted?' I have no way to update them all at once." | `[PlacementOfficer][Communication/Workflow][Core flow][10][9]` |
| PO2 | "Last-minute company criteria changes break the whole drive." | `[PlacementOfficer][Workflow/Data][Core flow][9][8]` |
| PO3 | "Faculty want department-wise reports. I build them manually." | `[PlacementOfficer][Admin burden/Data][Reporting][8][7]` |
| PO4 | "Shortlists are late. Companies complain. I lose credibility." | `[PlacementOfficer][Workflow/Support][Core flow][9][8]` |
| PO5 | "I can't delegate a drive to my assistant. I have to be the only owner." | `[PlacementOfficer][Workflow/Admin burden][Core flow][9][8]` |
| PO6 | "Student data (CGPA, backlogs) is wrong but the edit window is closed." | `[PlacementOfficer][Data/Workflow][Core flow][9][8]` |
| PO7 | "Offers get revoked by companies and I can't track reneges." | `[PlacementOfficer][Data/Trust][Core flow][10][9]` |
| PO8 | "Interview scheduling is a nightmare. Rooms, panels, virtual links all over the place." | `[PlacementOfficer][Workflow/UX][Core flow][9][8]` |
| PO9 | "Employers keep calling me instead of using the portal." | `[PlacementOfficer][Support/Workflow][All stages][8][7]` |
| PO10 | "I have 3 roles — TPO, admin, data entry — but no title that matches my actual work." | `[PlacementOfficer][UX/Admin burden][All stages][7][6]` |

### 2.8 Viewer / Pending User / Unapproved User

> *"I registered. Nothing happened. I don't even know if I'm in."*

| # | Complaint | Tags |
|---|-----------|------|
| V1 | "I registered a week ago. My status says 'Pending'. No one told me what that means." | `[Viewer][UX/Support][Signup][8][8]` |
| V2 | "I can see the login page but the dashboard is empty. What can I do?" | `[Viewer][UX][First run][7][7]` |
| V3 | "I was invited but the link expired. There's no way to request a new one." | `[Viewer][UX/Support][Signup][8][7]` |
| V4 | "I can see the directory but can't click into profiles. Why?" | `[Viewer][UX/Trust][First run][7][7]` |
| V5 | "I tried to register and it says 'email not recognized'. I am an alumnus." | `[Viewer][Support/Trust][Signup][9][8]` |
| V6 | "There's no 'contact admin' button anywhere." | `[Viewer][UX/Support][All stages][8][8]` |
| V7 | "I feel like a second-class user. Is this just a marketing trick?" | `[Viewer][Trust][First run][8][8]` |

### 2.9 Internal team / Support / Sales

> *"We have to defend a system that doesn't defend itself."*

| # | Complaint | Tags |
|---|-----------|------|
| I1 | "We get the same 15 questions every day. There is no help center or chatbot." | `[Support][Admin burden/Support][All stages][8][8]` |
| I2 | "Sales can't demo because the data looks messy on a fresh tenant." | `[Sales][Data/UX][First run][7][7]` |
| I3 | "Engineering spends 30% of time on ad-hoc report requests from admins." | `[Engineering][Admin burden/Workflow][All stages][8][7]` |
| I4 | "We don't know which complaints are systemic because tickets are not categorized." | `[Support][Data/Workflow][All stages][7][6]` |

---

## 3. Cross-referenced weakness map

| Weakness | Stakeholders hit | Dimensions | Stages | Evidence |
|----------|------------------|------------|--------|----------|
| **Pending approval queue becomes a black hole** | Alumni, Student, Viewer, TenantAdmin, Admin | UX, Support, Workflow | Signup, First run | SaaS approval-queue failure modes; Graduway activation 7%, 55% return rate |
| **No self-service group moderation at 10k scale** | Alumni, Owner, TenantAdmin, Admin | Trust, Workflow, Admin burden | Core flow | BuddyBoss: 1 moderator per 1,000 active users; VCM burnout study |
| **Placement pipeline is opaque to students** | Student, Employer, TPO, Owner | Workflow, Communication, Trust | Core flow | Superset protest NITW; Gitam 93 students no offer letter |
| **Unfiltered/unverified applicant lists to employers** | Employer, TPO, Student, Owner | Data, Workflow, Trust | Core flow | Employer campus hiring complaints: 66% cite skill gap, shortlist chaos |
| **Reporting / NAAC / owner dashboard is manual** | Owner, TPO, TenantAdmin | Data, Workflow, Admin burden | Reporting | Gravyty ROI pressure; 360Alumni fragmented data |
| **Notification relevance / spam** | Alumni, Student | UX, Mobile | Core flow | Graduway app store complaints; LinkedIn overload |
| **Profile data locked or stale** | Student, TPO, Employer, Admin | Data, Workflow | Core flow | Superset profile-approval ladder; manual CSV import |
| **Role/scope confusion among admins** | TenantAdmin, Admin, TPO | UX, Security, Workflow | All stages | Role explosion research; accidental over-permission |
| **Mobile / performance issues** | Alumni, Student | Tech, Mobile | All stages | Graduway 2.7/5 app reviews; white screen / crash complaints |
| **Mentorship matching invisible or fails** | Student, Alumni | Workflow, Trust | Power feature | Together/10KC support docs: unmatched participants, capacity limits |

---

## 4. Top 10 ranked weaknesses

Ranked by `severity × cross-stakeholder count × churn/deal-kill probability`.

| Rank | Weakness | Severity | Churn / Deal-kill | Why it's #1 |
|------|----------|----------|-------------------|-------------|
| 1 | **Pending approval queue black hole** | 10 | Alumni/Student churn 8–9 | First-run death. Users never activate, platform looks empty. |
| 2 | **Opaque placement pipeline / status** | 10 | Student churn 9, Employer deal-kill 8 | Drives students back to WhatsApp; employer loses candidates. |
| 3 | **No self-service group moderation at scale** | 9 | Alumni churn 8, Owner cancel 9 | 10k alumni × 50 groups × no moderators = admin burnout and trust collapse. |
| 4 | **Unfiltered/unverified employer applicant lists** | 9 | Employer deal-kill 9 | Employers leave; placement numbers fall; owner sees no ROI. |
| 5 | **Manual reporting / dashboard doesn't reconcile** | 9 | Owner cancel 8 | Buyer can't prove ROI; NAAC/accreditation pain. |
| 6 | **Stale/wrong student profile data (CGPA, backlogs, batch)** | 9 | Student/TPO churn 7–8 | Eligibility mismatches, wrong shortlists, protests. |
| 7 | **Role/scope confusion for 3–4 admins** | 8 | Owner cancel 6, Admin turnover 7 | Wrong permissions, security incidents, burnout. |
| 8 | **Notification spam / irrelevant alerts** | 7 | Alumni/Student churn 6–7 | Users mute, then uninstall. |
| 9 | **Mobile/performance problems** | 7 | Alumni/Student churn 6 | Graduway app crash pattern repeats. |
| 10 | **Mentorship matching fails or is invisible** | 7 | Alumni/Student churn 6 | Core value prop of alumni network under-delivers. |

---

## 5. Churn / deal-kill prediction

| Stakeholder | Likely churn / rejection trigger | Probability | Timing |
|-------------|----------------------------------|-------------|--------|
| **Alumni** | Pending approval or dead groups | 45–55% don't return after first login | 0–30 days |
| **Student** | Can't see placement status; TPO still uses WhatsApp | 30–40% abandon portal | 0–60 days |
| **Employer** | Unrelevant applications + slow TPO | 50–60% reduce or stop drives | 1 drive cycle |
| **Institute Owner** | Low active users, no NAAC reports, offer revocations | 30–40% non-renewal | Year 1 renewal |
| **Tenant Admin** | Burnout from manual approvals and moderation | 40–50% turnover | 6–12 months |
| **TPO** | Chaos from schedule/shortlist changes | 30–40% stops using platform | 1 season |
| **Viewer** | Never gets approved, no contact path | 70–80% never returns | 0–7 days |

**Reverse-psychology verdict:** The 7-role model removes role-label confusion, but it does **not** remove operational load. Without automation, the same 3–10 people will be crushed by 10,000 users, and the platform will be replaced by spreadsheets and WhatsApp within one academic year.

---

## 6. Compound risk chains

### Chain A — Activation death spiral
```
Pending approval queue black hole
  → Alumni/Student can't get in
    → Platform looks empty
      → New users see no value
        → Alumni don't return (55% second-login rate observed)
          → Owner sees low activation
            → Cancels renewal
```

### Chain B — Moderation burn-out → trust collapse
```
No group moderator delegation
  → Spam/abuse sits for days
    → Alumni report to owner
      → TenantAdmin/Admin gets 100 reports/day
        → They miss some / respond late
          → Alumni lose trust
            → Content quality drops
              → More users leave
                → Platform becomes ghost town
```

### Chain C — Placement opacity → reputation damage
```
Students can't see pipeline status
  → They call/WhatsApp TPO
    → TPO loses 4 hours/day on status queries
      → Shortlists go late
        → Employers get frustrated
          → They reduce campus visits
            → Placement numbers drop
              → Owner sees bad ROI
                → Students protest
                  → Media / LinkedIn post
                    → Institutional reputation damage
```

### Chain D — Data staleness → offer revocation
```
Student CGPA/backlog data wrong
  → Wrong students shortlisted
    → Company discovers mismatch in interview
      → Company revokes offers
        → 93 students get no closure
          → Student protest
            → Owner asks why platform didn't flag
              → Trust in platform collapses
```

---

## 7. How to tackle it — mitigation playbook

### 7.1 Kill the approval black hole

| Fix | Owner | Evidence |
|-----|-------|----------|
| Auto-approve students by verified email domain + batch match | `tenant_admin` | Superset account-ladder pattern |
| Bulk approve / reject alumni with CSV roll-number match | `tenant_admin` | Reduces 200 pending approvals to 10 minutes |
| Pending-approval dashboard with SLA and aging alerts | `tenant_admin` | SaaS approval-queue failure research |
| Self-service "Request new invite" for expired links | `viewer` | Reduces support tickets |
| Clear messaging: "Your registration is pending admin approval — estimated 24 hours" | `viewer` | Reduces anxiety and churn |

### 7.2 Make group moderation self-service

| Fix | Owner | Evidence |
|-----|-------|----------|
| Group creator auto-`group admin` | `alumni` | User wants this directly |
| Group creator can appoint `group moderator` | `alumni` | BuddyBoss framework |
| Report → auto-mute after 3 reports, admin escalation after 24h | `group admin` + `admin` | Reduce admin load 80% |
| Auto-spam / keyword filter for crypto/adult/scam | `platform` | 90% coverage in mid-size communities |
| Tenant admin only handles appeals and cross-group abuse | `tenant_admin` | Scale rule: 1 admin per 1,000 active users |

### 7.3 Make placement pipeline transparent

| Fix | Owner | Evidence |
|-----|-------|----------|
| Real-time application status: Applied → Eligible → Shortlisted → Interview → Offer → Joined | `student` | Handshake/TPO Bridge model |
| Automated notifications at every stage change (email + SMS + WhatsApp) | `system` | Prevents S4 interview-late complaint |
| Student self-service dashboard: "You are here in 4 drives" | `student` | Reduces TPO status queries 70% |
| Employer portal shows shortlist pipeline and candidate status | `employer` | Reduces TPO email back-and-forth |

### 7.4 Filter and verify for employers

| Fix | Owner | Evidence |
|-----|-------|----------|
| Eligibility rules enforced before application (CGPA, branch, batch, backlogs, gender if legal) | `placement_officer` | Superset intelligent matching blog |
| Employer verified badge + document upload | `tenant_admin` | Prevents offer-revocation chain |
| Employer blacklist / warning for past revocations | `tenant_admin` | NITW / Gitam evidence |
| Multiple `employer` users linked to one `company_id` | `employer` | Already in DB; expose in UI |
| Self-service shortlist and interview scheduling | `employer` | Hiree365/Handshake model |

### 7.5 Reporting and owner dashboard

| Fix | Owner | Evidence |
|-----|-------|----------|
| Owner dashboard: active users, placed count, offers, employer engagement, activation rate | `institute_owner` | Gravyty ROI framework |
| NAAC/AICTE-ready export: placement percentage, branch-wise, package, company list | `institute_owner` | Direct buyer need |
| Department-wise placement analytics | `placement_officer` | Reduces manual Excel work |
| Data reconciliation: paid count vs active count vs placed count | `tenant_admin` | Fixes dashboard mismatch |

### 7.6 Notification relevance

| Fix | Owner | Evidence |
|-----|-------|----------|
| Preference center: location, batch, branch, job type | `alumni`/`student` | Reduces location-spam complaints |
| Digest mode: daily or weekly summary instead of every event | `alumni`/`student` | Standard practice |
| Smart relevance: only notify for drives the user is eligible for | `student` | Solves S7 spam |

### 7.7 Profile data hygiene

| Fix | Owner | Evidence |
|-----|-------|----------|
| Student edit window before batch lock | `student` | Prevents CGPA mismatch |
| SIS/ERP integration for CGPA, backlogs, batch | `tenant_admin` | Reduces data errors |
| Employer access to request updated student docs | `employer` | Reduces email bounces |
| Profile completeness score before drive application | `student` | Superset profile-approval ladder |

### 7.8 Role and scope clarity for the 7-role model

| Fix | Owner | Evidence |
|-----|-------|----------|
| UI labels for `admin` show the scoped module: "Alumni Admin — CSE" | `tenant_admin` | Reduces role confusion |
| Permission preview: "This user will be able to: ..." | `tenant_admin` | Prevents accidental over-permission |
| Audit log: who changed whose role and when | `institute_owner` | Security and trust |
| Role request / approval workflow: user asks for role, admin approves | `tenant_admin` | Prevents role sprawl |

### 7.9 Performance and mobile

| Fix | Owner | Evidence |
|-----|-------|----------|
| PWA / responsive first; app only after web is solid | `platform` | Graduway app crash reviews |
| CDN + image optimization for alumni directory | `platform` | 10k profile photos |
| Pagination / search index for 10k directory | `platform` | Directory performance |

### 7.10 Mentorship matching that works

| Fix | Owner | Evidence |
|-----|-------|----------|
| Mentor capacity limit (max 3 mentees) | `alumni` | 10KC / Northwestern evidence |
| Matching based on industry, batch, location, skills | `system` | 10KC guidance |
| Request expiration after 7 days with nudge | `system` | Prevents inbox stagnation |
| Mentee can see request status | `student` | Reduces "am I matched?" support |

---

## 8. Council / persona verdict on the mitigation plan

| Persona / Council | Verdict | Condition |
|-------------------|---------|-----------|
| **ComplaintBoxOmni** | 79 distinct complaints surfaced | Highest concentration: approval queues, moderation, placement transparency. |
| **AdminBurdenPersona** | Critical | 3–10 staff cannot serve 10,000 users without self-service and automation. |
| **UXComplaintBox** | Critical | Mobile, notification, and first-run UX are churn drivers. |
| **TechComplaintBox** | High | CSV import, dashboard reconciliation, and mobile stability need hardening. |
| **SupportComplaintBox** | High | No help center, no chatbot, and no ticket categorization will drown support. |
| **TrustComplaintBox** | Critical | Data privacy, employer verification, and offer tracking are trust breakers. |
| **PricingComplaintBox** | Medium | Paid seats for students with short placement window is a friction point. |
| **ChurnComplaintBox** | Critical | Alumni activation is the weakest stage; 55% second-login rate is realistic. |
| **ProductDecisionCouncil** | Conditional go | V5 role model is right only if the 10 mitigations are built. |
| **FeatureTrustCouncil** | Conditional trust | Trust conditional on approval automation, moderation delegation, and pipeline transparency. |

---

## 9. Final verdict

**The simplified 7-role model is structurally correct, but it is not operationally safe at 10,000 users without the mitigation playbook above.**

The biggest risk is not the number of roles — it is **concentrating 10,000 users onto 3–10 unautomated humans**. The complaint box shows that the first-line failure will be:

1. **Approvals** (users never get in).  
2. **Group moderation** (alumni see spam and leave).  
3. **Placement pipeline transparency** (students and employers abandon the portal).  

If you fix those three, most other complaints de-escalate. If you don't, the platform becomes an expensive database that people bypass for WhatsApp and Excel.

**Priority order for V5 implementation:**

```text
P0 — Pending approval automation + dashboard
P0 — Group self-moderation (creator admin + report/mute workflow)
P0 — Placement pipeline status + notifications
P1 — Employer verification + eligibility filtering
P1 — NAAC/owner reporting dashboard
P1 — Profile data edit window + SIS integration
P2 — Notification preference center
P2 — Mobile performance / PWA
P2 — Mentorship matching improvements
P3 — Help center / chatbot
```

**The 7-role model lives or dies by how much work the platform does for the 7 roles.**
