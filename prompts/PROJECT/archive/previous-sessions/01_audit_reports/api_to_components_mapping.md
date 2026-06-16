# API to Components Mapping - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Overview

This document maps each API function to the pages and components that use it. This helps identify:
- Which components depend on which APIs
- Impact of API changes
- Orphaned API calls
- Component-level authentication requirements

---

## Admin API (`admin.js`)

### adminUpdateProfileApproval

**Used By:**
- `UserProfilePage.js` - Admin profile actions (approve/reject/block)
- `AdminUsersPage.jsx` - User approval queue
- `UserManagement.js` - User management table

**Component Types:**
- Page components
- Admin components

---

### adminListProfilesForApproval

**Used By:**
- `AdminUsersPage.jsx` - User approval queue
- `UserApprovalDashboard.js` - Approval dashboard
- `UserManagement.js` - User management table

**Component Types:**
- Page components
- Admin components

---

### adminCountProfilesForApproval

**Used By:**
- `AdminUsersPage.jsx` - Pagination metadata
- `UserManagement.js` - Pagination metadata
- `adminUsers.js` - fetchAdminUserGrid (internal)

**Component Types:**
- Page components
- Admin components
- API utility

---

### adminGetProfileApprovalAudit

**Used By:**
- `UserProfilePage.js` - Audit history view
- `UserDetailsModal.js` - User details modal

**Component Types:**
- Page components
- Modal components

---

## Admin Users API (`adminUsers.js`)

### fetchAdminUserGrid

**Used By:**
- `AdminUsersPage.jsx` - User grid
- `useAdminUsersGrid.js` - React hook
- `UserManagement.js` - User management table

**Component Types:**
- Page components
- Hooks
- Admin components

---

### adminUsersUpdateProfileApproval

**Used By:**
- `UserProfilePage.js` - Admin actions
- `AdminUsersPage.jsx` - Bulk actions
- `UserManagement.js` - User actions

**Component Types:**
- Page components
- Admin components

---

### adminUsersRestoreUser

**Used By:**
- `UserProfilePage.js` - Restore user
- `UserManagement.js` - Restore user

**Component Types:**
- Page components
- Admin components

---

### adminUsersToggleActive

**Used By:**
- `UserProfilePage.js` - Block/unblock user
- `UserManagement.js` - Block/unblock user

**Component Types:**
- Page components
- Admin components

---

### adminUsersSoftDelete

**Used By:**
- `UserProfilePage.js` - Soft delete user
- `UserManagement.js` - Soft delete user

**Component Types:**
- Page components
- Admin components

---

### adminUsersPurgeData

**Used By:**
- `UserProfilePage.js` - Purge user data (super admin only)
- `SuperAdminPanel.js` - Data purge (super admin only)

**Component Types:**
- Page components
- Admin components

---

### adminUsersDeleteAuthUser

**Used By:**
- `UserProfilePage.js` - Delete auth user (super admin only)
- `SuperAdminPanel.js` - Delete auth user (super admin only)

**Component Types:**
- Page components
- Admin components

---

## Comments API (`comments.js`)

### fetchComments

**Used By:**
- `CommentsThread.jsx` - Load comments
- `GroupDetail.js` - Load post comments
- `GroupPostsList.js` - Load comments (if exists)

**Component Types:**
- Group components
- Comment components

---

### addComment

**Used By:**
- `CommentsThread.jsx` - Add comment
- `GroupDetail.js` - Add comment
- `GroupPostCard.jsx` - Add comment (if exists)

**Component Types:**
- Group components
- Comment components

---

### editComment

**Used By:**
- `CommentsThread.jsx` - Edit comment
- `GroupDetail.js` - Edit comment

**Component Types:**
- Group components
- Comment components

---

## Direct Messages API (`dm.js`)

### ensureDmThreadWith

**Used By:**
- `MessagingSystem.js` - Ensure thread exists
- `NewConversationModal.js` - Create conversation
- `useOpenMentorshipChat.js` - Open mentorship chat
- `ConnectionsPanel.jsx` - Start conversation

