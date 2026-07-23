# ForgeCircle Mobile Architecture — Part 2: Module-by-Module Feature Mapping

**Date:** 2026-07-23
**Covers:** All 6 user roles, all modules, Flutter + PWA feature parity

---

## 1. Role-Based App Experience

Each role sees a different app shell with role-specific navigation. The Flutter app uses a **bottom navigation bar** for primary modules and a **drawer** for secondary modules.

### Navigation Pattern by Role

#### Student / Alumni (Mobile-First Users)
```
┌─────────────────────────────────┐
│  ┌─────┐ ┌─────┐ ┌─────┐       │
│  │  ☰  │ │ ForgeCircle │ 🔔(3) │  ← Top bar: drawer + logo + notifications
│  └─────┘ └─────────────┘       │
├─────────────────────────────────┤
│                                 │
│     [Role-specific Dashboard]   │  ← Main content area
│                                 │
│                                 │
├─────────────────────────────────┤
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐│
│ │🏠 │ │💼 │ │👥 │ │💬 │ │👤 ││  ← Bottom nav: Home, Jobs, Directory, Messages, Profile
│ └───┘ └───┘ └───┘ └───┘ └───┘│
└─────────────────────────────────┘

Drawer items:
  → Events
  → Mentorship
  → Groups
  → News
  → Contributions (alumni only)
  → Settings
  → Help & Support
```

#### Employer
```
Bottom nav: Home, Jobs, Pipeline, Messages, Company
Drawer:
  → Events
  → Candidate Search (directory)
  → Settings
  → Help & Support
```

#### Placement Officer
```
Bottom nav: Home, Drives, Companies, Messages, Reports
Drawer:
  → Applicants
  → Events
  → Settings
  → Help & Support
```

#### Admin / Super Admin (Limited Mobile)
```
Bottom nav: Home, Worklist, People, Messages, Settings
Drawer:
  → Notifications
  → Help & Support
  → "Open full admin console" (links to PWA/web)
```

---

## 2. Module: Authentication & Onboarding

### Flutter Screens

| Screen | Purpose | Roles |
|--------|---------|-------|
| `SplashScreen` | App launch, token check, biometric prompt | All |
| `LoginScreen` | Email/password login, OAuth (Google) | All |
| `OTPScreen` | Email/SMS OTP verification | All |
| `SignupScreen` | New user registration (invite-based) | All |
| `CompleteProfileScreen` | Profile setup wizard (5 steps) | student, alumni |
| `EmployerOnboardingScreen` | Company profile setup | employer |
| `BiometricSetupScreen` | Enable Face ID/fingerprint | All (optional) |
| `ForgotPasswordScreen` | Password reset flow | All |

### Features
- **Biometric unlock:** After first login, user can enable biometric. App stores encrypted session token in `flutter_secure_storage`. On launch, biometric prompt decrypts token.
- **Session management:** Respects concurrent session limits (from Round 19). Shows active sessions, allows remote logout.
- **Password history:** Enforces password reuse rules (from Round 19).
- **Deep link login:** If user taps a deep link while logged out, they login then land on the deep-linked content.

### PWA Equivalent
- Same login flow in React (existing)
- No biometric (browser limitation)
- Uses `beforeinstallprompt` to suggest app install after login

---

## 3. Module: Dashboard

### Flutter Screens by Role

#### Student Dashboard
| Widget | Description | Data Source |
|--------|-------------|-------------|
| ProfileCompletenessCard | Progress bar with missing fields | `profiles` |
| DrivesMatchingProfile | Placement drives matching student's criteria | `placement_drives` |
| JobDeadlineAlerts | Jobs closing soon | `jobs` + `job_applications` |
| MentorshipStatusCard | Active mentorships, pending requests | `mentorship_relationships` |
| UpcomingEventsCard | Events student is registered for | `events` + `event_registrations` |
| PeopleYouMayKnowCard | Suggested connections | `profiles` + `connections` |
| NotificationsDigest | Recent notifications summary | `notifications` |

