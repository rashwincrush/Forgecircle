# ForgeCircle UI/UX Design System & Prototypes
**Version:** 1.0  
**Date:** 2026-07-07  
**Status:** Comprehensive Professional Design System with All Role Prototypes

---

## PART 1: DESIGN SYSTEM

### 1.1 Color Palette

#### Primary Colors
- **Primary Blue:** `#2563EB` (main brand color - buttons, links, highlights)
- **Primary Dark:** `#1E40AF` (hover state)
- **Primary Light:** `#DBEAFE` (subtle backgrounds)

#### Secondary Colors
- **Success Green:** `#10B981` (positive actions, approvals, successful status)
- **Warning Amber:** `#F59E0B` (warnings, attention needed)
- **Error Red:** `#EF4444` (errors, rejections, destructive actions)
- **Info Cyan:** `#06B6D4` (information, notifications)

#### Neutral Colors
- **Gray 50:** `#F9FAFB` (lightest background)
- **Gray 100:** `#F3F4F6` (light background)
- **Gray 200:** `#E5E7EB` (borders, dividers)
- **Gray 300:** `#D1D5DB` (subtle text)
- **Gray 600:** `#4B5563` (body text)
- **Gray 900:** `#111827` (headings, primary text)

#### Semantic Colors
- **Background:** `#FFFFFF` (page background)
- **Surface:** `#F9FAFB` (cards, containers)
- **Border:** `#E5E7EB` (borders, dividers)
- **Text Primary:** `#111827` (headings, main content)
- **Text Secondary:** `#6B7280` (secondary text, descriptions)
- **Text Tertiary:** `#9CA3AF` (placeholders, disabled text)

### 1.2 Typography

#### Font Family
**Primary:** Inter (or system fonts: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto)
**Mono:** JetBrains Mono (for code blocks, IDs)

#### Type Scale

| Name | Size | Weight | Line Height | Usage |
|------|------|--------|-------------|-------|
| **Display XL** | 32px | 700 | 40px | Page titles, hero sections |
| **Display LG** | 28px | 700 | 36px | Major section headers |
| **Heading XL** | 24px | 700 | 32px | Section headers |
| **Heading LG** | 20px | 600 | 28px | Card titles, modal headers |
| **Heading MD** | 18px | 600 | 26px | Subsection titles |
| **Heading SM** | 16px | 600 | 24px | Form labels, smaller headers |
| **Body LG** | 16px | 400 | 24px | Main body text, descriptions |
| **Body MD** | 14px | 400 | 22px | Secondary text, captions |
| **Body SM** | 12px | 400 | 18px | Helper text, metadata |
| **Label** | 12px | 600 | 16px | Form labels, badges |
| **Label SM** | 11px | 600 | 16px | Small labels, tags |

### 1.3 Spacing System

**Base Unit:** 4px (4px grid)

| Name | Value | Usage |
|------|-------|-------|
| **XS** | 4px | Micro spacing |
| **SM** | 8px | Small gaps between elements |
| **MD** | 12px | Standard spacing |
| **LG** | 16px | Medium spacing |
| **XL** | 24px | Large spacing |
| **2XL** | 32px | Extra large spacing |
| **3XL** | 48px | Section spacing |
| **4XL** | 64px | Large section spacing |

### 1.4 Border Radius

| Name | Value | Usage |
|------|-------|-------|
| **None** | 0px | Square corners |
| **SM** | 4px | Small radius (inputs, small badges) |
| **MD** | 8px | Medium radius (cards, buttons) |
| **LG** | 12px | Large radius (modals, large containers) |
| **XL** | 16px | Extra large (special containers) |
| **Full** | 9999px | Fully rounded (pills, avatars) |

### 1.5 Shadows & Elevation

| Name | Shadow | Usage |
|------|--------|-------|
| **None** | None | Flat surfaces |
| **Subtle** | 0 1px 2px rgba(0,0,0,0.05) | Slight elevation, hover states |
| **Small** | 0 4px 6px rgba(0,0,0,0.07) | Cards, small modals |
| **Medium** | 0 10px 15px rgba(0,0,0,0.1) | Larger cards, floating elements |
| **Large** | 0 20px 25px rgba(0,0,0,0.15) | Modals, dropdowns, major overlays |
| **XL** | 0 25px 50px rgba(0,0,0,0.25) | Top-level modals, notifications |

