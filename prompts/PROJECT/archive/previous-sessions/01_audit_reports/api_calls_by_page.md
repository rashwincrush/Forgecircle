# API Calls by Page - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05  
**Total API Files:** 14  
**Total Endpoints:** 100+

---

## API Module Overview

| API File | Purpose | Key Functions |
|----------|---------|---------------|
| `admin.js` | Admin profile approval RPCs | `adminUpdateProfileApproval`, `adminListProfilesForApproval`, `adminCountProfilesForApproval`, `adminGetProfileApprovalAudit` |
| `adminUsers.js` | Admin user management | `adminUsersUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete`, `adminUsersPurgeData`, `adminUsersDeleteAuthUser` |
| `groups.js` | Groups management | `createGroup`, `fetchGroups`, `joinGroup`, `approveGroupMember`, `rejectGroupMember`, `setMemberRoleRpc`, `removeMemberRpc`, `leaveGroupRpc`, `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `deleteGroupRpc` |
| `jobs.js` | Jobs feed and details | `fetchJobsFeed`, `fetchJobById`, `fetchExpiredJobsAdmin`, `fetchMyExpiredJobs` |
| `mentorshipApi.js` | Mentorship operations | `createMentorshipRequest`, `endAllMentorshipsWithUser`, `fullDisconnectFromUser`, `cancelMentorshipRequest`, `respondToMentorshipRequest`, `endMentorshipRelationship`, `openMentorshipChat`, `blockUser`, `scheduleMentorshipSession`, `updateMeetingLink`, `checkSchedulingConflicts` |
| `notifications.js` | Notifications | `fetchNotifications`, `markOneRead`, `markOneUnread`, `markAllRead`, `subscribeMyNotifications` |
| `comments.js` | Comments on posts | `createComment`, `updateComment`, `deleteComment` |
| `dm.js` | Direct messages | `createThread`, `sendMessage`, `fetchThreads`, `fetchMessages` |
| `emailTemplates.js` | Email templates | `fetchTemplates`, `createTemplate`, `updateTemplate`, `deleteTemplate` |
| `keys.ts` | API keys management | `getKeys`, `createKey`, `revokeKey` |

---

## Pages and Their API Calls

### Public Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `HomePage.jsx` | None | - | - |
| `AboutPage.js` | None | - | - |
| `ContactUs.js` | None (WhatsApp URL) | - | - |
| `HelpCenter.js` | None | - | - |
| `PrivacyPolicy.js` | None | - | - |
| `TermsOfService.js` | None | - | - |

### Auth Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `Login.js` | `supabase.auth.signInWithPassword` | `auth.users` | READ (auth) |
| `Register.js` | `supabase.auth.signUp` | `auth.users`, `profiles` | CREATE (auth + profile) |
| `EnhancedRegister.js` | `supabase.auth.signUp`, `profiles.insert` | `auth.users`, `profiles` | CREATE (auth + profile) |
| `ForgotPassword.js` | `supabase.auth.resetPasswordForEmail` | `auth.users` | UPDATE (auth) |
| `UpdatePassword.js` | `supabase.auth.updateUser` | `auth.users` | UPDATE (auth) |
| `VerifyEmailPage.js` | `supabase.auth.verifyOtp` | `auth.users` | UPDATE (auth) |
| `AuthCallback.js` | `supabase.auth.getSession` | `auth.users` | READ (auth) |
| `TwoFactorAuth.js` | `supabase.auth.mfa` | `auth.mfa_factors` | CREATE/READ (auth) |

### Profile Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `Profile.js` | `profiles.select`, `profiles.update`, `degrees.select`, `degrees.update`, `avatar.upload` | `profiles`, `degrees`, `storage.avatars` | READ/UPDATE |
| `ProfileCompletion.jsx` | `profiles.select`, `profiles.update` | `profiles` | READ/UPDATE |
| `Profile/Security.jsx` | `profiles.select`, `profiles.update`, `security_questions.select`, `security_questions.update`, `user_data_exports.select`, `user_data_exports.insert`, `request_my_data_export`, `get_my_export_download_url` | `profiles`, `security_questions`, `user_data_exports` | READ/UPDATE/CREATE |
| `Settings/NotificationSettings.jsx` | `v_notification_prefs.select`, `notification_preferences.upsert`, `profiles.select`, `profiles.update` | `v_notification_prefs`, `notification_preferences`, `profiles` | READ/UPSERT/UPDATE |

### Directory Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `DirectoryPage.jsx` | `directory_profiles_public.select`, `connections.select`, `connections.insert` | `directory_profiles_public`, `connections` | READ/CREATE |
| `AlumniProfile.jsx` | `directory_profiles_public.select`, `connections.select`, `connections.insert`, `connections.update`, `contact_info.select` | `directory_profiles_public`, `connections`, `contact_info` | READ/CREATE/UPDATE |
| `UserProfilePage.js` | `directory_profiles_public.select`, `adminUsersUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete`, `adminUsersPurgeData`, `adminUsersDeleteAuthUser` | `directory_profiles_public`, `profiles` | READ/UPDATE (via RPCs) |

### Jobs Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `JobsPage.jsx` | `get_jobs_public_v5` (RPC), `get_expired_jobs_admin` (RPC), `get_my_expired_jobs` (RPC) | `jobs`, `companies` | READ |
| `JobDetails.js` | `get_job_details` (RPC), `job_applications.select`, `job_applications.insert` | `jobs`, `companies`, `job_applications` | READ/CREATE |
| `PostJob.js` | `jobs.insert`, `companies.select` | `jobs`, `companies` | CREATE/READ |
| `EditJob.js` | `jobs.select`, `jobs.update` | `jobs` | READ/UPDATE |
| `ApplicationTracking.js` | `job_applications.select` | `job_applications` | READ |
| `ManageJobApplications.js` | `job_applications.select`, `job_applications.update`, `profiles.select` | `job_applications`, `profiles` | READ/UPDATE |
| `JobApplicationStatus.js` | `job_applications.select` | `job_applications` | READ |
| `JobAlerts.js` | `job_alerts.select`, `job_alerts.insert`, `job_alerts.update`, `jobs.select` | `job_alerts`, `jobs` | READ/CREATE/UPDATE |
| `CompanyTeamManagement.js` | `companies.select`, `companies.update` | `companies` | READ/UPDATE |
| `PublicCompanyProfile.jsx` | `companies.select`, `jobs.select` | `companies`, `jobs` | READ |

### Events Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `EventsPage.js` (wrapper) | Routes to sub-components | - | - |
| `EventsList.js` | `events.select` | `events` | READ |
| `CreateEvent.js` | `events.insert` | `events` | CREATE |
| `EditEvent.js` | `events.select`, `events.update` | `events` | READ/UPDATE |
| `EventDetail.js` | `events.select`, `event_attendees.select`, `event_attendees.insert`, `event_attendees.update` | `events`, `event_attendees` | READ/CREATE/UPDATE |
| `EventFeedback.js` | `event_feedback.insert` | `event_feedback` | CREATE |
| `EventFeedbackDashboard.js` | `event_feedback.select` | `event_feedback` | READ |
| `EventModerationPanel.jsx` | `events.select`, `events.update` | `events` | READ/UPDATE |
| `MyRegistrationsList.js` | `event_attendees.select` | `event_attendees` | READ |

### Groups Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `GroupsPage.js` (wrapper) | Routes to sub-components | - | - |
| `GroupsList.js` | `list_groups_for_current_user` (RPC) or `groups.select` | `groups` | READ |
| `CreateGroup.js` | `create_group_and_add_admin` (RPC) | `groups`, `group_members` | CREATE |
| `GroupDetail.js` | `groups.select`, `group_members.select`, `group_members.insert`, `group_posts.select`, `group_posts.insert`, `group_comments.select`, `group_comments.insert` | `groups`, `group_members`, `group_posts`, `group_comments` | READ/CREATE |
| `GroupManage.jsx` | `fetchGroupDetails`, `updateGroupDetails`, `fetchGroupMembers`, `getMyGroupMembership`, `listPendingMembers`, `approveGroupMember`, `rejectGroupMember`, `setMemberRoleRpc`, `removeMemberRpc`, `inviteMemberByEmail`, `leaveGroupRpc`, `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `setAlumniOnly` | `groups`, `group_members`, `group_invitations` | READ/UPDATE/CREATE/DELETE (via RPCs) |
| `AdminGroupsPage.jsx` | `groups.select`, `approveGroupRpc`, `rejectGroupRpc`, `archiveGroupRpc`, `deleteGroupRpc` | `groups` | READ/UPDATE/DELETE (via RPCs) |
| `CommentsThread.jsx` | `group_comments.select`, `group_comments.insert`, `group_comments.update`, `group_comments.delete` | `group_comments` | READ/CREATE/UPDATE/DELETE |

