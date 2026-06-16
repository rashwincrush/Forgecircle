# Components by Module - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05  
**Total Components:** 273+

---

## Admin Module (37 components)

### Core Admin Components
- **ActivityLogs.js** - Activity log viewer with filters
- **AdminActions.js** - Admin action logging
- **AdminGate.js** - Admin access gate
- **AdminNarrativeCard.jsx** - Admin narrative insights card
- **AdminSettings.js** - Admin settings panel
- **Analytics.js** - Analytics dashboard with charts
- **AppSettings.js** - Application-wide settings
- **Dashboard.js** - Admin dashboard overview
- **SuperAdminPanel.js** - Super admin exclusive panel
- **DataTools.jsx** - Data validation and cleanup tools
- **DataVerificationDashboard.jsx** - Data verification dashboard

### User Management
- **UserManagement.js** - User management table with actions
- **UserDetailsModal.js** - User details modal
- **EditUserModal.js** - Edit user modal
- **RejectUserModal.js** - Reject user modal
- **UserApprovalDashboard.js** - User approval queue
- **users/AdminUsersPage.jsx** - Admin users page
- **users/UserDetailsModal.js** - User details modal (alternate)
- **users/UserManagement.js** - User management (alternate)
- **users/UserStatusBadge.jsx** - User status badge
- **users/UserTable.jsx** - User table component

### Content Approval
- **ContentApproval.js** - Content approval queue
- **ContentDetailsModal.js** - Content details modal
- **JobVerification.js** - Job verification
- **JobApplicationReview.js** - Job application review
- **MentorsTab.jsx** - Mentor approval tab

### Email Management
- **email/EmailTemplateManager.jsx** - Email template manager
- **email/EmailTemplateEditor.jsx** - Email template editor
- **email/EmailPreview.jsx** - Email preview component

### CSV/Data Export
- **CSVExport.js** - CSV export functionality
- **CSVImportExport.js** - CSV import/export interface

### Feedback & Reports
- **FeedbackReport.js** - User feedback report
- **EventFeedbackReport.js** - Event feedback report

### Security
- **SecurityCheck.jsx** - Security check component
- **PermissionsManagement.js** - Permissions management
- **RoleManagement.js** - Role management
- **RoleManagement.fix.js** - Role management fix
- **RoleManagement.js.backup** - Role management backup

---

## Auth Module (25 components)

### Authentication
- **Login.js** - Login form with email/password
- **LoginOtp.js** - OTP login variant
- **Register.js** - Registration form
- **EnhancedRegister.js** - Enhanced registration with role selection
- **VerifyEmailPage.js** - Email verification page
- **ForgotPassword.js** - Password reset request
- **UpdatePassword.js** - Password update form
- **TwoFactorAuth.js** - Two-factor authentication
- **AuthCallback.js** - OAuth callback handler
- **AuthListener.js** - Auth state listener
- **OtpInput.js** - OTP input component

### Profile Management
- **Profile.js** - Main profile form
- **ProfileCompletion.jsx** - Profile completion wizard
- **ProfileGenieStep.jsx** - Profile AI genie step
- **ProfileResume.js** - Profile resume upload
- **Onboarding.js** - Onboarding flow
- **OnboardingForm.jsx** - Onboarding form
- **RoleSelection.jsx** - Role selection component

### Access Control
- **ProtectedRoute.js** - Protected route wrapper
- **RequireCompleteProfile.jsx** - Profile completion guard
- **EmployerGuard.js** - Employer-specific guard
- **AccessDenied.js** - Access denied page
- **PendingApprovalPage.js** - Pending approval page
- **RejectionPage.js** - Account rejection page

---

## Events Module (20 components)

### Event Management
- **CreateEvent.js** - Create event form
- **CreateEventForm.js** - Event creation form component
- **EditEvent.js** - Edit event form
- **EditEventForm.js** - Event edit form component
- **EventModerationPanel.jsx** - Event moderation panel

### Event Display
- **Events.js** - Events list (legacy)
- **EventsList.js** - Events list component
- **EventCard.js** - Event card component
- **EventDetail.js** - Event detail page
- **EventDetails.js** - Event details component
- **EventRow.js** - Event row for table view
- **EventCalendar.js** - Event calendar view
- **MyRegistrationsList.js** - User's event registrations

### Event Feedback
- **EventFeedback.js** - Event feedback form
- **EventFeedbackDashboard.js** - Event feedback dashboard
- **EventFeedbackForm.jsx** - Feedback form component
- **EventFeedbackPage.jsx** - Feedback page component