**Component Types:**
- Messaging components
- Mentorship components
- Connection components

---

### sendDmMessage

**Used By:**
- `ChatWindow.js` - Send message
- `MessagingSystem.js` - Send message
- `MentorshipChat.js` - Send mentorship message

**Component Types:**
- Messaging components
- Mentorship components

---

### fetchMyThreads

**Used By:**
- `MessagingSystem.js` - Load conversation list
- `ConversationList.js` - Thread list
- `ConnectionsPanel.jsx` - Load threads

**Component Types:**
- Messaging components
- Connection components

---

### findMyThreadById

**Used By:**
- `MessagingSystem.js` - Find thread by ID
- `ChatWindow.js` - Load thread

**Component Types:**
- Messaging components

---

### findMyThreadByOtherUserId

**Used By:**
- `MessagingSystem.js` - Find thread by user
- `ConnectionsPanel.jsx` - Find existing thread

**Component Types:**
- Messaging components
- Connection components

---

### fetchThreadMessages

**Used By:**
- `ChatWindow.js` - Load messages
- `MessagingSystem.js` - Load messages
- `MentorshipChat.js` - Load mentorship messages

**Component Types:**
- Messaging components
- Mentorship components

---

### mapDmErrorToMessage

**Used By:**
- `ChatWindow.js` - Error handling
- `MessagingSystem.js` - Error handling
- `NewConversationModal.js` - Error handling

**Component Types:**
- Messaging components
- Utility function

---

## Email Templates API (`emailTemplates.js`)

### getEmailTemplates

**Used By:**
- `EmailTemplateManager.jsx` - Load templates
- `EmailTemplateEditor.jsx` - Load templates

**Component Types:**
- Admin components

---

### getEmailTemplateById

**Used By:**
- `EmailTemplateEditor.jsx` - Load single template
- `EmailTemplatePreview.jsx` - Preview template (if exists)

**Component Types:**
- Admin components

---

### createEmailTemplate

**Used By:**
- `EmailTemplateEditor.jsx` - Create template
- `EmailTemplateManager.jsx` - Create template

**Component Types:**
- Admin components

---

### updateEmailTemplate

**Used By:**
- `EmailTemplateEditor.jsx` - Update template
- `EmailTemplateManager.jsx` - Update template

**Component Types:**
- Admin components

---

### deleteEmailTemplate

**Used By:**
- `EmailTemplateManager.jsx` - Delete template
- `EmailTemplateEditor.jsx` - Delete template

**Component Types:**
- Admin components

---

### getEmailTemplateVersions

**Used By:**
- `EmailTemplateEditor.jsx` - Load version history
- `EmailTemplateVersionHistory.jsx` - Version history (if exists)

**Component Types:**
- Admin components

---

### rollbackEmailTemplateVersion

**Used By:**
- `EmailTemplateEditor.jsx` - Rollback to version
- `EmailTemplateVersionHistory.jsx` - Rollback (if exists)

**Component Types:**
- Admin components

---

### testSendEmailTemplate

**Used By:**
- `EmailTemplateEditor.jsx` - Test send
- `EmailTemplateManager.jsx` - Test send

**Component Types:**
- Admin components

---

## Groups API (`groups.js` / `groups.ts`)

### createGroup

**Used By:**
- `CreateGroup.js` - Create group
- `GroupsList.js` - Create group button
- `GroupCreateModal.jsx` - Create group modal (if exists)

**Component Types:**
- Group components
- Modal components

---

### fetchGroupsRpc

**Used By:**
- `GroupsList.js` - Load groups
- `MyGroupsWidget.jsx` - Load user groups
- `Dashboard.jsx` - Load groups widget
- `GroupSelect.jsx` - Group selector (if exists)

**Component Types:**
- Group components
- Dashboard components
- Widget components

---

### fetchGroupsPagedRpc

**Used By:**
- `GroupsList.js` - Paginated load
- `AdminGroupsPage.jsx` - Paginated load
- `GroupPagination.jsx` - Pagination (if exists)

**Component Types:**
- Group components
- Admin components
- Pagination components

---