#### Alumni Dashboard
| Widget | Description | Data Source |
|--------|-------------|-------------|
| ProfileCompletenessCard | Profile completeness | `profiles` |
| JobAlertsCard | Jobs matching alumni profile | `jobs` |
| MentorshipEffectivenessReport | Mentee progress stats (if mentor) | `mentorship_sessions` |
| AlumniEngagementScore | Engagement metric | computed |
| AlumniAtCompanyCard | Alumni at same company | `profiles` |
| UpcomingEventsCard | Events | `events` |
| ContributionsCard | Giving history summary | `alumni_giving_contributions` |
| ReferralImpactCard | Alumni referral stats | `alumni_referrals` |

#### Employer Dashboard
| Widget | Description | Data Source |
|--------|-------------|-------------|
| JobPostingFunnel | Active postings + applicant counts | `jobs` + `job_applications` |
| CandidatePipelineSummary | Kanban summary (new/shortlisted/interviewed/offer) | `job_applications` |
| CompanyStatsCard | Profile views, total applicants | `profile_views` + `job_applications` |
| UpcomingEventsCard | Employer-hosted events | `events` |

#### Placement Officer Dashboard
| Widget | Description | Data Source |
|--------|-------------|-------------|
| PlacementFunnelChart | Drive → application → offer → accepted | `placement_drives` + `placement_applications` |
| DepartmentPlacementReport | Department-wise placement stats | computed |
| NIRFPlacementReport | NIRF compliance metrics | computed |
| NAACAlumniOutcomeReport | NAAC outcome metrics | computed |
| ReferralImpactCard | Alumni referral effectiveness | `alumni_referrals` |
| DriveDeadlineAlerts | Drives closing soon | `placement_drives` |

#### Admin Dashboard (Mobile-Limited)
| Widget | Description | Data Source |
|--------|-------------|-------------|
| WorklistSummary | Pending approvals count | `admin_actions` |
| UserGrowthCard | New user signups this week | `profiles` |
| ContentReportsCard | Pending content reports | `reports` |
| QuickApprovalsList | Top 5 items needing approval | various |

### Pull-to-Refresh + Realtime
- All dashboards support pull-to-refresh
- Realtime subscriptions update dashboard widgets live (same channels as web)
- Offline: shows last-cached data with "offline" indicator

---

## 4. Module: Directory (Alumni/Student Directory)

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `DirectoryListScreen` | Searchable alumni directory with filters | student, alumni, admin, super_admin |
| `ProfileDetailScreen` | Full profile view (education, experience, achievements) | All |
| `MyProfileScreen` | Edit own profile, resume, achievements | All |
| `ProfileEditScreen` | Edit profile fields | All |
| `ResumeUploadScreen` | Upload/manage resumes | student, alumni |
| `ShareProfileScreen` | Generate shareable profile link | All |

### Mobile-Specific Features
- **Contact card:** Tap to call/email (with permission check)
- **Add to contacts:** Export vCard to phone contacts (optional)
- **Location map:** Show alumni on map (by city)
- **Smart search:** Voice search, recent searches, saved filters
- **Quick connect:** Swipe-right to send connection request (Tinder-style, optional)

### PWA Equivalent
- Existing directory page (mobile-responsive)
- No "add to contacts" feature (browser limitation)

---

## 5. Module: Jobs / Opportunities

### Flutter Screens

#### For Students/Alumni (Job Seekers)
| Screen | Purpose |
|--------|---------|
| `JobListingsScreen` | Browse jobs with filters (source, type, location, salary) |
| `JobDetailScreen` | Full job description, fit score, apply button |
| `JobApplicationScreen` | Apply with resume selection + cover note |
| `MyApplicationsScreen` | Track application status (applied/shortlisted/interviewed/offer/rejected) |
| `SavedJobsScreen` | Bookmarked jobs |
| `JobAlertsScreen` | Create/manage job alerts |
| `AlumniReferralsScreen` | Refer a job to a student |

#### For Employers/Admins (Job Posters)
| Screen | Purpose |
|--------|---------|
| `MyJobPostingsScreen` | List of own job postings (active/paused/draft) |
| `PostJobScreen` | Create new job posting (form + AI suggestions) |
| `EditJobScreen` | Edit existing job posting |
| `CandidatePipelineScreen` | Kanban board for applicant management |
| `ApplicantDetailScreen` | View applicant profile, resume, update status |
| `OfferLetterScreen` | Generate/send offer letter |