### Mentorship Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `MentorshipInfo.jsx` | None | - | - |
| `FindMentorsPage.jsx` | `get_mentors_for_current_mentee` (RPC) | `v_mentors_public` | READ |
| `MyMentorshipPage.jsx` | `mentorship_relationships.select`, `mentorship_requests.select` | `mentorship_relationships`, `mentorship_requests` | READ |
| `MyRequestsPage.jsx` | `mentorship_requests.select` | `mentorship_requests` | READ |
| `RequestsToMePage.jsx` | `mentorship_requests.select` | `mentorship_requests` | READ |
| `MentorProfile.js` | `v_mentors_public.select`, `mentorship_request_create` (RPC) | `v_mentors_public`, `mentorship_requests` | READ/CREATE |
| `MentorRegistrationForm.js` | `profiles.update` | `profiles` | UPDATE |
| `BecomeMentorForm.js` | `profiles.update` | `profiles` | UPDATE |
| `MenteeRegistrationForm.js` | `profiles.update` | `profiles` | UPDATE |
| `ScheduleSession.jsx` | `schedule_mentorship_video_session` (RPC), `update_mentorship_meeting_link` (RPC), `checkSchedulingConflicts` | `mentorship_requests` | CREATE/UPDATE/READ |
| `SessionDetails.jsx` | `mentorship_requests.select` | `mentorship_requests` | READ |