### UI Elements
- **PriorityStrip.js** - Priority strip for events
- **EventCalendarOverrides.css** - Calendar CSS overrides

---

## Jobs Module (37 components)

### Job Posting
- **PostJob.js** - Job posting form
- **PostJobSelection.js** - Company selection for posting
- **PostJobWithLink.js** - External job link posting
- **JobPostingForm.js** - Job posting form component
- **EditJob.js** - Edit job form
- **JobAdminPanel.js** - Job admin panel

### Job Display
- **JobListingsPage.js** - Job listings page
- **JobsList.js** - Jobs list component
- **JobCard.js** - Job card component
- **JobCard.jsx** - Job card (React variant)
- **JobCard.tsx** - Job card (TypeScript variant)
- **JobDetail.js** - Job detail component
- **JobDetails.js** - Job details component
- **JobDetailsInApp.jsx** - In-app job details
- **JobDetailsQuickLink.jsx** - Quick link job details
- **JobDetailsQuickLink.tsx** - Quick link (TypeScript)
- **JobListing.js** - Job listing component

### Job Applications
- **ApplicationTracking.js** - Application tracking
- **JobApplicationStatus.js** - Job application status
- **ManageJobApplications.js** - Manage job applications
- **ApplyDialog.jsx** - Apply dialog
- **JobApplyForm.js** - Job application form
- **ApplicationWithdraw.jsx** - Withdraw application

### Job Features
- **JobAlerts.js** - Job alerts management
- **BookmarkedJobs.js** - Bookmarked jobs
- **BookmarkButton.js** - Bookmark button
- **PinButton.js** - Pin job button
- **FitScoreCard.jsx** - AI fit score card
- **ResumeUploadForm.js** - Resume upload form

### Company Management
- **CompanyTeamManagement.js** - Company team management
- **OfferLetterActions.jsx** - Offer letter actions
- **OfferLetterView.jsx** - Offer letter view

