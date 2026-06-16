# Feature-to-Buyer Value Matrix

## Buyer Personas (Indian Institutions)

1. Vice Chancellor / Chancellor / Chairman
2. Registrar
3. Dean
4. Director of Alumni Relations
5. Placement Officer / TPO
6. IQAC / NAAC Coordinator
7. Head of Department
8. IT Admin
9. Student Affairs
10. Management / Trustees
11. Alumni Association
12. Employers / Recruiters

---

## Matrix

### 1. Authentication & Approval Workflow

| Attribute | Detail |
|-----------|--------|
| **What it does** | Email/password registration, profile creation, admin approval queue, blocked user enforcement |
| **Who cares** | Registrar, Director of Alumni Relations, IT Admin, Management |
| **Buyer pain solved** | Fake alumni profiles. Unauthorized access. No governance over who joins. |
| **Student benefit** | Trust that directory profiles are real. Safe environment. |
| **Alumni benefit** | Network quality is protected. No spam from fake accounts. |
| **Placement/career benefit** | Employers see verified student profiles only. |
| **Management benefit** | Institutional reputation protected. Liability reduced. |
| **NAAC/IQAC relevance** | Institutional governance, student safety, data integrity (needs validation for specific NAAC criteria mapping) |
| **Institutional reputation** | High — fake profiles damage brand. |
| **Relevance** | Admin efficiency — approval queue reduces manual verification work. |
| **Proof from repo** | `README.md:26-33`, `routes_inventory.md:16-41`, `ROLE_FEATURE_MODULE_PERMISSION_MATRIX.md:42-53` |
| **Recommended sales wording** | "Every profile is admin-approved before accessing the network. Your institution controls its own gates." |
| **Recommended slide** | Shield icon + "Gatekept by Design" |
| **Recommended email subject** | "Who is in your alumni network right now?" |
| **Recommended demo moment** | Show admin approving a pending profile. Show rejected user blocked at login. |
| **Risk/claim caveat** | Do not claim "fraud-proof." Approval reduces risk but does not eliminate it. |

---

### 2. Alumni Directory

| Attribute | Detail |
|-----------|--------|
| **What it does** | Searchable profiles by department, batch, company, location. Connection-based contact unlocking. |
| **Who cares** | Director of Alumni Relations, Placement Officer, Dean, Alumni Association |
| **Buyer pain solved** | Alumni scattered across LinkedIn, WhatsApp, Excel. No unified searchable database. |
| **Student benefit** | Find mentors by industry and city in 30 seconds. |
| **Alumni benefit** | Discoverable by juniors. Control privacy settings. |
| **Placement/career benefit** | Direct access to alumni in target companies for referrals and guidance. |
| **Management benefit** | Institution owns the data. No dependency on LinkedIn. |
| **NAAC/IQAC relevance** | Alumni network strength, student support systems (evidence-supported as a documented feature, not as a NAAC-certified claim) |
| **Institutional reputation** | High — visible alumni success signals institutional quality. |
| **Relevance** | Alumni Association can activate dormant members. |
| **Proof from repo** | `routes_inventory.md:44-49`, `STAGE1_FEATURE_INVENTORY.md:122-139` |
| **Recommended sales wording** | "Your alumni, searchable by batch, department, company, and city. Owned by your institution, not rented from LinkedIn." |
| **Recommended slide** | Search bar + "Find Your Mentor in 30 Seconds" |
| **Recommended email subject** | "Can your students find an alumnus at Google right now?" |
| **Recommended demo moment** | Type "Computer Science 2018" in search. Show profile card. Request connection. |
| **Risk/claim caveat** | Directory size depends on data import. Do not claim specific numbers without evidence. |

---

### 3. Jobs Portal