### Messages Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `MessagingSystem.js` | `dm_threads.select`, `dm_threads.insert`, `dm_participants.select`, `dm_participants.insert`, `dm_messages.select`, `dm_messages.insert` | `dm_threads`, `dm_participants`, `dm_messages` | READ/CREATE |
| `ChatWindow.js` | `dm_messages.select`, `dm_messages.insert` | `dm_messages` | READ/CREATE |
| `ConversationList.js` | `dm_threads.select` | `dm_threads` | READ |
| `NewConversationModal.js` | `dm_threads.insert`, `dm_participants.insert` | `dm_threads`, `dm_participants` | CREATE |

### Notifications Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `NotificationsPage.jsx` | `notifications.select`, `mark_notification_read` (RPC), `mark_notification_unread` (RPC), `mark_all_notifications_read` (RPC) | `notifications` | READ/UPDATE |
| `NotificationCenter.jsx` | `notifications.select` | `notifications` | READ |

### Admin Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `AdminUsersPage.jsx` | `adminListProfilesForApproval`, `adminCountProfilesForApproval`, `adminUpdateProfileApproval`, `adminUsersToggleActive`, `adminUsersSoftDelete` | `profiles` | READ/UPDATE (via RPCs) |
| `Analytics.js` | Various analytics RPCs | Multiple views | READ |
| `ActivityLogs.js` | `activity_events.select`, `admin_actions.select` | `activity_events`, `admin_actions` | READ |
| `AdminSettings.js` | Settings RPCs | `app_settings` | READ/UPDATE |
| `CSVImportExport.js` | CSV import/export RPCs | Multiple tables | READ/CREATE |
| `DataTools.jsx` | Data validation RPCs | Multiple tables | READ |
| `DataVerificationDashboard.jsx` | Data verification RPCs | Multiple tables | READ |
| `EventFeedbackReport.js` | `event_feedback.select` | `event_feedback` | READ |
| `FeedbackReport.js` | `user_feedback.select` | `user_feedback` | READ |
| `MentorsTab.jsx` | `profiles.select`, `adminUpdateMentorStatus` | `profiles` | READ/UPDATE |
| `UserApprovalDashboard.js` | `adminListProfilesForApproval` | `profiles` | READ |
| `UserManagement.js` | `profiles.select`, `profiles.update` | `profiles` | READ/UPDATE |
| `ContentApproval.js` | Content approval RPCs | Multiple tables | READ/UPDATE |
| `EmailTemplateManager.jsx` | `email_templates.select`, `email_templates.insert`, `email_templates.update`, `email_templates.delete` | `email_templates` | READ/CREATE/UPDATE/DELETE |
| `EmailTemplateEditor.jsx` | `email_templates.select`, `email_templates.insert`, `email_templates.update` | `email_templates` | READ/CREATE/UPDATE |
| `AdminNarrativeCard.jsx` | Admin insights RPCs | Multiple views | READ |