### UI Elements
- **JobsFilterBar.jsx** - Jobs filter bar
- **steps/** - Job posting wizard steps
- **__tests__/** - Job component tests

---

## Mentorship Module (41 components)

### Mentorship Core
- **Mentorship.js** - Main mentorship component
- **MentorshipLayout.jsx** - Mentorship layout wrapper
- **MentorshipHub.jsx** - Mentorship hub
- **MentorshipDashboard.js** - Mentorship dashboard
- **MentorshipTabs.jsx** - Mentorship tab navigation
- **MentorshipStatus.js** - Mentorship status
- **MentorshipStatusBanner.jsx** - Status banner
- **MentorshipStatusChip.jsx** - Status chip
- **MentorshipRequestsDashboard.js** - Requests dashboard
- **MyMentorship.js** - My mentorship view

### Mentor Registration
- **MentorRegistrationForm.js** - Mentor registration form
- **BecomeMentorForm.js** - Become mentor form
- **MentorProfile.js** - Mentor profile
- **MentorshipProfile.js** - Mentorship profile (alternate)
- **MentorSettings.js** - Mentor settings
- **MentorDirectory.js** - Mentor directory
- **MentorshipDirectory.js** - Mentorship directory (alternate)

### Mentee Registration
- **MenteeRegistrationForm.js** - Mentee registration form

### Mentorship Requests
- **RequestMentorshipButton.jsx** - Request button
- **AdminMentorApprovals.js** - Admin mentor approvals

### Sessions & Scheduling
- **ScheduleSession.jsx** - Schedule session
- **SessionScheduler.js** - Session scheduler
- **SessionDetails.jsx** - Session details
- **CreateSessionModal.js** - Create session modal
- **ScheduleVideoSessionModal.jsx** - Video session modal
- **SessionsCalendar.js** - Sessions calendar
- **MentorshipCalendar.jsx** - Mentorship calendar

### Communication
- **MentorshipChat.js** - Mentorship chat
- **MentorContactPanel.js** - Mentor contact panel

### AI Matching
- **MentorMatching.js** - AI mentor matching
- **MentorMatchCard.jsx** - AI match card
- **MentorCapacityPill.jsx** - Capacity pill

### Subdirectories
- **banners/** - Mentorship banners
- **cards/** - Mentorship cards
- **panels/** - Mentorship panels (FindMentorsPanel, RequestsPanel, etc.)

---

## Messages Module (12 components)

### Core Messaging
- **MessagingSystem.js** - Main messaging system
- **ChatWindow.js** - Chat window component
- **ConversationList.js** - Conversation list
- **NewConversationModal.js** - New conversation modal
- **ConnectionsPanel.jsx** - Connections panel

### Message Components
- **MessageItem.jsx** - Message item
- **MessageInput.jsx** - Message input
- **MessageThread.jsx** - Message thread
- **TypingIndicator.jsx** - Typing indicator
- **UnreadBadge.jsx** - Unread badge
- **AttachmentPreview.jsx** - Attachment preview

---

## Notifications Module (12 components)

### Core Notifications
- **NotificationsPage.jsx** - Notifications page
- **Notifications.js** - Notifications component (legacy)
- **NotificationCenter.jsx** - Notification center
- **NotificationItem.jsx** - Notification item
- **NotificationBadge.jsx** - Notification badge
- **NotificationSettings.jsx** - Notification settings

### Notification Types
- **ConnectionNotification.jsx** - Connection notification
- **MessageNotification.jsx** - Message notification
- **JobNotification.jsx** - Job notification
- **EventNotification.jsx** - Event notification
- **MentorshipNotification.jsx** - Mentorship notification
- **SystemNotification.jsx** - System notification

---

## Directory Module (14 components)

### Directory Display
- **DirectoryPage.jsx** - Directory page
- **AlumniProfile.jsx** - Alumni profile card
- **AlumniProfileCard.jsx** - Profile card component
- **DirectoryCardSplit.jsx** - Directory card split view
- **DirectorySearch.jsx** - Directory search
- **DirectoryFilters.jsx** - Directory filters

### Contact Info
- **ContactInfo.jsx** - Contact information display
- **LockedContactInfo.jsx** - Locked contact info
- **ContactPermissions.jsx** - Contact permissions

### Connection Actions
- **ActionRow.jsx** - Connection action row
- **ConnectionRequestButton.jsx** - Request button
- **ConnectionStatusBadge.jsx** - Status badge

---

## Groups Module (4 components)

### Group Management
- **GroupsList.js** - Groups list
- **CreateGroup.js** - Create group form
- **GroupDetail.js** - Group detail page
- **CommentsThread.jsx** - Comments thread

---

## Companies Module (3 components)

### Company Display
- **CompanyProfile.jsx** - Company profile
- **PublicCompanyProfile.jsx** - Public company profile
- **EditCompanyProfile.jsx** - Edit company profile

---

## Dashboard Module (5 components)

### Dashboard Widgets
- **AlumniDashboard.jsx** - Alumni dashboard
- **AdminDashboard.jsx** - Admin dashboard
- **DashboardStats.jsx** - Dashboard stats
- **RecentActivity.jsx** - Recent activity widget
- **MyGroupsWidget.jsx** - My groups widget

---

## Landing Module (3 components)

### Landing Page
- **HomePage.jsx** - Home page
- **HeroSection.jsx** - Hero section
- **FeatureCards.jsx** - Feature cards

---

## Layout Module (3 components)

### Layout Components
- **Navigation.jsx** - Main navigation
- **Header.jsx** - Header component
- **Sidebar.jsx** - Sidebar component

---

## Profile Module (5 components)

### Profile Components
- **ProfileHeader.jsx** - Profile header
- **ProfileDetails.jsx** - Profile details
- **ProfileEducation.jsx** - Education section
- **ProfileExperience.jsx** - Experience section
- **SecurityPasswordForm.jsx** - Security password form

---

## Academics Module (4 components)

### Academic Components
- **DegreeSelector.jsx** - Degree selector
- **DepartmentSelector.jsx** - Department selector
- **CollegeSelector.jsx** - College selector
- **GraduationYearInput.jsx** - Graduation year input

---

## Common Module (17 components)

### Common UI Components
- **Logo.jsx** - Logo component
- **Avatar.jsx** - Avatar component
- **LoadingSpinner.jsx** - Loading spinner
- **Button.jsx** - Button component
- **Input.jsx** - Input component
- **Modal.jsx** - Modal component
- **Card.jsx** - Card component
- **Badge.jsx** - Badge component
- **Tooltip.jsx** - Tooltip component
- **SupportPageHeader.jsx** - Support page header
- **FeedbackWidget.jsx** - Feedback widget
- **ConfirmationDialog.jsx** - Confirmation dialog
- **DeleteConfirmationDialog.jsx** - Delete confirmation dialog
- **LeaveConfirmationDialog.jsx** - Leave confirmation dialog
- **EmptyState.jsx** - Empty state component
- **ErrorBoundary.jsx** - Error boundary
- **Pagination.jsx** - Pagination component

---

## Forms Module (2 components)

### Form Components
- **FormBuilder.jsx** - Form builder
- **FormValidator.jsx** - Form validator

---

## Guards Module (1 component)

### Route Guards
- **ApprovedGuard.jsx** - Approved user guard

---

## Shared Module (8 components)

### Shared Components
- **showSuccess.js** - Success toast helper
- **showError.js** - Error toast helper
- **ConfirmationDialog.jsx** - Confirmation dialog (shared)
- **DeleteConfirmationDialog.jsx** - Delete confirmation (shared)
- **LeaveConfirmationDialog.jsx** - Leave confirmation (shared)
- **LoadingState.jsx** - Loading state
- **ErrorState.jsx** - Error state
- **EmptyState.jsx** - Empty state (shared)

---

## UI Module (9 components)

### UI Components
- **Button.jsx** - Button (UI variant)
- **Input.jsx** - Input (UI variant)
- **Select.jsx** - Select component
- **Checkbox.jsx** - Checkbox component
- **Radio.jsx** - Radio component
- **Toggle.jsx** - Toggle switch
- **DatePicker.jsx** - Date picker
- **TimePicker.jsx** - Time picker
- **FileUpload.jsx** - File upload

---

## Feature Gates & Permissions

- **FeatureGate.jsx** - Feature gate component
- **PermissionGate.js** - Permission gate component
- **LockedMessage.jsx** - Locked message component

---

## Registration Module (2 components)

### Registration Components
- **RegistrationFlow.jsx** - Registration flow
- **RegistrationSteps.jsx** - Registration steps

---

## User Module (1 component)

### User Components
- **UserAvatar.jsx** - User avatar

---

## Feedback Module (2 components)

### Feedback Components
- **FeedbackForm.jsx** - Feedback form
- **FeedbackButton.jsx** - Feedback button

---

## QATools Module (1 component)

### QA Tools
- **TestHelper.jsx** - Test helper component

---

## Standalone Pages (21 pages in /pages directory)

### Page Components
- **AboutPage.js** - About page
- **ContactUs.js** - Contact page
- **EventsPage.js** - Events page wrapper
- **GroupsPage.js** - Groups page wrapper
- **JobsPage.jsx** - Jobs page
- **MentorshipInfo.jsx** - Mentorship info page
- **HelpCenter.js** - Help center
- **PrivacyPolicy.js** - Privacy policy
- **TermsOfService.js** - Terms of service
- **TermsPage.js** - Terms page (alternate)
- **UserProfilePage.js** - User profile page (admin view)
- **GroupManage.jsx** - Group management page
- **AdminGroupsPage.jsx** - Admin groups page
- **Profile/Security.jsx** - Security settings
- **Settings/NotificationSettings.jsx** - Notification settings
- **mentorship/FindMentorsPage.jsx** - Find mentors page
- **mentorship/MyMentorshipPage.jsx** - My mentorship page
- **mentorship/MyRequestsPage.jsx** - My requests page
- **mentorship/RequestsToMePage.jsx** - Requests to me page

---

## Component Count Summary

| Module | Component Count |
|--------|-----------------|
| Admin | 37 |
| Auth | 25 |
| Events | 20 |
| Jobs | 37 |
| Mentorship | 41 |
| Messages | 12 |
| Notifications | 12 |
| Directory | 14 |
| Groups | 4 |
| Companies | 3 |
| Dashboard | 5 |
| Landing | 3 |
| Layout | 3 |
| Profile | 5 |
| Academics | 4 |
| Common | 17 |
| Forms | 2 |
| Guards | 1 |
| Shared | 8 |
| UI | 9 |
| Feature Gates | 3 |
| Registration | 2 |
| User | 1 |
| Feedback | 2 |
| QATools | 1 |
| **Pages** | 21 |
| **Total** | **273+** |

---

## Component Types by Technology

| Technology | Count |
|------------|-------|
| JavaScript (.js) | 200+ |
| JSX (.jsx) | 50+ |
| TypeScript (.tsx) | 5+ |
| CSS (.css) | 2+ |

---

## Reusable Component Patterns

### Card Components
- JobCard, EventCard, AlumniProfileCard, MentorMatchCard
- Used for displaying item summaries in lists

### Modal Components
- EditUserModal, UserDetailsModal, RejectUserModal, ContentDetailsModal
- Used for editing/viewing details in overlays

### Form Components
- Profile, CreateEvent, PostJob, MentorRegistrationForm
- Used for data entry with validation

### List Components
- EventsList, JobsList, GroupsList, DirectoryPage
- Used for displaying collections with filters

### Status Components
- MentorshipStatusChip, UserStatusBadge, NotificationBadge
- Used for displaying status indicators

### Guard Components
- ProtectedRoute, ApprovedGuard, RequireCompleteProfile
- Used for route protection and access control