| Attribute | Detail |
|-----------|--------|
| **What it does** | Job posting (admin-approved), in-app application with resume upload, employer application management, offer letter upload. |
| **Who cares** | Placement Officer, Dean, Management, Employers |
| **Buyer pain solved** | Jobs from alumni employers never reach students. Placement cell manages applications in Excel. |
| **Student benefit** | One place to browse, apply, and track applications. Resume upload per job. |
| **Alumni benefit** | Post jobs directly to their own institution's talent pool. |
| **Placement/career benefit** | Structured pipeline from job post to placement. Application tracking visible to placement cell. |
| **Management benefit** | Placement metrics become trackable. Employer relationships strengthen. |
| **NAAC/IQAC relevance** | Placement records, employer feedback, student career outcomes (medium relevance; depends on NAAC criteria interpretation) |
| **Institutional reputation** | High — placement rates are public signals. |
| **Relevance** | Placement Officer saves hours per week on coordination. |
| **Proof from repo** | `routes_inventory.md:51-74`, `README.md:34-40` |
| **Recommended sales wording** | "Alumni employers post jobs directly. Students apply with one click. Your placement cell tracks every application." |
| **Recommended slide** | Pipeline diagram: Post → Approve → Apply → Track → Offer |
| **Recommended email subject** | "How many alumni job offers never reach your students?" |
| **Recommended demo moment** | Employer posts job → Admin approves → Student applies → Employer manages applications → Uploads offer letter. |
| **Risk/claim caveat** | Offer letter candidate view/accept UI is incomplete. Do not claim "end-to-end offer management" without qualifying. |

---

### 4. Mentorship

| Attribute | Detail |
|-----------|--------|
| **What it does** | Mentor registration (admin-approved), student request, mentor accept/reject, active relationship chat. |
| **Who cares** | Dean, Director of Alumni Relations, Student Affairs, Alumni Association |
| **Buyer pain solved** | Mentorship is ad-hoc. Students send LinkedIn messages with no response. No tracking. |
| **Student benefit** | Structured way to request and receive mentorship from verified alumni. |
| **Alumni benefit** | Controlled commitment. Accept only requests that fit their capacity. |
| **Placement/career benefit** | Mentored students have better career clarity and placement outcomes. |
| **Management benefit** | Mentorship program becomes measurable and reportable. |
| **NAAC/IQAC relevance** | Student support, alumni engagement, career guidance (medium relevance) |
| **Institutional reputation** | Medium — mentorship signals institutional care beyond academics. |
| **Relevance** | Student Affairs can report mentorship participation numbers. |
| **Proof from repo** | `routes_inventory.md:101-117`, `README.md:42-47` |
| **Recommended sales wording** | "Students request mentorship. Alumni mentors accept on their own terms. Every relationship gets a dedicated chat channel." |
| **Recommended slide** | Two cards: Student Request → Mentor Accept → Chat |
| **Recommended email subject** | "Is your mentorship program actually trackable?" |
| **Recommended demo moment** | Student finds mentor → sends request → mentor accepts → relationship chat opens. |
| **Risk/claim caveat** | Google Calendar integration not configured — do not promise video scheduling unless set up. Session history tables exist but have no UI. |

---

### 5. Events

| Attribute | Detail |
|-----------|--------|
| **What it does** | Event creation, RSVP with capacity limits, cancellation notifications, my registrations, feedback. |
| **Who cares** | Director of Alumni Relations, Alumni Association, Student Affairs |
| **Buyer pain solved** | Event coordination via WhatsApp forwards. No attendance tracking. Overflow at popular events. |
| **Student benefit** | One place to discover and RSVP to alumni events. |
| **Alumni benefit** | Easy RSVP. Automated reminders. No need to reply to 20 WhatsApp messages. |
| **Placement/career benefit** | Networking events become trackable and repeatable. |
| **Management benefit** | Real-time attendance numbers. Capacity planning. Feedback collection. |
| **NAAC/IQAC relevance** | Extension activities, alumni participation in institutional events (medium relevance) |
| **Institutional reputation** | Medium — well-run events signal professional administration. |
| **Relevance** | Alumni cell eliminates spreadsheets for event management. |
| **Proof from repo** | `routes_inventory.md:75-89`, `README.md:48-53` |
| **Recommended sales wording** | "Events with capacity limits, one-click RSVP, and real-time attendance tracking. No more WhatsApp chaos." |
| **Recommended slide** | Calendar + "Events That Run Themselves" |
| **Recommended email subject** | "How do you currently track alumni event attendance?" |
| **Recommended demo moment** | Create event → set capacity → RSVP → view attendee list → submit feedback. |
| **Risk/claim caveat** | Email reminders require provider configuration. Do not claim "automated email reminders" unless SendGrid is active. |

---

### 6. Groups