### Dashboard Pages

| Page | API Calls | Tables/Views | Operations |
|------|-----------|--------------|------------|
| `AlumniDashboard.jsx` | `profiles.select`, `notifications.select`, activity stats RPCs | `profiles`, `notifications` | READ |
| `AdminDashboard.jsx` | `profiles.select`, `notifications.select`, admin stats RPCs | `profiles`, `notifications` | READ |
| `MyGroupsWidget.jsx` | `list_groups_for_current_user` (RPC) | `groups` | READ |

---

## RPC Functions by Category

### Admin RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `admin_update_profile_approval` | Approve/reject/block user profile | UserProfilePage, AdminUsersPage |
| `admin_list_profiles_for_approval` | List profiles for approval queue | AdminUsersPage, UserApprovalDashboard |
| `admin_count_profiles_for_approval` | Count profiles for pagination | AdminUsersPage |
| `admin_get_profile_approval_audit` | Get approval audit history | UserProfilePage |
| `admin_users_toggle_active` | Block/unblock user | UserProfilePage |
| `admin_users_soft_delete` | Soft delete user | UserProfilePage |
| `admin_users_purge_data` | Purge user data | UserProfilePage |
| `admin_users_delete_auth_user` | Delete auth user | UserProfilePage |

### Groups RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `create_group_and_add_admin` | Create group and add creator as admin | CreateGroup |
| `list_groups_for_current_user` | List groups visible to user | GroupsList |
| `list_groups_for_current_user_paged` | Paged group listing | GroupsList |
| `join_group` | Join a group (public or request private) | GroupDetail |
| `invite_member_by_email` | Invite member by email | GroupManage |
| `list_pending_members` | List pending join requests | GroupManage |
| `approve_group_member` | Approve pending member | GroupManage |
| `reject_group_member` | Reject pending member | GroupManage |
| `set_member_role` | Promote/demote member | GroupManage |
| `remove_member` | Remove member from group | GroupManage |
| `leave_group` | Leave group | GroupManage |
| `approve_group` | Approve group (site admin) | GroupManage, AdminGroupsPage |
| `reject_group` | Reject group (site admin) | GroupManage, AdminGroupsPage |
| `archive_group` | Archive group | GroupManage, AdminGroupsPage |
| `delete_group_secure` | Permanently delete group (super admin) | AdminGroupsPage |
| `set_group_alumni_only` | Set alumni-only flag | GroupManage |
| `update_group_avatar` | Update group avatar | GroupManage |
| `cancel_group_join_request` | Cancel pending join request | GroupDetail |
| `accept_group_invite` | Accept group invite | GroupDetail |
| `reject_group_invite` | Reject group invite | GroupDetail |
| `cancel_group_invite` | Cancel group invite | GroupManage |

### Jobs RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `get_jobs_public_v5` | Get public jobs feed | JobsPage |
| `get_job_details` | Get single job details | JobDetails |
| `get_expired_jobs_admin` | Get expired jobs (admin) | JobsPage |
| `get_my_expired_jobs` | Get my expired jobs (employer) | JobsPage |

### Mentorship RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `get_mentors_for_current_mentee` | Get mentors for current mentee | FindMentorsPage |
| `mentorship_request_create` | Create mentorship request | MentorProfile |
| `mentorship_request_cancel` | Cancel mentorship request | MyRequestsPage |
| `mentorship_request_respond` | Accept/reject mentorship request | RequestsToMePage |
| `mentorship_relationship_end` | End mentorship relationship | MyMentorshipPage |
| `mentorship_end_all_between` | End all mentorships with user | MyMentorshipPage |
| `mentorship_full_disconnect` | Full disconnect from user | MyMentorshipPage |
| `mentorship_open_chat` | Open chat for mentorship | MyMentorshipPage |
| `user_block` | Block user | MyMentorshipPage |
| `schedule_mentorship_video_session` | Schedule video session | ScheduleSession |
| `update_mentorship_meeting_link` | Update meeting link | ScheduleSession |

