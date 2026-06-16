# Role-Based Content Pages - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Pages with Role-Based Content Rendering

### 1. Dashboard (`/dashboard`)

**Different Content by Role:**
- **Alumni/Student:** Shows personal stats, recent activity, job alerts, mentorship status, group memberships
- **Admin/Super Admin:** Shows admin-specific stats, approval queues, system health metrics, user management shortcuts
- **Employer:** Shows company stats, job postings, applicant tracking, team management

**Role Check:**
```javascript
const { role } = useAuth();
const isAdmin = role === 'admin' || role === 'super_admin';
const isEmployer = role === 'employer';
// Conditional rendering based on role
```

**Components Used:**
- `AlumniDashboard.jsx` (for alumni/student)
- `AdminDashboard.jsx` (for admin/super_admin)
- Employer-specific widgets

---

### 2. Directory (`/directory`)

**Different Content by Role:**
- **Alumni/Student:** Full directory access, can view profiles, send connection requests
- **Employer:** Redirected away from directory (EmployerGuard blocks access)
- **Admin/Super Admin:** Full access + admin actions on profiles

**Role Check:**
```javascript
<EmployerGuard>
  <DirectoryPage />
</EmployerGuard>
```

**Components Used:**
- `EmployerGuard.js` - Blocks employer access
- `DirectoryPage.jsx` - Main directory component
- `AlumniProfile.jsx` - Profile view with role-based actions

---

### 3. Jobs (`/jobs`)

**Different Content by Role:**
- **Student/Alumni:** View jobs, apply, bookmark, set alerts. Cannot see expired jobs by default
- **Employer:** View jobs, post jobs, edit own jobs, manage applications, see expired jobs
- **Admin:** View all jobs, moderate content, see all expired jobs

**Role Check:**
```javascript
const { role } = useAuth();
const isAdmin = role === 'admin' || role === 'super_admin';
const isEmployer = role === 'employer';
// Filter expired jobs based on role
```

**Components Used:**
- `JobsPage.jsx` - Main jobs page with role-based filtering
- `useExpiredJobs` hook - Only for admin/employer
- `useOpenJobs` hook - For all users

---

### 4. Jobs Posting (`/jobs/post`)

**Different Content by Role:**
- **Employer (Approved):** Full job posting form, company selection, external link option
- **Employer (Pending):** Blocked by ApprovedGuard, shows pending approval message
- **Non-Employer:** Redirected or access denied

**Role Check:**
```javascript
<ApprovedGuard require="approved-employer">
  <ProtectedRoute requiredPermission="post:jobs">
    <PostJob />
  </ProtectedRoute>
</ApprovedGuard>
```

**Components Used:**
- `ApprovedGuard.jsx` - Checks employer approval status
- `ProtectedRoute.js` - Checks permission
- `PostJob.js` - Job posting form

---

### 5. Groups (`/groups`)

**Different Content by Role:**
- **Alumni/Student:** View groups, join groups, create groups (alumni only)
- **Employer:** Redirected away from groups (EmployerGuard blocks access)
- **Admin/Super Admin:** Full access + group moderation, approval queue

**Role Check:**
```javascript
<EmployerGuard>
  <GroupsPage />
</EmployerGuard>
// Inside GroupsPage:
const canCreate = role === 'alumni' || role === 'admin' || role === 'super_admin';
```

**Components Used:**
- `EmployerGuard.js` - Blocks employer access
- `GroupsPage.js` - Groups wrapper
- `CreateGroup.js` - Group creation (alumni/admin only)

---

### 6. Group Management (`/groups/:id/manage`)

**Different Content by Role:**
- **Group Admin:** Full management access - settings, members, posts, approval
- **Site Admin:** Full management access + group approval/rejection
- **Regular Member:** Redirected to group detail (no management access)

**Role Check:**
```javascript
const canManage = canManageGroup(isSiteAdmin, isCreator, myMembership);
if (!canManage) {
  navigate(`/groups/${id}`);
}
```

**Components Used:**
- `GroupManage.jsx` - Group management page
- `canManageGroup` utility - Checks management permissions
- `RequireGroupAdmin` guard (if used)

---

### 7. Admin Groups (`/admin/groups`)

**Different Content by Role:**
- **Admin:** View all groups, approve/reject/archive groups
- **Super Admin:** All admin actions + permanent delete option
- **Non-Admin:** Access denied page

**Role Check:**
```javascript
const isAdmin = profile?.is_admin === true || isSuperAdmin;
if (!isAdmin) {
  return <AccessDenied />;
}
```

**Components Used:**
- `AdminGroupsPage.jsx` - Admin groups page
- Delete button (super_admin only)

---

### 8. Events (`/events`)

**Different Content by Role:**
- **All Users:** View events, register for events
- **Admin/Super Admin:** Create events, edit events, moderate events, view feedback reports
- **Regular Users:** Cannot create or edit events

**Role Check:**
```javascript
<Route path="/events/new" element={
  <ProtectedRoute requiredPermission="events:create">
    <CreateEvent />
  </ProtectedRoute>
} />
```

**Components Used:**
- `EventsPage.js` - Events wrapper with permission checks
- `CreateEvent.js` - Event creation (admin only)
- `EditEvent.js` - Event editing (admin only)
- `EventModerationPanel.jsx` - Moderation (admin only)

---

### 9. Mentorship (`/mentorship`)