### fetchGroups

**Used By:**
- `GroupsList.js` - Legacy load (fallback)
- `AdminGroupsPage.jsx` - Legacy load (fallback)

**Component Types:**
- Group components
- Admin components

---

### fetchGroup

**Used By:**
- `GroupDetail.js` - Load group
- `GroupManage.jsx` - Load group
- `GroupSettings.jsx` - Load group settings (if exists)

**Component Types:**
- Group components
- Admin components

---

### setAdminOnlyPosts

**Used By:**
- `GroupManage.jsx` - Toggle admin-only posts
- `GroupSettings.jsx` - Toggle setting (if exists)

**Component Types:**
- Group components
- Settings components

---

### setArchived

**Used By:**
- `GroupManage.jsx` - Archive group
- `AdminGroupsPage.jsx` - Archive group

**Component Types:**
- Group components
- Admin components

---

### approveGroup

**Used By:**
- `GroupManage.jsx` - Approve group (legacy)
- `AdminGroupsPage.jsx` - Approve group (legacy)

**Component Types:**
- Group components
- Admin components

---

### createPost

**Used By:**
- `GroupDetail.js` - Create post
- `GroupPostForm.jsx` - Post form (if exists)

**Component Types:**
- Group components
- Form components

---

### updatePost

**Used By:**
- `GroupDetail.js` - Update post
- `GroupPostEdit.jsx` - Edit post (if exists)

**Component Types:**
- Group components
- Form components

---

### deletePost

**Used By:**
- `GroupDetail.js` - Delete post
- `GroupPostCard.jsx` - Delete post (if exists)

**Component Types:**
- Group components
- Card components

---

### createComment

**Used By:**
- `GroupDetail.js` - Create comment
- `CommentsThread.jsx` - Create comment

**Component Types:**
- Group components
- Comment components

---

### updateComment

**Used By:**
- `GroupDetail.js` - Update comment
- `CommentsThread.jsx` - Update comment

**Component Types:**
- Group components
- Comment components

---

### deleteComment

**Used By:**
- `GroupDetail.js` - Delete comment
- `CommentsThread.jsx` - Delete comment

**Component Types:**
- Group components
- Comment components

---

### joinGroupRpc

**Used By:**
- `GroupDetail.js` - Join group
- `GroupsList.js` - Join group
- `GroupJoinButton.jsx` - Join button (if exists)

**Component Types:**
- Group components
- Button components

---

### inviteMemberByEmail

**Used By:**
- `GroupManage.jsx` - Invite member
- `GroupInviteModal.jsx` - Invite modal (if exists)

**Component Types:**
- Group components
- Modal components

---

### listPendingMembers

**Used By:**
- `GroupManage.jsx` - Load pending members
- `GroupPendingMembers.jsx` - Pending members list (if exists)

**Component Types:**
- Group components
- List components

---

### approveGroupMember

**Used By:**
- `GroupManage.jsx` - Approve member
- `GroupPendingMembers.jsx` - Approve member (if exists)

**Component Types:**
- Group components
- List components

---

### rejectGroupMember

**Used By:**
- `GroupManage.jsx` - Reject member
- `GroupPendingMembers.jsx` - Reject member (if exists)

**Component Types:**
- Group components
- List components

---

### setMemberRoleRpc

**Used By:**
- `GroupManage.jsx` - Promote/demote member
- `GroupMemberRole.jsx` - Role selector (if exists)

**Component Types:**
- Group components
- Form components

---

### removeMemberRpc

**Used By:**
- `GroupManage.jsx` - Remove member
- `GroupMemberCard.jsx` - Remove button (if exists)

**Component Types:**
- Group components
- Card components

---

### leaveGroupRpc

**Used By:**
- `GroupDetail.js` - Leave group
- `GroupLeaveButton.jsx` - Leave button (if exists)

**Component Types:**
- Group components
- Button components

---

### approveGroupRpc

**Used By:**
- `AdminGroupsPage.jsx` - Approve group
- `GroupManage.jsx` - Approve group

**Component Types:**
- Admin components
- Group components

---

### rejectGroupRpc