### Notifications RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `mark_notification_read` | Mark notification as read | NotificationsPage |
| `mark_notification_unread` | Mark notification as unread | NotificationsPage |
| `mark_all_notifications_read` | Mark all notifications as read | NotificationsPage |

### Data Export RPCs

| RPC Name | Purpose | Called From |
|----------|---------|-------------|
| `request_my_data_export` | Request data export | Security |
| `get_my_export_download_url` | Get export download URL | Security |

---

## Direct Table Access (Non-RPC)

### Tables Accessed Directly

| Table | Pages | Operations |
|-------|-------|------------|
| `profiles` | Profile, ProfileCompletion, Directory, Admin | READ/UPDATE |
| `degrees` | Profile | READ/UPDATE |
| `directory_profiles_public` | Directory, UserProfilePage | READ |
| `connections` | Directory, AlumniProfile | READ/CREATE/UPDATE |
| `contact_info` | AlumniProfile | READ |
| `jobs` | PostJob, EditJob, JobAlerts | CREATE/READ/UPDATE |
| `companies` | PostJob, JobAlerts, CompanyTeamManagement | READ/UPDATE |
| `job_applications` | JobDetails, ApplicationTracking, ManageJobApplications | READ/CREATE/UPDATE |
| `job_alerts` | JobAlerts | READ/CREATE/UPDATE |
| `events` | EventsList, CreateEvent, EditEvent, EventDetail, EventModerationPanel | READ/CREATE/UPDATE |
| `event_attendees` | EventDetail, MyRegistrationsList | READ/CREATE/UPDATE |
| `event_feedback` | EventFeedback, EventFeedbackDashboard | READ/CREATE |
| `groups` | GroupsList, AdminGroupsPage | READ |
| `group_members` | GroupDetail | READ/CREATE |
| `group_posts` | GroupDetail | READ/CREATE |
| `group_comments` | GroupDetail, CommentsThread | READ/CREATE/UPDATE/DELETE |
| `group_invitations` | GroupManage | READ/CREATE |
| `mentorship_relationships` | MyMentorshipPage | READ |
| `mentorship_requests` | MyMentorshipPage, MyRequestsPage, RequestsToMePage, ScheduleSession | READ |
| `v_mentors_public` | FindMentorsPage, MentorProfile | READ |
| `dm_threads` | MessagingSystem, ConversationList, NewConversationModal | READ/CREATE |
| `dm_participants` | MessagingSystem, NewConversationModal | READ/CREATE |
| `dm_messages` | MessagingSystem, ChatWindow | READ/CREATE |
| `notifications` | NotificationsPage, NotificationCenter | READ |
| `notification_preferences` | NotificationSettings | UPSERT |
| `v_notification_prefs` | NotificationSettings | READ |
| `security_questions` | Security | READ/UPDATE |
| `user_data_exports` | Security | READ/CREATE |
| `email_templates` | EmailTemplateManager, EmailTemplateEditor | READ/CREATE/UPDATE/DELETE |
| `activity_events` | ActivityLogs | READ |
| `admin_actions` | ActivityLogs | READ |
| `user_feedback` | FeedbackReport | READ |

---

## API Call Patterns by Feature

### Authentication Flow
1. **Login:** `supabase.auth.signInWithPassword` → Get session → Redirect to dashboard
2. **Register:** `supabase.auth.signUp` → Insert to `profiles` → Verify email → Redirect to complete profile
3. **Password Reset:** `supabase.auth.resetPasswordForEmail` → User clicks link → `supabase.auth.updateUser`

### Profile Management
1. **Load Profile:** `profiles.select` → Display form
2. **Update Profile:** `profiles.update` → Show success toast
3. **Upload Avatar:** Upload to storage → Update `profiles.avatar_url`
4. **Export Data:** `request_my_data_export` → Poll for status → `get_my_export_download_url`