### Mobile-Specific Features
- **Push notification:** New job matching profile → instant alert
- **Quick apply:** One-tap apply with default resume
- **Swipe to bookmark:** Swipe-right to save job
- **Fit score ring:** Visual match percentage indicator
- **Salary range slider:** Filter jobs by salary range
- **Share job:** Share job link via WhatsApp/Telegram/email
- **AI job post assistant:** Edge function `ai-job-post-assistant` for employers

### Realtime
- New job posted → appears in listings instantly (tenant-filtered)
- Application status change → push notification + in-app update

---

## 6. Module: Events

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `EventsListScreen` | Browse events (list + calendar view toggle) | All |
| `EventDetailScreen` | Full event info, register/unregister | All |
| `MyRegistrationsScreen` | Registered events list | All |
| `CreateEventScreen` | Create new event | employer, admin, super_admin |
| `EditEventScreen` | Edit event | employer, admin, super_admin |
| `EventFeedbackScreen` | Submit/view feedback | All |

### Mobile-Specific Features
- **Calendar sync:** Add event to device calendar (via `device_calendar`)
- **Location map:** Show event venue on map with directions
- **QR check-in:** Generate QR code for event check-in (future)
- **Push reminder:** 1 hour before event
- **Share event:** Share via WhatsApp/Telegram/email
- **Virtual event join:** One-tap join for virtual events (Zoom/Meet link)

---

## 7. Module: Groups / Communities

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `GroupsListScreen` | Browse groups (public/private) | All |
| `GroupDetailScreen` | Group feed, posts, announcements | All |
| `CreateGroupScreen` | Create new group | alumni, admin, super_admin |
| `GroupManageScreen` | Manage members, settings | Group admins |
| `GroupPostScreen` | Create post in group | Group members |
| `GroupAnnouncementsScreen` | View/post announcements | Group members |
| `GroupResourcesScreen` | Shared files/resources | Group members |
| `GroupPollsScreen` | Create/vote on polls | Group members |

### Mobile-Specific Features
- **Push notification:** New announcement in joined group
- **Image upload:** Camera/gallery for post images (with magic bytes validation)
- **Infinite scroll:** Pagination for group feed
- **Quick actions:** Long-press post for report/delete menu
- **Realtime feed:** New posts appear instantly (Supabase Realtime)

---

## 8. Module: Mentorship

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `MentorshipHubScreen` | Tabbed hub: Discover, Requests, Sessions, Settings | student, alumni |
| `FindMentorsScreen` | Browse mentors with AI matching | student, alumni |
| `MentorProfileScreen` | View mentor profile, expertise, availability | All |
| `RequestMentorshipScreen` | Send mentorship request with goals | student, alumni |
| `MyMentorsScreen` | Active mentorships list | student, alumni |
| `MyMenteesScreen` | Mentee list (for mentors) | alumni |
| `MentorshipSessionScreen` | Schedule/view video session | All |
| `BecomeMentorScreen` | Register as mentor | alumni |

### Mobile-Specific Features
- **AI mentor matching:** Edge function `find-mentor-match` with visual match score
- **Video session:** Embedded Jitsi Meet for mentorship calls
- **Session reminders:** Push notification before scheduled session
- **Goal tracking:** Visual progress bars for mentorship goals
- **Quick actions:** Accept/reject mentorship request from notification

---

## 9. Module: Messaging

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `ConversationListScreen` | All conversations with unread badges | All |
| `ChatScreen` | Real-time chat with message bubbles | All |
| `NewMessageScreen` | Start new conversation / create group chat | All |
| `ConnectionsScreen` | View/manage connections | All |

### Mobile-Specific Features
- **Real-time messaging:** Supabase Realtime (same channels as web)
- **Typing indicators:** Real-time typing status
- **Read receipts:** Visual indicators for message status
- **File attachments:** Photos, documents (with file validation)
- **Push notification:** New message with sender name + preview
- **Quick reply:** Reply from notification (Android quick actions)
- **Message search:** Search across conversations (feature-gated)
- **Voice messages:** Record and send voice clips (future)
- **Offline:** View cached messages when offline, queue sends for when online