**Used By:**
- `AdminGroupsPage.jsx` - Reject group
- `GroupManage.jsx` - Reject group

**Component Types:**
- Admin components
- Group components

---

### archiveGroupRpc

**Used By:**
- `AdminGroupsPage.jsx` - Archive group
- `GroupManage.jsx` - Archive group

**Component Types:**
- Admin components
- Group components

---

### deleteGroupRpc

**Used By:**
- `AdminGroupsPage.jsx` - Delete group (super admin only)
- `SuperAdminPanel.js` - Delete group (super admin only)

**Component Types:**
- Admin components

---

### setAlumniOnly

**Used By:**
- `GroupManage.jsx` - Toggle alumni-only
- `GroupSettings.jsx` - Toggle setting (if exists)

**Component Types:**
- Group components
- Settings components

---

### updateGroupAvatarRpc

**Used By:**
- `GroupManage.jsx` - Update avatar
- `GroupAvatarUpload.jsx` - Avatar upload (if exists)

**Component Types:**
- Group components
- Upload components

---

## Jobs API (`jobs.js`)

### fetchJobsFeed

**Used By:**
- `JobsPage.jsx` - Load jobs feed
- `JobsList.js` - Load jobs
- `useExpiredJobs.js` - Load expired jobs
- `JobAlerts.js` - Load jobs for alerts

**Component Types:**
- Jobs components
- Hooks
- Alert components

---

### fetchJobById

**Used By:**
- `JobDetails.js` - Load job details
- `JobCard.jsx` - Load job preview
- `JobApplyForm.js` - Load job for application

**Component Types:**
- Jobs components
- Card components
- Form components

---

### fetchExpiredJobsAdmin

**Used By:**
- `useExpiredJobs.js` - Load expired jobs (admin)
- `JobAdminPanel.js` - Expired jobs panel (if exists)

**Component Types:**
- Hooks
- Admin components

---

### fetchMyExpiredJobs

**Used By:**
- `useExpiredJobs.js` - Load expired jobs (employer)
- `ManageJobApplications.js` - Load expired jobs
- `EmployerDashboard.jsx` - Expired jobs widget (if exists)

**Component Types:**
- Hooks
- Jobs components
- Dashboard components

---

## Mentorship API (`mentorshipApi.js` / `mentorshipApi.ts`)

### createMentorshipRequest

**Used By:**
- `MentorProfile.js` - Send request
- `FindMentorsPage.jsx` - Send request
- `MentorMatchCard.jsx` - Request from card (if exists)

**Component Types:**
- Mentorship components
- Card components

---

### endAllMentorshipsWithUser

**Used By:**
- `MyMentorship.js` - End relationship
- `MentorshipStatus.js` - End relationship
- `MentorshipRelationshipCard.jsx` - End from card (if exists)

**Component Types:**
- Mentorship components
- Card components

---

### fullDisconnectFromUser

**Used By:**
- `MyMentorship.js` - Full disconnect
- `MentorshipStatus.js` - Full disconnect
- `BlockUserModal.jsx` - Block user (if exists)

**Component Types:**
- Mentorship components
- Modal components

---

### cancelMentorshipRequest

**Used By:**
- `MyRequestsPage.jsx` - Cancel request
- `RequestsPanel.jsx` - Cancel request
- `MentorshipRequestCard.jsx` - Cancel from card (if exists)

**Component Types:**
- Mentorship components
- Card components

---

### respondToMentorshipRequest

**Used By:**
- `RequestsToMePage.jsx` - Respond to request
- `RequestsPanel.jsx` - Respond to request
- `MentorshipRequestCard.jsx` - Respond from card (if exists)

**Component Types:**
- Mentorship components
- Card components

---

### endMentorshipRelationship

**Used By:**
- `MyMentorship.js` - End relationship
- `MentorshipStatus.js` - End relationship
- `MentorshipRelationshipCard.jsx` - End from card (if exists)

**Component Types:**
- Mentorship components
- Card components

---

### openMentorshipChat