**Different Content by Role:**
- **Student:** Browse mentors, send requests, view mentee relationships
- **Alumni:** Browse mentors, become mentor, view mentee/mentor relationships
- **Employer:** Can access mentorship (no specific restrictions)
- **Admin:** View mentorship requests, approve mentor visibility

**Role Check:**
```javascript
// Role-based settings mode
const isMentor = profile?.is_mentor_visible;
const isMentee = true; // All users can be mentees
// Conditional tabs based on role
```

**Components Used:**
- `MentorshipLayout.jsx` - Layout with role-based tabs
- `FindMentorsPage.jsx` - Browse mentors
- `MyMentorshipPage.jsx` - View relationships
- `AdminMentorApprovals.js` - Admin approval queue

---

### 10. User Profile (`/profile/:userId` - Admin View)

**Different Content by Role:**
- **Admin/Super Admin:** Full profile view + admin actions (approve, reject, block, soft delete, purge, delete auth)
- **Non-Admin:** Redirected or access denied

**Role Check:**
```javascript
const isAdmin = role === 'admin' || role === 'super_admin';
const canHardDelete = role === 'super_admin';
const canPurge = role === 'super_admin';
// Admin actions section only shown to admins
```

**Components Used:**
- `UserProfilePage.js` - Admin profile view
- Admin action buttons (conditional rendering)

---

### 11. Admin Users (`/admin/users`)

**Different Content by Role:**
- **Admin:** View user list, approve/reject/block users, soft delete
- **Super Admin:** All admin actions + purge data, delete auth user
- **Non-Admin:** Access denied

**Role Check:**
```javascript
const isSuperAdmin = userRole === 'super_admin';
// Delete auth user and purge buttons only for super_admin
```

**Components Used:**
- `AdminUsersPage.jsx` - User management
- `UserManagement.js` - User table
- Super admin exclusive buttons

---

### 12. Analytics (`/admin/analytics`)

**Different Content by Role:**
- **Admin/Super Admin:** Full analytics dashboard
- **Non-Admin:** Access denied

**Role Check:**
```javascript
<ProtectedRoute requiredPermission="access:all">
  <Analytics />
</ProtectedRoute>
```

**Components Used:**
- `Analytics.js` - Analytics dashboard

---

### 13. Activity Logs (`/admin/activity-logs`)

**Different Content by Role:**
- **Admin/Super Admin:** View all activity logs
- **Non-Admin:** Access denied

**Role Check:**
```javascript
<ProtectedRoute requiredPermission="access:all">
  <ActivityLogs />
</ProtectedRoute>
```

**Components Used:**
- `ActivityLogs.js` - Activity log viewer

---

### 14. Profile Settings (`/profile`)

**Different Content by Role:**
- **All Roles:** Basic profile editing
- **Alumni:** Additional fields (graduation year, degree, department)
- **Employer:** Company-related fields
- **Student:** Academic-related fields

**Role Check:**
```javascript
// Conditional form fields based on role
{role === 'alumni' && <DegreeSelector />}
{role === 'employer' && <CompanyFields />}
{role === 'student' && <AcademicFields />}
```

**Components Used:**
- `Profile.js` - Main profile form
- Role-specific form sections

---

### 15. Notifications (`/notifications`)

**Different Content by Role:**
- **All Roles:** View notifications, mark as read
- **Admin:** System notifications, governance alerts
- **Regular Users:** Personal notifications only

**Role Check:**
```javascript
// Filter notifications by type based on role
const notifications = userRole === 'admin' 
  ? allNotifications 
  : personalNotifications;
```

**Components Used:**
- `NotificationsPage.jsx` - Notifications page
- `NotificationItem.jsx` - Individual notification

---

## Summary of Role-Based Patterns

### Common Role Checks

1. **Admin Check:**
```javascript
const isAdmin = role === 'admin' || role === 'super_admin';
```

2. **Super Admin Check:**
```javascript
const isSuperAdmin = role === 'super_admin';
```

3. **Employer Check:**
```javascript
const isEmployer = role === 'employer';
```

4. **Alumni Check:**
```javascript
const isAlumni = role === 'alumni';
```

### Common Guard Components

1. **ProtectedRoute:** Checks permissions
2. **ApprovedGuard:** Checks approval status (for employers)
3. **RequireCompleteProfile:** Checks profile completion
4. **EmployerGuard:** Blocks employer access to certain pages
5. **RequireGroupAdmin:** Checks group admin status

### Role-Based UI Patterns

1. **Conditional Rendering:**
```javascript
{isAdmin && <AdminPanel />}
{isEmployer && <EmployerPanel />}
```

2. **Route Guards:**
```javascript
<Route element={<ProtectedRoute requiredPermission="admin:action">} />
```

3. **Permission Checks:**
```javascript
const can = can(permission);
if (!can) return <AccessDenied />;
```

---

## Pages WITHOUT Role-Based Content

These pages show the same content to all authenticated users:

- AboutPage
- ContactUs
- HelpCenter
- PrivacyPolicy
- TermsOfService
- MentorshipInfo
- Settings/NotificationSettings
- Profile/Security
- Messages (all users can message)
- Notifications (filtered by user, not role)

---

## Total Count

- **Pages with Role-Based Content:** 15
- **Pages without Role-Based Content:** 8
- **Total Pages Analyzed:** 23