| Attribute | Detail |
|-----------|--------|
| **What it does** | Public/private groups, posts, comments, document upload/pin, membership management. |
| **Who cares** | Director of Alumni Relations, Dean, Alumni Association, Head of Department |
| **Buyer pain solved** | Batch WhatsApp groups lose history when members change numbers. No document persistence. No moderation. |
| **Student benefit** | Batch and department groups with full history and documents. |
| **Alumni benefit** | Persistent community. Documents stay pinned. New members see history. |
| **Placement/career benefit** | Department groups share job opportunities and industry updates. |
| **Management benefit** | Institution-owned communities. Admin can moderate and export member lists. |
| **NAAC/IQAC relevance** | Student/alumni community building (low-to-medium relevance) |
| **Institutional reputation** | Low direct impact; high operational value. |
| **Relevance** | Alumni cell can create chapter groups and manage them centrally. |
| **Proof from repo** | `routes_inventory.md:90-99`, `README.md:54-59` |
| **Recommended sales wording** | "Batch groups, department communities, and regional chapters — with posts, comments, and pinned documents. Owned by your institution." |
| **Recommended slide** | Group cards + "Communities That Last" |
| **Recommended email subject** | "What happens to your batch WhatsApp group when someone changes their number?" |
| **Recommended demo moment** | Create a group → post a message → upload a document → invite a member → admin view. |
| **Risk/claim caveat** | Advanced moderation tools missing. Content flagging not implemented. |

---

### 7. Messaging

| Attribute | Detail |
|-----------|--------|
| **What it does** | Direct messaging (connection-based), group messaging, file attachments, private storage. |
| **Who cares** | Director of Alumni Relations, Student Affairs, IT Admin |
| **Buyer pain solved** | Alumni share personal phone numbers. No institutional oversight. No audit trail. |
| **Student benefit** | Message alumni without sharing personal contact details. |
| **Alumni benefit** | Maintain boundaries. Communication stays inside the institutional network. |
| **Placement/career benefit** | Employer-student conversations are logged and moderated. |
| **Management benefit** | Audit trail exists. Harassment can be traced and blocked. |
| **NAAC/IQAC relevance** | Student safety, grievance redressal infrastructure (medium relevance) |
| **Institutional reputation** | Medium — safe communication signals institutional responsibility. |
| **Relevance** | IT Admin appreciates centralized, auditable communication. |
| **Proof from repo** | `routes_inventory.md:118-123`, `README.md:60-64` |
| **Recommended sales wording** | "Alumni and students message each other inside your own network. Connections required for DMs. Every message is auditable." |
| **Recommended slide** | Chat bubble + "Conversations Stay Here" |
| **Recommended email subject** | "Do your alumni give out their personal phone numbers to students?" |
| **Recommended demo moment** | Open messages → start conversation → send file attachment → show admin audit log. |
| **Risk/claim caveat** | Not end-to-end encrypted. Do not claim "encrypted messaging." Private storage with signed URLs is accurate. |

---

### 8. Admin Dashboard & Governance

| Attribute | Detail |
|-----------|--------|
| **What it does** | User approvals, content moderation, activity logs, CSV import/export, data verification, email templates. |
| **Who cares** | Registrar, Director of Alumni Relations, IT Admin, Management, IQAC/NAAC Coordinator |
| **Buyer pain solved** | No visibility into who joined, who posted what, or who was approved. Manual data management. |
| **Student benefit** | Safe environment because admins actively moderate. |
| **Alumni benefit** | Quality assurance — bad actors are removed. |
| **Placement/career benefit** | Job postings are vetted. Fake employers are blocked. |
| **Management benefit** | Full audit trail for every action. Exportable data. Institutional insights card. |
| **NAAC/IQAC relevance** | **High** — governance, transparency, audit trails, data management are direct NAAC criteria. |
| **Institutional reputation** | High — professional governance signals maturity. |
| **Relevance** | Registrar and IQAC Coordinator can generate reports directly from the platform. |
| **Proof from repo** | `routes_inventory.md:130-148`, `README.md:65-70` |
| **Recommended sales wording** | "Every approval, rejection, and block is logged. Export user data. Verify data quality. Manage email templates." |
| **Recommended slide** | Dashboard screenshot + "Governance You Can See" |
| **Recommended email subject** | "Can you export your entire alumni database in one click?" |
| **Recommended demo moment** | Show admin dashboard → user approval queue → activity log → CSV export. |
| **Risk/claim caveat** | Analytics uses mock data for some metrics. Do not present dashboard numbers as live unless verified. |