---

## 10. Module: Placement

### Flutter Screens

#### For Students
| Screen | Purpose |
|--------|---------|
| `PlacementDrivesScreen` | Browse campus placement drives |
| `DriveDetailScreen` | Drive details, eligibility check, apply |
| `PlacementStatusScreen` | Track placement status, offers |

#### For Placement Officers/Admins
| Screen | Purpose |
|--------|---------|
| `DrivesManagementScreen` | Create/manage placement drives |
| `DriveApplicantsScreen` | View applicants, manage applications |
| `DriveInterviewsScreen` | Schedule interviews, record feedback |
| `DriveOffersScreen` | Manage offers, accept/reject |
| `CompaniesCRMScreen` | Company CRM — manage company profiles |
| `PlacementReportsScreen` | NAAC, NIRF, department reports |
| `ReferralImpactScreen` | Alumni referral effectiveness |
| `AuditTrailScreen` | Placement action audit trail |

### Mobile-Specific Features
- **Eligibility badge:** Visual indicator if student is eligible for a drive
- **Interview calendar:** Sync interview slots to device calendar
- **Quick status update:** Swipe to update applicant status (shortlist/reject)
- **Push notification:** Drive published, interview scheduled, offer received
- **Reports export:** Download NAAC/NIRF reports as PDF on device

---

## 11. Module: News

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `NewsListScreen` | News feed with categories | All |
| `NewsDetailScreen` | Full article with images, comments | All |
| `NewsCommentScreen` | View/add comments | All |

### Mobile-Specific Features
- **Push notification:** Breaking news / important announcements
- **Image gallery:** Swipe through article images
- **Share article:** Share via WhatsApp/Telegram/email
- **Bookmark:** Save articles for offline reading
- **Pull-to-refresh:** Latest news on pull

---

## 12. Module: Profile & Settings

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `MyProfileScreen` | View own profile | All |
| `EditProfileScreen` | Edit profile fields | All |
| `ResumeManagementScreen` | Upload/manage resumes, set primary | student, alumni |
| `SecuritySettingsScreen` | Password change, biometric, sessions | All |
| `NotificationSettingsScreen` | Push/email/in-app notification preferences | All |
| `PrivacySettingsScreen` | Profile visibility, contact info permissions | All |
| `AccountSettingsScreen` | Account deletion, data export | All |

### Mobile-Specific Features
- **Profile photo:** Camera/gallery upload with crop/resize
- **Resume preview:** In-app PDF viewer (syncfusion_flutter_pdfviewer)
- **Biometric toggle:** Enable/disable Face ID/fingerprint
- **Session management:** View active sessions, remote logout (from Round 19)
- **Password history:** Enforced on password change (from Round 19)

---

## 13. Module: Notifications

### Flutter Screens
| Screen | Purpose | Roles |
|--------|---------|-------|
| `NotificationsScreen` | All notifications with filter tabs | All |
| `NotificationDetailScreen` | Notification detail + deep link action | All |

### Mobile-Specific Features
- **Push notifications:** FCM (Android) + APNs (iOS)
- **Notification categories:** Jobs, Mentorship, Events, Messages, Groups, System
- **Mark as read:** Tap or swipe to mark read
- **Batch actions:** Mark all as read, clear all
- **Smart grouping:** Group notifications by type (e.g., "3 new job alerts")
- **Rich notifications:** Image + title + body + action buttons
- **Silent pushes:** Background data sync (e.g., refresh job cache)

---

## 14. Module: Contributions / Alumni Giving

### Flutter Screens (Alumni Only)
| Screen | Purpose | Roles |
|--------|---------|-------|
| `GivingHomeScreen` | Browse giving opportunities | alumni |
| `GivingDetailScreen` | Contribution item detail | alumni |
| `MyContributionsScreen` | Contribution history | alumni |
| `RecurringSchedulesScreen` | Manage recurring contributions | alumni |
| `GivingLeaderboardScreen` | Leaderboard (anonymous option) | alumni |