### Directory & Connections
1. **Browse Directory:** `directory_profiles_public.select` with filters
2. **View Profile:** `directory_profiles_public.select` by ID + `connections.select` to check status
3. **Send Request:** `connections.insert` (status: pending)
4. **Accept Request:** `connections.update` (status: accepted)
5. **View Contact:** `contact_info.select` (if permission granted)

### Jobs Flow
1. **Browse Jobs:** `get_jobs_public_v5` RPC with filters
2. **View Job:** `get_job_details` RPC
3. **Apply:** `job_applications.insert`
4. **Post Job:** `jobs.insert` + `companies.select` (if new company)
5. **Manage Applications:** `job_applications.select` + `job_applications.update` (accept/reject)

### Events Flow
1. **Browse Events:** `events.select`
2. **View Event:** `events.select` + `event_attendees.select` (check registration)
3. **Register:** `event_attendees.insert`
4. **Create Event:** `events.insert` (admin only)
5. **Submit Feedback:** `event_feedback.insert`

### Groups Flow
1. **Browse Groups:** `list_groups_for_current_user` RPC
2. **View Group:** `groups.select` + `group_members.select`
3. **Join Group:** `join_group` RPC (returns 'active' or 'pending')
4. **Create Group:** `create_group_and_add_admin` RPC
5. **Manage Members:** `listPendingMembers` → `approveGroupMember` / `rejectGroupMember` / `setMemberRoleRpc` / `removeMemberRpc`
6. **Post Content:** `group_posts.insert` + `group_comments.insert`

### Mentorship Flow
1. **Find Mentors:** `get_mentors_for_current_mentee` RPC
2. **View Mentor:** `v_mentors_public.select`
3. **Send Request:** `mentorship_request_create` RPC
4. **Respond to Request:** `mentorship_request_respond` RPC
5. **Open Chat:** `mentorship_open_chat` RPC
6. **Schedule Session:** `schedule_mentorship_video_session` RPC
7. **End Relationship:** `mentorship_relationship_end` RPC

### Messages Flow
1. **View Threads:** `dm_threads.select` with participants
2. **View Messages:** `dm_messages.select` for thread
3. **Send Message:** `dm_messages.insert`
4. **New Conversation:** `dm_threads.insert` + `dm_participants.insert`

### Notifications Flow
1. **Fetch Notifications:** `notifications.select` with pagination
2. **Mark Read:** `mark_notification_read` RPC
3. **Mark All Read:** `mark_all_notifications_read` RPC
4. **Subscribe:** Realtime subscription to `notifications` table

---

## Security Notes

### RPC vs Direct Table Access
- **RPCs (Preferred):** Most mutations use SECURITY DEFINER RPCs for proper RLS enforcement and business logic
- **Direct Access:** Some reads use direct table access with RLS policies
- **Supabase Auth:** Authentication operations use Supabase Auth client

### RLS Enforcement
- All tables have RLS enabled
- RPCs bypass RLS but implement their own security checks
- Direct table access is filtered by RLS policies based on user role

### Input Validation
- API functions perform basic validation
- Database constraints enforce data integrity
- RPCs include additional business logic validation

---

## API Call Frequency by Page

| Page | API Calls (Load) | API Calls (Actions) | Total |
|------|------------------|---------------------|-------|
| Dashboard | 3-5 | 0 | 3-5 |
| Profile | 2-3 | 2-4 | 4-7 |
| Directory | 1-2 | 1-2 | 2-4 |
| Jobs | 1-2 | 1-3 | 2-5 |
| Events | 1-2 | 1-2 | 2-4 |
| Groups | 1-3 | 2-5 | 3-8 |
| Mentorship | 1-2 | 1-3 | 2-5 |
| Messages | 2-3 | 1-2 | 3-5 |
| Notifications | 1 | 1-2 | 2-3 |
| Admin Users | 2-3 | 2-4 | 4-7 |
| Admin Groups | 1-2 | 2-3 | 3-5 |

---

## Summary

- **Total API Files:** 14
- **Total RPC Functions:** 50+
- **Total Tables Accessed:** 30+
- **Pages with API Calls:** 40+
- **Pages without API Calls:** 5 (static pages)
- **Most API-Intensive Pages:** GroupManage, AdminUsersPage, PostJob
- **Least API-Intensive Pages:** AboutPage, ContactUs, HelpCenter (static)