---

### 9. Notifications

| Attribute | Detail |
|-----------|--------|
| **What it does** | In-app real-time notifications. User-configurable preferences. Digest settings. |
| **Who cares** | Director of Alumni Relations, Student Affairs |
| **Buyer pain solved** | Alumni bombarded with irrelevant WhatsApp forwards. No control over communication. |
| **Student benefit** | Relevant updates only — mentorship requests, job alerts, event reminders. |
| **Alumni benefit** | One notification center instead of 20 WhatsApp groups. |
| **Placement/career benefit** | Job alert notifications reach interested students only. |
| **Management benefit** | Institution controls the communication channel. |
| **NAAC/IQAC relevance** | Low direct relevance. |
| **Institutional reputation** | Low direct impact. |
| **Relevance** | Reduces communication fatigue and increases engagement quality. |
| **Proof from repo** | `README.md:71-75`, `routes_inventory.md:126-129` |
| **Recommended sales wording** | "One notification center. Users choose what they want. No more WhatsApp spam." |
| **Recommended slide** | Bell icon + "Stay Informed, Not Overwhelmed" |
| **Recommended email subject** | "How many of your WhatsApp forwards actually get read?" |
| **Recommended demo moment** | Show notification bell → settings → toggle job alerts, event invites, mentorship requests. |
| **Risk/claim caveat** | Email notifications require provider configuration. |

---

### 10. Data Export / Compliance

| Attribute | Detail |
|-----------|--------|
| **What it does** | User data export request (backend complete, UI partial). Activity audit trail. |
| **Who cares** | Registrar, Management, IT Admin, IQAC/NAAC Coordinator |
| **Buyer pain solved** | RTI requests, student data access requests, accreditation audits require data extraction. |
| **Student benefit** | Can request their own data. |
| **Alumni benefit** | Can request their own data. |
| **Placement/career benefit** | Low direct impact. |
| **Management benefit** | Legal and accreditation compliance support. |
| **NAAC/IQAC relevance** | **High** — data transparency, student rights, audit readiness. |
| **Institutional reputation** | High — compliance signals professionalism. |
| **Relevance** | Reduces manual effort for data requests. |
| **Proof from repo** | `README.md:77-80`, `FEATURES_STATUS.md:162-174` |
| **Recommended sales wording** | "Data export backend is ready. Users can request their data. Admin can assist with institutional exports." |
| **Recommended slide** | Download icon + "Data Ownership Built In" |
| **Recommended email subject** | "What happens when a student asks for their data?" |
| **Recommended demo moment** | Show security settings → data export button → explain backend process. |
| **Risk/claim caveat** | Do not claim "GDPR/DPDP compliant." Partial implementation only. Deletion workflow not built. |

---

## Persona Priority Quick Reference

| Persona | Top Modules | Pain Language |
|---------|-------------|---------------|
| Vice Chancellor / Chairman | Admin Dashboard, Directory, Jobs, Data Export | "Governance. Reputation. Accreditation." |
| Registrar | Admin Dashboard, Auth/Approval, Data Export, CSV Tools | "Control. Audit trail. Compliance." |
| Dean | Mentorship, Directory, Jobs, Events | "Student outcomes. Career support. Engagement." |
| Director of Alumni Relations | Directory, Events, Groups, Messaging | "Engagement. Community. Ease of management." |
| Placement Officer | Jobs, Directory, Mentorship, Admin Analytics | "Placement rates. Employer access. Tracking." |
| IQAC/NAAC Coordinator | Admin Dashboard, Data Export, Activity Logs, Events | "Reports. Evidence. Audit readiness." |
| Head of Department | Groups, Directory, Mentorship, Jobs | "Department community. Student mentoring." |
| IT Admin | Auth/Security, Messaging, Data Export, Storage | "Security. Data location. Access control." |
| Student Affairs | Mentorship, Events, Messaging, Groups | "Student safety. Participation. Communication." |
| Management / Trustees | Jobs, Admin Dashboard, Data Export, Directory | "ROI. Placement rates. Asset value." |
| Alumni Association | Events, Groups, Directory, Messaging | "Community. Participation. Event reach." |
| Employers / Recruiters | Jobs, Directory, Messaging | "Talent access. Brand presence." |