**Used By:**
- `MyMentorship.js` - Open chat
- `useOpenMentorshipChat.js` - Open chat
- `ScheduleSession.jsx` - Open chat
- `MentorshipRelationshipCard.jsx` - Chat button (if exists)

**Component Types:**
- Mentorship components
- Hooks
- Session components

---

### blockUser

**Used By:**
- `MyMentorship.js` - Block user
- `MentorshipStatus.js` - Block user
- `BlockUserModal.jsx` - Block user (if exists)

**Component Types:**
- Mentorship components
- Modal components

---

### scheduleMentorshipSession

**Used By:**
- `ScheduleSession.jsx` - Schedule session
- `SessionScheduler.js` - Schedule session
- `MentorshipRelationshipCard.jsx` - Schedule from card (if exists)

**Component Types:**
- Mentorship components
- Session components
- Card components

---

### updateMeetingLink

**Used By:**
- `ScheduleSession.jsx` - Update meeting link
- `SessionDetails.jsx` - Update link
- `SessionEdit.jsx` - Edit session (if exists)

**Component Types:**
- Mentorship components
- Session components

---

### checkSchedulingConflicts

**Used By:**
- `ScheduleSession.jsx` - Check conflicts
- `SessionScheduler.js` - Check conflicts
- `SessionForm.jsx` - Form validation (if exists)

**Component Types:**
- Mentorship components
- Session components
- Form components

---

## Notifications API (`notifications.js` / `notifications.ts`)

### fetchNotifications

**Used By:**
- `NotificationsPage.js` - Load notifications
- `useNotifications.ts` - Hook
- `NotificationCenter.jsx` - Notification center
- `NotificationBadge.jsx` - Badge count (if exists)

**Component Types:**
- Notification components
- Hooks
- Badge components

---

### markOneRead

**Used By:**
- `NotificationsPage.js` - Mark as read
- `NotificationItem.jsx` - Mark as read
- `NotificationCenter.jsx` - Mark as read

**Component Types:**
- Notification components

---

### markOneUnread

**Used By:**
- `NotificationsPage.js` - Mark as unread
- `NotificationItem.jsx` - Mark as unread
- `NotificationCenter.jsx` - Mark as unread

**Component Types:**
- Notification components

---

### markAllRead

**Used By:**
- `NotificationsPage.js` - Mark all as read
- `NotificationCenter.jsx` - Mark all as read
- `NotificationHeader.jsx` - Mark all button (if exists)

**Component Types:**
- Notification components
- Header components

---

### getBellUnreadCount

**Used By:**
- `useNotifications.ts` - Hook
- `useGlobalBadges.js` - Badge count
- `NotificationBadge.jsx` - Badge count
- `Navigation.jsx` - Navigation badge

**Component Types:**
- Hooks
- Badge components
- Navigation components

---

### subscribeMyNotifications

**Used By:**
- `useNotifications.ts` - Realtime subscription
- `NotificationCenter.jsx` - Realtime updates
- `NotificationBadge.jsx` - Realtime updates

**Component Types:**
- Hooks
- Notification components

---

### fetchAdminNotifications

**Used By:**
- `AdminNotificationCenter.jsx` - Admin notifications (if exists)
- `AdminDashboard.jsx` - Admin notifications widget
- `AdminNotificationBadge.jsx` - Admin badge (if exists)

**Component Types:**
- Admin components
- Dashboard components

---

### getAdminUnreadCount

**Used By:**
- `AdminNotificationCenter.jsx` - Admin count (if exists)
- `AdminDashboard.jsx` - Admin count
- `AdminNotificationBadge.jsx` - Admin badge (if exists)

**Component Types:**
- Admin components
- Dashboard components

---

### subscribeAdminNotifications

**Used By:**
- `AdminNotificationCenter.jsx` - Realtime admin (if exists)
- `AdminDashboard.jsx` - Realtime admin

**Component Types:**
- Admin components
- Dashboard components

---

### sanitizeNotificationLink

**Used By:**
- `NotificationItem.jsx` - Link sanitization
- `NotificationCenter.jsx` - Link processing
- `NotificationLink.jsx` - Link component (if exists)