### Mobile-Specific Features
- **One-tap contribute:** Quick contribution with saved payment method
- **Recurring management:** Pause/resume/cancel recurring contributions
- **Push reminder:** Recurring contribution reminder
- **Share campaign:** Share via WhatsApp/Telegram/email
- **Receipt download:** Download contribution receipt as PDF

---

## 15. Module: Company (Employer)

### Flutter Screens (Employer Only)
| Screen | Purpose | Roles |
|--------|---------|-------|
| `CompanyProfileScreen` | View/edit company profile | employer |
| `CompanyTeamScreen` | Manage team members | employer |
| `PublicCompanyScreen` | Public company page | All |

### Mobile-Specific Features
- **Logo upload:** Camera/gallery for company logo
- **Team invite:** Invite team members via email/phone contact
- **Company analytics:** Profile views, applicant funnel

---

## 16. Module: Admin (Mobile-Limited)

### Flutter Screens (Admin/Super Admin)
| Screen | Purpose | Roles |
|--------|---------|-------|
| `AdminWorklistScreen` | Pending approvals (quick approve/reject) | admin, super_admin |
| `AdminUsersScreen` | User list with search, basic actions | admin, super_admin |
| `AdminNotificationsScreen` | Platform-wide notifications | admin, super_admin |
| `AdminSettingsScreen` | Basic platform settings | super_admin |
| `SupportTicketsScreen` | View/respond to support tickets | super_admin |

### What's NOT in Mobile (Desktop/PWA Only)
- Analytics dashboards (complex charts, data tables)
- Data tools (CSV import/export, data verification)
- Email template editor (rich text editing)
- Feature flag management
- Access control matrix
- Content moderation worklist (full version)
- Campaign management
- Payment management

**Admins see a "Open Full Console" button** that links to the PWA/web desktop version.

---

## 17. Feature Flag Integration

All modules respect existing feature flags from the `feature_flags` table:

| Flag | Mobile Behavior When Disabled |
|------|------------------------------|
| `directory_enabled` | Directory tab hidden |
| `jobs_enabled` | Jobs tab hidden |
| `job_alerts_enabled` | Job alert settings hidden |
| `career_fit_enabled` | Fit score hidden on job cards |
| `offer_letters_enabled` | Offer letter generation hidden |
| `ai_features_enabled` | AI suggestions/matching hidden |
| `events_enabled` | Events hidden from drawer |
| `event_payments_enabled` | Payment step skipped |
| `groups_enabled` | Groups hidden from drawer |
| `mentorship_enabled` | Mentorship hidden from drawer |
| `mentor_match_ai_enabled` | AI matching replaced with manual browse |
| `messaging_enabled` | Messages tab hidden |
| `message_search_enabled` | Search icon hidden in chat |
| `content_reports_enabled` | Report button hidden |
| `placements_enabled` | Placement screens hidden |
| `outcome_evidence_center_enabled` | Evidence upload hidden |

**Implementation:** Feature flags fetched on app launch via Supabase, cached in Drift. Checked via Riverpod providers. Realtime subscription updates flags live.

---

## 18. Offline Capability Matrix

| Module | Offline Read | Offline Write | Cache Duration |
|--------|-------------|--------------|----------------|
| Dashboard | Yes (cached widgets) | No | 5 min |
| Directory | Yes (cached profiles) | No | 1 hour |
| Jobs (listings) | Yes (cached jobs) | No | 15 min |
| Jobs (apply) | No | Queued | — |
| Events (browse) | Yes (cached events) | No | 1 hour |
| Events (register) | No | Queued | — |
| Groups (feed) | Yes (cached posts) | No | 5 min |
| Groups (post) | No | Queued | — |
| Mentorship | Yes (cached mentors) | No | 1 hour |
| Messaging | Yes (cached messages) | Queued | Realtime |
| Placement | Yes (cached drives) | No | 15 min |
| News | Yes (cached articles) | No | 1 hour |
| Profile | Yes (own profile) | Queued | 5 min |
| Notifications | Yes (cached list) | No | 5 min |

**Queued writes:** When offline, writes are stored in Drift with a sync queue. When back online, the queue is processed in order with conflict resolution (last-write-wins for most, server-wins for applications).

---

*Next: Part 3 covers the phased build plan, MVP scope, and team structure.*