### 1.6 Component Library

#### Buttons

**Primary Button**
- Background: Blue (#2563EB)
- Text: White
- Padding: 10px 16px (SM), 12px 20px (MD), 14px 24px (LG)
- Border Radius: 8px
- Font Weight: 600
- Hover: Dark Blue (#1E40AF)
- Active: Darker shade
- Disabled: Gray 300 background, Gray text
- States: Default, Hover, Active, Disabled, Loading

**Secondary Button**
- Background: Gray 100
- Border: 1px Gray 300
- Text: Gray 900
- Similar sizing and hover states

**Outline Button**
- Background: Transparent
- Border: 2px Primary Blue
- Text: Primary Blue
- Hover: Light Blue background

**Ghost Button**
- Background: Transparent
- Text: Primary Blue
- Hover: Light Blue background
- Small padding

**Icon Button**
- 40px x 40px (or 32px x 32px)
- Circular or square with border-radius
- Centered icon
- Similar color variants as above

#### Inputs

**Text Input / Textarea**
- Border: 1px Gray 300
- Border Radius: 8px
- Padding: 10px 12px
- Font: Body MD
- Placeholder: Gray 400
- Focus: Blue border (2px), light blue background
- Error: Red border, red error message below
- Disabled: Gray 100 background, Gray text

**Select / Dropdown**
- Similar styling to text input
- Dropdown arrow icon on right
- Dropdown menu with options
- Hover states on options

**Checkbox & Radio**
- 16px x 16px (checkbox), 18px circle (radio)
- Border: 2px Gray 300
- Checked: Blue background, white checkmark/dot
- Focus: Blue border with glow effect

**Toggle Switch**
- 44px x 24px
- Off: Gray background, white circle left
- On: Blue background, white circle right
- Animation: 200ms ease-in-out

#### Cards

**Standard Card**
- Background: White
- Border: 1px Gray 200
- Border Radius: 12px
- Padding: 16px
- Shadow: Subtle
- Hover: Slight elevation increase

**Feature Card** (for dashboard tiles)
- Larger card with icon area
- Icon, title, metric, description, action button
- Consistent 16px padding

**List Item Card**
- Horizontal layout
- Avatar/icon on left
- Content in middle (title, subtitle, metadata)
- Action button/chevron on right
- Divider between items

#### Badges & Tags

**Badge**
- Padding: 4px 8px
- Font: Label SM
- Border Radius: 4px (or Full)
- Variants: Primary, Success, Warning, Error, Info, Neutral

**Tag**
- Padding: 6px 12px
- Font: Label
- Border Radius: 6px
- Dismissible with X icon

#### Navigation

**Top Navigation Bar**
- Height: 64px
- Background: White or Gray 50
- Border Bottom: 1px Gray 200
- Contains: Logo, search, user menu, notifications

**Sidebar Navigation**
- Width: 280px (expanded), 80px (collapsed)
- Background: Gray 900 or Primary Dark
- Text: White
- Active item: Blue background or highlight
- Icons + labels when expanded
- Icons only when collapsed
- Collapsible sections with chevron

**Breadcrumb Navigation**
- Font: Body SM
- Separator: "/" or ">"
- Current page: Bold/colored text
- Clickable links for previous levels

#### Modals & Dialogs

**Modal**
- Max width: 600px (standard), 800px (large)
- Border Radius: 12px
- Shadow: Large or XL
- Header: Title (24px), Close button (X)
- Body: Main content with padding
- Footer: Action buttons (usually 2 buttons: primary + secondary)
- Backdrop: Semi-transparent (rgba(0,0,0,0.5))

**Confirmation Dialog**
- Smaller modal (400px)
- Icon + headline + description
- Two buttons: primary (destructive for delete) + cancel

#### Tables

**Table Header**
- Background: Gray 50
- Text: Gray 900, 12px weight-600
- Border bottom: 1px Gray 200
- Sortable columns: Cursor pointer, hover effect

**Table Row**
- Padding: 12px 16px per cell
- Border bottom: 1px Gray 100
- Hover: Gray 50 background
- Alternating rows: Optional gray 25 background

**Table Cell**
- Vertical align: Middle
- Text: Body MD
- Icons/actions: 32px height alignment

---

## PART 2: DASHBOARD PROTOTYPES FOR ALL ROLES

### 2.1 SUPER ADMIN DASHBOARD

**Overview:** Complete platform visibility, system controls, user management

**Layout Structure:**
```
┌─ Top Navigation (Logo, Search, Notifications, Admin Menu) ─┐
│  ┌─ Sidebar Navigation (Collapsible)                       │
│  │                                                          │
│  │  • Dashboard                                            │
│  │  • Users & Approval                                     │
│  │    - All Users                                          │
│  │    - Pending Approvals                                  │
│  │    - Blocked Users                                      │
│  │  • Content Management                                   │
│  │    - Jobs                                               │
│  │    - Events                                             │
│  │    - Groups                                             │
│  │    - News                                               │
│  │  • Analytics & Reports                                  │
│  │  • Feature Flags & Settings                             │
│  │  • System Health                                        │
│  │  • Audit Logs                                           │
│  │                                                          │
│  ├─────────────────── MAIN CONTENT ──────────────────┤
│  │                                                    │
│  │  Welcome Back, [Name] (Super Admin)              │
│  │                                                    │
│  │  ┌─────────────────────────────────┐             │
│  │  │ System Health at a Glance       │             │
│  │  ├─────────────────────────────────┤             │
│  │  │ Total Users: 2,458   │ Status:  │             │
│  │  │ Active: 1,924        │ ✓ GOOD   │             │
│  │  │ Pending: 389         │          │             │
│  │  │ Blocked: 145         │          │             │
│  │  └─────────────────────────────────┘             │
│  │                                                    │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐      │
│  │  │Pending   │  │Content   │  │Feature   │      │
│  │  │Approvals │  │Approvals │  │Requests  │      │
│  │  │    47    │  │    12    │  │     8    │      │
│  │  │[View >]  │  │[View >]  │  │[View >]  │      │
│  │  └──────────┘  └──────────┘  └──────────┘      │
│  │                                                    │
│  │  ┌─────────────────────────────────┐             │
│  │  │ Recent Activity & Alerts        │             │
│  │  ├─────────────────────────────────┤             │
│  │  │ [Icon] 23 users approved today  │             │
│  │  │ [Icon] 5 jobs awaiting review   │             │
│  │  │ [Icon] System backup completed  │             │
│  │  │ [Icon] 2 security alerts        │             │
│  │  └─────────────────────────────────┘             │
│  │                                                    │
│  │  ┌─ Analytics Overview ────────────────────┐    │
│  │  │ • User Growth: Graph (7 days)          │    │
│  │  │ • Module Usage: Pie chart              │    │
│  │  │ • Performance Metrics: Line chart      │    │
│  │  │ • Error Rate: 0.2% ✓                   │    │
│  │  └─────────────────────────────────────────┘    │
│  │                                                    │
└──────────────────────────────────────────────────────┘
```

**Key Pages:**

#### A. Pending Approvals Queue
- List view with filters (Role, Status, Date range)
- Each row: Avatar, Name, Role, Email, Date submitted, Action buttons
- Bulk actions: Select all, Approve selected, Reject selected
- Quick view modal: Profile preview + approval/rejection with notes
- Search by name/email

#### B. User Management
- Table: ID, Name, Role, Email, Status, Last Login, Actions
- Filters: Role, Status (Active/Blocked/Pending), Date joined
- Actions: View profile, Change role, Block/Unblock, Impersonate, Delete
- Bulk operations: Change role, Block users

#### C. Content Approval Queue
- Tabs: Jobs (pending: 5), Events (pending: 2), Groups (pending: 8)
- Each: Title, Submitter, Date, Quick preview, Approve/Reject buttons
- Rejection modal: Select reason, add notes

#### D. Feature Flags Management
- Toggle grid: Each flag with name, description, current status (ON/OFF)
- Recent changes log
- A/B test configuration section

#### E. System Health Dashboard
- Uptime percentage (99.9%)
- Active users (real-time)
- API response time graph
- Database health check
- Cron job status
- Security alerts (if any)

---

### 2.2 ADMIN DASHBOARD

**Overview:** Content moderation, user support, report management

**Layout Structure:**
```
┌─ Top Navigation ──────────────────────────────────────┐
│  ┌─ Sidebar (Simplified vs Super Admin)             │
│  │                                                    │
│  │ • Dashboard                                       │
│  │ • Approvals                                       │
│  │   - Jobs                                          │
│  │   - Events                                        │
│  │   - Groups                                        │
│  │ • User Support                                    │
│  │   - Reports & Moderation                         │
│  │   - Support Tickets                              │
│  │ • Analytics (read-only, no config)               │
│  │ • Settings                                        │
│  │                                                    │
│  ├─────────── MAIN CONTENT ──────────────────────┤
│  │                                                │
│  │  Admin Dashboard                               │
│  │                                                │
│  │  ┌──────────────┐  ┌──────────────┐          │
│  │  │Jobs Pending  │  │Events        │          │
│  │  │  Approval    │  │Pending       │          │
│  │  │      12      │  │   5          │          │
│  │  │[Review >]    │  │[Review >]    │          │
│  │  └──────────────┘  └──────────────┘          │
│  │  ┌──────────────┐  ┌──────────────┐          │
│  │  │Groups        │  │Support       │          │
│  │  │Pending       │  │Tickets       │          │
│  │  │   8          │  │  3 Open      │          │
│  │  │[Review >]    │  │[Review >]    │          │
│  │  └──────────────┘  └──────────────┘          │
│  │                                                │
│  │  ┌────── Reported Content ──────────┐        │
│  │  │ • 2 message reports (pending)     │        │
│  │  │ • 1 group report (pending)        │        │
│  │  │ • 5 resolved today                │        │
│  │  └──────────────────────────────────┘        │
│  │                                                │
│  │  ┌────── Quick Stats ────────────────┐        │
│  │  │ Approvals this week: 45           │        │
│  │  │ Users blocked this month: 3       │        │
│  │  │ Support resolution time: 4.2hrs   │        │
│  │  └──────────────────────────────────┘        │
│  │                                                │
└────────────────────────────────────────────────────┘
```

**Key Pages:**

#### A. Jobs Approval Queue
- List: Job title, Company, Submitter, Status, Date submitted
- Inline actions: Quick preview (popup), Approve, Reject, Request edits
- Rejection reasons dropdown (standardized + custom)
- Bulk approve/reject

#### B. User Reports & Moderation
- Tabs: Messages, Groups, Profiles, Comments
- Table: Report type, Reported by, Content preview, Date, Status
- Actions: View details, Approve, Remove content, Warn user, Suspend
- Resolution notes field

#### C. Support Tickets
- List: Ticket ID, Category, User, Subject, Status, Priority, Created date
- Filters: Status, Priority, Category, Assigned to
- View ticket: Full thread, attachments, resolution options
- Assign to admin, add internal notes

---

### 2.3 ALUMNI DASHBOARD

**Overview:** Professional networking, job search, mentorship, giving

**Layout Structure:**
```
┌─ Top Navigation (Logo, Search, Notifications, Profile Menu) ─┐
│  ┌─ Sidebar (Left)                                           │
│  │                                                            │
│  │ MAIN NAVIGATION:                                          │
│  │ • Home / Dashboard                                        │
│  │ • Directory (Search alumni)                               │
│  │ • Jobs                                                    │
│  │ • Mentorship                                              │
│  │ • Groups                                                  │
│  │ • Events                                                  │
│  │ • Messages                                                │
│  │ • My Profile                                              │
│  │ • Alumni Giving                                           │
│  │                                                            │
│  ├───────────── MAIN CONTENT ────────────────────────┤
│  │                                                    │
│  │  Welcome back, [Name]!                           │
│  │  Last active: Today at 2:30 PM                   │
│  │                                                    │
│  │  ┌──────────────────────────────────┐            │
│  │  │ What's New for You               │            │
│  │  ├──────────────────────────────────┤            │
│  │  │                                  │            │
│  │  │ [Icon] 3 new job matches found   │            │
│  │  │ [Icon] Class reunion Oct 15      │            │
│  │  │ [Icon] 2 new mentors available   │            │
│  │  │ [Icon] Giving campaign: $2.5K    │            │
│  │  └──────────────────────────────────┘            │
│  │                                                    │
│  │  ┌──── Quick Actions ──────┐                     │
│  │  │ [Post Job]              │                     │
│  │  │ [Find Mentor]           │                     │
│  │  │ [Join Group]            │                     │
│  │  │ [View Events]           │                     │
│  │  └─────────────────────────┘                     │
│  │                                                    │
│  │  ┌──── Job Recommendations ────────┐             │
│  │  │ Senior Engineer @ TechCorp      │             │
│  │  │ 5+ YOE • $150K-$180K            │             │
│  │  │ [Match: 92%] [Apply]            │             │
│  │  │                                  │             │
│  │  │ Product Manager @ Startup       │             │
│  │  │ 3+ YOE • $100K-$130K            │             │
│  │  │ [Match: 87%] [Apply]            │             │
│  │  └──────────────────────────────────┘            │
│  │                                                    │
│  │  ┌──── Your Mentorships ──────┐                  │
│  │  │ Active: 2                   │                  │
│  │  │ Pending: 1 awaiting response │                  │
│  │  │ [View all >]                │                  │
│  │  └──────────────────────────────┘                 │
│  │                                                    │
│  │  ┌──── Recent Activity from Network ──┐          │
│  │  │ [Avatar] John liked your post       │          │
│  │  │ [Avatar] Sarah commented on group   │          │
│  │  │ [Avatar] Mike started mentoring     │          │
│  │  └─────────────────────────────────────┘          │
│  │                                                    │
└────────────────────────────────────────────────────────┘
```

**Key Pages:**

#### A. Jobs Browse
- Search + filter: Job title, Company, Location, Experience level, Salary range
- Job cards: Title, Company logo, Location, Salary, Tags, Apply button
- List/Grid toggle
- Saved jobs sidebar

#### B. Directory (Alumni Search)
- Search: Name, Company, Location, Industry, Skills
- Filter: Graduation year, Location, Role, Industries
- Results grid: Profile card (Avatar, Name, Title, Location, 1-2 skills, Connect button)
- View profile: Full profile with education, experience, mentorship status

#### C. Mentorship
- Find mentors: Search + filter by expertise, availability, industry
- My mentorships: Cards showing active relationships, next session date
- Requests: Received and sent requests with status
- Mentor profile view: Bio, expertise, availability, ratings, booking calendar

#### D. Groups
- Browse groups: Grid/list of groups with member count, description
- My groups: Groups joined with unread counts
- Group details: Members, posts, documents, discussion, join/request to join

#### E. My Profile
- Profile header: Avatar, name, headline, location, coverart
- About section: Bio, education, work experience, skills, social links
- Settings: Privacy, notifications, data export

#### F. Alumni Giving
- Cause cards: Campaign, goal amount, progress bar, contribution count
- Contribution history: Date, amount, cause, status
- Make contribution: Form with amount, cause selection, payment method

---

### 2.4 STUDENT DASHBOARD

**Overview:** Job search, mentorship requests, events, profile building

**Layout Structure:** Similar to Alumni, with some simplifications
- No "Post Job" capability
- Mentorship recommendations: "Find mentors for career guidance"
- Events: Campus events, career fairs, workshops
- Profile completion tracker: Progress bar showing missing fields
- Onboarding checklist (if new user)

**Key Pages:**

#### A. Profile Completion
- Progress bar: "Your profile is 60% complete"
- Missing fields list: Add GPA, Upload resume, Add skills, Verify email
- Tips for profile improvement
- "Complete now" button

#### B. Job Search
- Same as Alumni, but with student-specific filters
- Internships, entry-level, and part-time jobs highlighted
- Application status tracking: Applied (3), Under review (2), Interviews (1), Offers (1)
- Resume upload/management (one primary + versions)

#### C. Events for Students
- Campus events, career fairs, info sessions
- RSVP functionality with capacity indicator
- Calendar view
- Student-focused events highlighted

#### D. Mentorship
- Find mentors filtered for students
- "Request mentorship" prominent
- Pending requests with status
- Mentor profiles with student reviews/ratings

---

### 2.5 EMPLOYER DASHBOARD

**Overview:** Job posting, application management, team management

**Layout Structure:**
```
┌─ Top Navigation ──────────────────────────────────────┐
│  ┌─ Sidebar                                           │
│  │                                                    │
│  │ • Dashboard                                       │
│  │ • My Jobs                                         │
│  │ • Applications                                    │
│  │ • Offers                                          │
│  │ • Team Members                                    │
│  │ • Messages                                        │
│  │ • Company Profile                                 │
│  │                                                    │
│  ├───────────── MAIN CONTENT ──────────────────────┤
│  │                                                  │
│  │  [Company Name] Hiring Dashboard                │
│  │                                                  │
│  │  ┌──────────────┐  ┌──────────────┐           │
│  │  │Active Jobs   │  │Applications  │           │
│  │  │  Pending     │  │  Pending     │           │
│  │  │   (3/15)     │  │   Review     │           │
│  │  │   [View >]   │  │    (27)      │           │
│  │  │              │  │  [View >]    │           │
│  │  └──────────────┘  └──────────────┘           │
│  │  ┌──────────────┐  ┌──────────────┐           │
│  │  │Pending Offers│  │Interview     │           │
│  │  │  Awaiting    │  │Schedule      │           │
│  │  │ Response     │  │  (5)         │           │
│  │  │  (2)         │  │ [View >]     │           │
│  │  │  [View >]    │  │              │           │
│  │  └──────────────┘  └──────────────┘           │
│  │                                                  │
│  │  ┌──── Open Jobs Performance ────┐             │
│  │  │ Senior Engineer (Posted 5d)   │             │
│  │  │ • Views: 142  • Applications: 28 │           │
│  │  │ • Status: 7 under review        │             │
│  │  │                                  │             │
│  │  │ Product Manager (Posted 2d)    │             │
│  │  │ • Views: 89   • Applications: 15 │           │
│  │  │ • Status: 3 under review        │             │
│  │  └────────────────────────────────┘             │
│  │                                                  │
│  │  ┌────────────────────────────────┐            │
│  │  │ Recent Activity                │            │
│  │  │ • Job approved by admin        │            │
│  │  │ • 3 new applications this hour │            │
│  │  │ • Offer accepted by John Doe   │            │
│  │  └────────────────────────────────┘            │
│  │                                                  │
└───────────────────────────────────────────────────┘
```

**Key Pages:**

#### A. My Jobs
- Table: Job title, Posted date, Status (Active/Draft/Closed), Applications count
- Actions: Edit, View applications, Close, Reopen, Preview
- Filters: Status, Date range
- Quick post new job button

#### B. Applications Management
- List/Kanban board view: Group by status (Applied, Under Review, Shortlisted, Interview, Offer, Rejected, Hired)
- Kanban: Drag cards between columns
- Each application: Applicant name + avatar, resume preview icon, date applied
- Bulk actions: Change status, Send message, Schedule interview
- Filters: Job, date range, rating

#### C. Application Details
- Applicant info: Name, contact, LinkedIn, portfolio links
- Resume: Embedded viewer
- Rating: 1-5 star
- Status dropdown with notes
- Send message + schedule interview buttons
- Offer letter: Upload/send options

#### D. Offer Management
- Pending offers table: Candidate, Job, Offer date, Status, Actions
- View offer, withdraw offer, resend
- Accepted offers marked separately

#### E. Team Management
- Team members list: Name, Role, Email, Permissions (what they can do)
- Invite team member
- Edit permissions
- Remove member

#### F. Company Profile
- Logo, company name, industry, location
- About company (rich text)
- Company website
- Social media links
- Visibility toggle

---

### 2.6 PLACEMENT OFFICER DASHBOARD

**Overview:** Placement drives management, student eligibility, outcomes tracking

**Layout Structure:**
```
┌─ Top Navigation ──────────────────────────────────────┐
│  ┌─ Sidebar                                           │
│  │                                                    │
│  │ • Dashboard                                       │
│  │ • Placement Drives                                │
│  │ • Student Eligibility                             │
│  │ • Job Offers                                      │
│  │ • Reports & Outcomes                              │
│  │ • Companies                                       │
│  │                                                    │
│  ├───────────── MAIN CONTENT ──────────────────────┤
│  │                                                  │
│  │  Placement Dashboard - FY 2025-26               │
│  │                                                  │
│  │  ┌──────────────┐  ┌──────────────┐           │
│  │  │Students      │  │Placement     │           │
│  │  │Registered    │  │Rate          │           │
│  │  │   (485)      │  │   (82%)      │           │
│  │  │              │  │              │           │
│  │  └──────────────┘  └──────────────┘           │
│  │  ┌──────────────┐  ┌──────────────┐           │
│  │  │Active Drives │  │Offers Pending│           │
│  │  │   (12)       │  │  Response    │           │
│  │  │   [View >]   │  │    (34)      │           │
│  │  │              │  │  [View >]    │           │
│  │  └──────────────┘  └──────────────┘           │
│  │                                                  │
│  │  ┌──── Ongoing Placement Drives ────┐           │
│  │  │ 1. Google (On-Campus Drive)      │           │
│  │  │    Dates: Oct 15-20              │           │
│  │  │    Eligible: 380  • Applied: 156 │           │
│  │  │    • Shortlisted: 45             │           │
│  │  │    • Offers given: 28            │           │
│  │  │    [Manage Drive >]              │           │
│  │  │                                   │           │
│  │  │ 2. Goldman Sachs                 │           │
│  │  │    Dates: Oct 22-25              │           │
│  │  │    Eligible: 250  • Applied: 89  │           │
│  │  │    • Shortlisted: 18             │           │
│  │  │    [Manage Drive >]              │           │
│  │  └───────────────────────────────────┘           │
│  │                                                  │
│  │  ┌──── Ineligible Students ──────┐             │
│  │  │ 45 students below cutoff       │             │
│  │  │ (GPA or backlog issues)        │             │
│  │  │ [View list]                    │             │
│  │  └────────────────────────────────┘             │
│  │                                                  │
└───────────────────────────────────────────────────┘
```

**Key Pages:**

#### A. Placement Drives Management
- Active drives list: Company name, dates, eligible count, applications, offers, status
- Create new drive: Company, dates, eligibility criteria, job details
- Drive details: Timeline, company info, participating students, offers given
- Update drive status: Recruitment → Evaluation → Offers → Closed

#### B. Student Eligibility Management
- List all students: Name, GPA, backlog status, eligible/ineligible indicator
- Eligibility criteria configuration: GPA cutoff, active backlog allowed, year requirement
- Bulk eligibility check
- Ineligible students list with reasons

#### C. Job Offers & Outcomes
- Offers table: Student name, company, position, salary, status (pending/accepted/rejected)
- Bulk status update
- Outcomes summary: Placed students, offers pending, rejections
- Export outcomes report

#### D. Reports & Analytics
- Placement rate: Percentage, comparison to previous years
- Salary statistics: Average, by company, by stream
- Company-wise outcomes: Count placed, average package
- Timeline analytics: Drives completed, offers timeline

#### E. Companies Directory
- List: Company name, positions, applications, offers sent
- Company profile: Contact person, email, phone
- Manage company: Update info, add/remove drives

---

## PART 3: KEY PAGES ACROSS ALL ROLES

### Authentication & Onboarding Pages

#### Login Page
- Clean layout: Form on right, brand story/images on left
- Email + password fields
- "Remember me" + "Forgot password" link
- Sign up link
- Social login (optional)

#### Register Page
- Multi-step: (1) Basic info → (2) Profile → (3) Verification
- Fields: Email, password, name, role selection
- Role-specific fields appear based on selection
- Progress indicator

#### Approval Pending Page
- Pending icon/illustration
- "Your profile is under review"
- Timeline: "Typically reviewed within 24 hours"
- Auto-refresh every 30 seconds
- Contact support link

#### Rejection Page
- Rejection icon/illustration
- Reason explanation
- Guidance on correcting issues
- "Resubmit" button to try again

### Shared Pages (Across Multiple Roles)

#### Profile Page
- Header: Avatar, name, headline, location, cover image
- Tabs: About, Experience, Education, Skills, Achievements, Social
- Edit mode: Form fields with save/cancel
- Settings sidebar: Privacy, notifications

#### Directory Search Results
- Search bar with filters
- Results grid or list
- Profile cards: Avatar, name, headline, location, skills
- Connect/Message buttons
- Pagination or infinite scroll

#### Messages Page
- Conversation list on left
- Chat window on right
- Message input with attachment
- Typing indicator
- Read receipts

#### Notifications Page
- Notification list: Icon, message, date, action button
- Filter: Unread, type
- Mark as read, dismiss
- Notification preferences link

#### Settings Page
- Tabs: Account, Privacy, Notifications, Data
- Account: Email, password, two-factor auth
- Privacy: Profile visibility, who can message
- Notifications: Email frequency, in-app alerts
- Data: Export, delete account (with confirmation)

---

## PART 4: INTERACTION PATTERNS & MICRO-INTERACTIONS

### Button States
- **Hover:** Slightly darker background, shadow increase
- **Active/Pressed:** Background darkens, slight press effect
- **Loading:** Spinner inside button, disabled state
- **Disabled:** Grayed out, cursor not-allowed

### Form Interactions
- **Focus:** Blue border, light blue background
- **Error:** Red border, red error icon, error message below
- **Success:** Green checkmark, optional green border
- **Validation:** Real-time or on blur

### Loading States
- **Skeleton screens:** Gray placeholder blocks during load
- **Progress indicator:** For multi-step processes
- **Spinners:** For inline loading (buttons, modals)

### Empty States
- **Friendly icon/illustration**
- **Clear message:** "No jobs found"
- **Helpful action:** "Browse all jobs" or "Create first job"
- **Optional tips:** Suggestions for getting started

### Success/Error Messages
- **Toast notifications:** Bottom right, auto-dismiss after 4s
- **Inline validation:** Below relevant field
- **Modal alerts:** For critical actions

### Transitions & Animations
- **Page transitions:** Fade in/out, 200ms
- **Accordion open/close:** Smooth expand, 150ms
- **Dropdown open:** Fade in, 100ms
- **Toast slide in:** From bottom right, 300ms

---

## PART 5: RESPONSIVE DESIGN BREAKPOINTS

| Breakpoint | Device | Main Layout |
|-----------|--------|-------------|
| **Mobile** | < 640px | Single column, bottom nav, hamburger menu sidebar |
| **Tablet** | 640px - 1024px | Sidebar collapses, content adjusted |
| **Desktop** | 1024px - 1440px | Full sidebar + content |
| **Large Desktop** | > 1440px | Max-width container, centered |

---

## PART 6: ACCESSIBILITY GUIDELINES

- **Color:** Not sole indicator (use icons + text)
- **Contrast:** WCAG AA standard (4.5:1 for text)
- **Typography:** Min 14px for body text
- **Focus states:** Visible focus ring (2px blue outline)
- **Keyboard nav:** All interactive elements accessible via Tab
- **Alt text:** All images and icons have descriptions
- **ARIA labels:** For screen readers

---

## IMPLEMENTATION PRIORITY

**Phase 1 (MVP):**
1. Super Admin Dashboard + Approvals
2. Alumni Dashboard + Jobs
3. Auth pages (Login, Register, Pending, Rejection)

**Phase 2 (Core):**
1. Employer Dashboard + Job management
2. Placement Officer Dashboard
3. Mentorship, Groups, Events pages

**Phase 3 (Complete):**
1. Student Dashboard
2. Advanced features (Analytics, Reports, Settings)
3. Mobile responsive optimization

---

## NEXT STEPS

1. **Create Figma file** with this design system
2. **Build component library** (buttons, cards, inputs, navigation)
3. **Create high-fidelity mockups** for all dashboards
4. **Test with real data** (use production-like sample data)
5. **User testing** with target users from each role
6. **Finalize & hand off to development** with component specs