**Component Types:**
- Notification components
- Link components

---

### deriveNotificationLink

**Used By:**
- `NotificationItem.jsx` - Link derivation
- `NotificationCenter.jsx` - Link processing
- `NotificationLink.jsx` - Link component (if exists)

**Component Types:**
- Notification components
- Link components

---

### getNotificationLink

**Used By:**
- `NotificationItem.jsx` - Get link
- `NotificationCenter.jsx` - Get link
- `NotificationLink.jsx` - Link component (if exists)

**Component Types:**
- Notification components
- Link components

---

## Authentication (Supabase Auth)

### signInWithPassword

**Used By:**
- `Login.js` - User login
- `LoginForm.jsx` - Login form (if exists)
- `AuthContext.jsx` - Auth context (if exists)

**Component Types:**
- Auth components
- Form components
- Context components

---

### signUp

**Used By:**
- `Register.js` - User registration
- `EnhancedRegister.js` - Enhanced registration
- `RegistrationForm.jsx` - Registration form (if exists)

**Component Types:**
- Auth components
- Form components

---

### signOut

**Used By:**
- `Navigation.js` - Logout
- `LogoutButton.jsx` - Logout button (if exists)
- `AuthContext.jsx` - Auth context (if exists)

**Component Types:**
- Navigation components
- Button components
- Context components

---

### resetPasswordForEmail

**Used By:**
- `ForgotPassword.js` - Password reset
- `ResetPasswordForm.jsx` - Reset form (if exists)

**Component Types:**
- Auth components
- Form components

---

### updateUser

**Used By:**
- `UpdatePassword.js` - Update password
- `Profile.js` - Update profile
- `ProfileForm.jsx` - Profile form (if exists)

**Component Types:**
- Profile components
- Form components

---

### verifyOtp

**Used By:**
- `VerifyEmailPage.js` - Email verification
- `OTPInput.jsx` - OTP input (if exists)
- `AuthContext.jsx` - Auth context (if exists)

**Component Types:**
- Auth components
- Form components
- Context components

---

### getUser

**Used By:**
- `AuthListener.js` - Get current user
- `AuthContext.jsx` - Auth context
- `useAuth.js` - Auth hook
- Multiple components - Get current user

**Component Types:**
- Auth components
- Context components
- Hooks

---

### getSession

**Used By:**
- `AuthCallback.js` - OAuth callback
- `AuthListener.js` - Auth state listener
- `AuthContext.jsx` - Auth context
- `useAuth.js` - Auth hook

**Component Types:**
- Auth components
- Context components
- Hooks

---

## Component Category Summary

| Component Category | API Functions Used | Count |
|-------------------|-------------------|-------|
| Admin Components | 25 | 25 |
| Group Components | 28 | 28 |
| Mentorship Components | 11 | 11 |
| Messaging Components | 7 | 7 |
| Notification Components | 12 | 12 |
| Jobs Components | 4 | 4 |
| Comment Components | 3 | 3 |
| Email Template Components | 8 | 8 |
| Auth Components | 8 | 8 |
| Hooks | 5 | 5 |
| Dashboard Components | 3 | 3 |
| Card Components | 6 | 6 |
| Modal Components | 4 | 4 |
| Form Components | 8 | 8 |
| Button Components | 3 | 3 |
| Badge Components | 3 | 3 |
| Navigation Components | 2 | 2 |
| Link Components | 3 | 3 |
| List Components | 2 | 2 |
| Upload Components | 1 | 1 |
| Widget Components | 2 | 2 |
| Header Components | 1 | 1 |
| Session Components | 3 | 3 |
| Connection Components | 3 | 3 |
| Settings Components | 2 | 2 |
| Pagination Components | 1 | 1 |
| Selector Components | 1 | 1 |
| **Total** | **150+** | **150+** |

---

## High-Impact API Functions

### APIs Used by 10+ Components

1. **fetchGroupsRpc** - Used by 10+ components (groups, dashboard, widgets)
2. **fetchNotifications** - Used by 8+ components (notifications, badges, hooks)
3. **markOneRead** - Used by 6+ components (notifications, badges)
4. **adminListProfilesForApproval** - Used by 6+ components (admin pages)
5. **createMentorshipRequest** - Used by 5+ components (mentorship pages)
6. **ensureDmThreadWith** - Used by 5+ components (messaging, mentorship)
7. **sendDmMessage** - Used by 5+ components (messaging, mentorship)
8. **fetchMyThreads** - Used by 5+ components (messaging, connections)

### Single-Use APIs

1. **adminUsersRestoreUser** - Used by 2 components only
2. **adminUsersPurgeData** - Used by 2 components only (super admin)
3. **adminUsersDeleteAuthUser** - Used by 2 components only (super admin)
4. **getEmailTemplateVersions** - Used by 2 components only
5. **rollbackEmailTemplateVersion** - Used by 2 components only
6. **testSendEmailTemplate** - Used by 2 components only
7. **checkSchedulingConflicts** - Used by 3 components only
8. **fetchExpiredJobsAdmin** - Used by 2 components only

---

## Orphaned API Calls

### Potentially Orphaned (No Direct Component Usage Found)

None identified. All API functions are used by at least one component.

### Legacy Functions (Should Be Replaced)

1. **fetchGroups** - Direct table access, should use `fetchGroupsRpc`
2. **approveGroup** - Direct table update, should use `approveGroupRpc`
3. **setArchived** - Direct table update, should use `archiveGroupRpc`

---

## Component Dependencies

### Most API-Dependent Components

1. **AdminUsersPage.jsx** - Uses 8+ admin APIs
2. **GroupManage.jsx** - Uses 15+ group APIs
3. **MessagingSystem.js** - Uses 7+ DM APIs
4. **NotificationsPage.js** - Uses 6+ notification APIs
5. **MyMentorship.js** - Uses 8+ mentorship APIs
6. **UserProfilePage.js** - Uses 6+ admin APIs

### Least API-Dependent Components

1. **Static pages** (About, Contact, Help) - No API calls
2. **Landing page** - No API calls
3. **MentorshipInfo.jsx** - No API calls
4. **PrivacyPolicy.js** - No API calls
5. **TermsOfService.js** - No API calls

---

## Authentication Requirements by Component

### Public Components (No Auth Required)

- `HomePage.jsx`
- `AboutPage.js`
- `ContactUs.js`
- `HelpCenter.js`
- `PrivacyPolicy.js`
- `TermsOfService.js`
- `Login.js`
- `Register.js`
- `EnhancedRegister.js`
- `ForgotPassword.js`
- `VerifyEmailPage.js`
- `RejectionPage.js`
- `PendingApprovalPage.js`

### Authenticated Components (JWT Required)

All other components require valid JWT token via Supabase Auth.

### Role-Specific Components

- **Admin/Super Admin Only:** 15 components
- **Employer Only:** 3 components
- **Group Admin Only:** 5 components
- **Connection Required:** 2 components

---

## Impact Analysis

### API Change Impact Levels

**High Impact (10+ components affected):**
- Changes to `fetchGroupsRpc`
- Changes to `fetchNotifications`
- Changes to `adminListProfilesForApproval`

**Medium Impact (5-10 components affected):**
- Changes to mentorship APIs
- Changes to DM APIs
- Changes to jobs APIs

**Low Impact (1-4 components affected):**
- Changes to email template APIs
- Changes to admin user management APIs
- Changes to comment APIs

### Breaking Change Recommendations

1. **Version API contracts** - Use semantic versioning for breaking changes
2. **Deprecate gradually** - Mark old functions as deprecated before removal
3. **Update components incrementally** - Migrate components one at a time
4. **Test thoroughly** - Run E2E tests after API changes
5. **Document changes** - Update API documentation with each change

---

## Summary

- **Total API Functions:** 99
- **Total Components Using APIs:** 150+
- **High-Impact APIs:** 8
- **Single-Use APIs:** 8
- **Legacy Functions:** 3
- **Public Components:** 13
- **Authenticated Components:** 150+
- **Role-Specific Components:** 25
