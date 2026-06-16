# Approval & Verification Pages - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Pages Requiring Approval/Verification

### 1. User Profile Approval

**Page:** `/admin/users` (AdminUsersPage)  
**Route:** `/profile/:userId` (UserProfilePage - admin view)

**Approval Flow:**
- New users register with status `pending`
- Admin reviews profile in approval queue
- Admin can approve or reject with notes
- Rejected users see rejection page with reason

**Approval States:**
- `pending` - Awaiting admin review
- `approved` - Profile approved, full access
- `rejected` - Profile rejected, cannot access

**API Calls:**
- `adminListProfilesForApproval` - Get pending profiles
- `adminUpdateProfileApproval` - Approve/reject profile
- `adminGetProfileApprovalAudit` - Get approval history

**UI Elements:**
- Approval queue table
- Approve button
- Reject button (with reason prompt)
- Status badges (pending/approved/rejected)
- Audit history view

**Guard Components:**
- `ProtectedRoute` with `access:all` permission
- Admin role check

---

### 2. Employer Approval

**Page:** `/jobs/post` (PostJob)

**Approval Flow:**
- Employers register with role `employer`
- Must be approved before posting jobs
- ApprovedGuard checks approval status
- Pending employers see pending approval page

**Approval States:**
- `pending` - Awaiting admin approval
- `approved` - Can post jobs
- `rejected` - Cannot post jobs

**API Calls:**
- `adminUpdateProfileApproval` - Approve/reject employer
- Profile status check via `profiles.select`

**UI Elements:**
- ApprovedGuard skeleton while checking
- Pending approval message if not approved
- Job posting form (if approved)

**Guard Components:**
- `ApprovedGuard` with `require="approved-employer"`
- `ProtectedRoute` with `post:jobs` permission

---

### 3. Group Approval

**Page:** `/admin/groups` (AdminGroupsPage)  
**Route:** `/groups/:id/manage` (GroupManage - site admin only)

**Approval Flow:**
- Groups created with status `pending`
- Site admin reviews and approves/rejects
- Approved groups visible to all users
- Rejected groups hidden

**Approval States:**
- `pending` - Awaiting site admin review
- `approved` - Group visible and active
- `rejected` - Group hidden
- `archived` - Group archived (no new content)

**API Calls:**
- `approveGroupRpc` - Approve group
- `rejectGroupRpc` - Reject group with reason
- `archiveGroupRpc` - Archive group
- `deleteGroupRpc` - Permanently delete (super admin)

**UI Elements:**
- Group admin table
- Status badges (pending/approved/rejected/archived)
- Approve button (for pending groups)
- Reject button (for pending groups)
- Archive button (for active groups)
- Delete button (super admin only)
- Rejection reason display

**Guard Components:**
- Admin role check
- Super admin check for delete

---

### 4. Job Approval

**Page:** `/admin/content-approval` (ContentApproval - jobs tab)

**Approval Flow:**
- Jobs posted by employers may require approval
- Admin reviews job postings
- Approved jobs visible in job feed
- Rejected jobs hidden

**Approval States:**
- `pending` - Awaiting admin review
- `approved` - Visible in job feed
- `rejected` - Hidden from feed

**API Calls:**
- Content approval RPCs
- `jobs.update` - Update job status

**UI Elements:**
- Content approval queue
- Job details preview
- Approve button
- Reject button (with reason)
- Status badges

**Guard Components:**
- `ProtectedRoute` with `access:all` permission

---

### 5. Event Approval

**Page:** `/admin/content-approval` (ContentApproval - events tab)  
**Route:** `/admin/events/moderation` (EventModerationPanel)

**Approval Flow:**
- Events created by admins may require moderation
- Admin reviews event content
- Approved events visible in event feed
- Rejected events hidden

**Approval States:**
- `pending` - Awaiting review
- `approved` - Visible in event feed
- `rejected` - Hidden

**API Calls:**
- Event moderation RPCs
- `events.update` - Update event status

**UI Elements:**
- Event moderation queue
- Event details preview
- Approve button
- Reject button
- Status badges

**Guard Components:**
- `ProtectedRoute` with `events:create` permission

---

### 6. Mentor Visibility Approval

**Page:** `/admin/mentor-approvals` (AdminMentorApprovals)

**Approval Flow:**
- Alumni can request to become mentors
- Admin reviews mentor profiles
- Approved mentors visible in mentor directory
- Rejected mentors not visible

**Approval States:**
- `pending` - Awaiting admin review
- `approved` - Visible in mentor directory
- `rejected` - Not visible

**API Calls:**
- `adminUpdateMentorStatus` - Approve/reject mentor
- `profiles.update` - Update mentor visibility

**UI Elements:**
- Mentor approval queue
- Mentor profile preview
- Approve button
- Reject button
- Status badges

**Guard Components:**
- Admin role check

---

### 7. Email Verification

**Page:** `/verify-email` (VerifyEmailPage)

**Verification Flow:**
- User registers with email
- Verification email sent
- User enters verification code
- Email verified, account activated

**Verification States:**
- `unverified` - Email not verified
- `verified` - Email verified

**API Calls:**
- `supabase.auth.verifyOtp` - Verify OTP code
- `supabase.auth.resendOtp` - Resend verification code

**UI Elements:**
- OTP input fields
- Verify button
- Resend code link
- Success/error messages

**Guard Components:**
- None (public page)

---

### 8. Profile Completion Verification

**Page:** `/complete-profile` (ProfileCompletion)  
**Route:** `/profile-completion` (ProfileCompletion)

**Verification Flow:**
- User must complete required profile fields
- RequireCompleteProfile guard checks completion
- Incomplete profiles redirected to completion page
- Required fields vary by role

**Verification States:**
- `incomplete` - Profile incomplete
- `complete` - Profile complete

**API Calls:**
- `profiles.select` - Check profile completion
- `profiles.update` - Update profile fields

**UI Elements:**
- Profile completion form
- Required field indicators
- Progress indicator
- Save button

**Guard Components:**
- `RequireCompleteProfile` - Checks completion before allowing access

---

### 9. Group Member Approval

**Page:** `/groups/:id/manage` (GroupManage)

**Approval Flow:**
- Users request to join private groups
- Group admins review join requests
- Approved members gain access
- Rejected requests denied

**Approval States:**
- `pending` - Awaiting group admin review
- `approved` - Member has access
- `rejected` - Request denied

**API Calls:**
- `listPendingMembers` - Get pending requests
- `approveGroupMember` - Approve member
- `rejectGroupMember` - Reject member

**UI Elements:**
- Pending members section
- Member cards
- Approve button
- Reject button
- Status badges

**Guard Components:**
- Group admin check
- Site admin check

---

### 10. Mentorship Request Approval

**Page:** `/mentorship?tab=requests&sub=received` (RequestsToMePage)

**Approval Flow:**
- Mentees send mentorship requests
- Mentors review requests
- Accepted requests become active relationships
- Rejected requests denied

**Approval States:**
- `pending` - Awaiting mentor response
- `accepted` - Active mentorship
- `rejected` - Request denied
- `cancelled` - Request cancelled

**API Calls:**
- `mentorship_request_respond` - Accept/reject request
- `mentorship_request_cancel` - Cancel request

**UI Elements:**
- Request cards
- Request details (message, goals)
- Accept button
- Reject button (with reason)
- Status badges

**Guard Components:**
- `ProtectedRoute` with `request:mentorship` permission

---

### 11. Job Application Approval

**Page:** `/jobs/:jobId/manage` (ManageJobApplications)

**Approval Flow:**
- Candidates apply to jobs
- Employers review applications
- Accepted candidates proceed to interview
- Rejected applications denied

**Approval States:**
- `pending` - Awaiting employer review
- `accepted` - Application accepted
- `rejected` - Application rejected
- `withdrawn` - Candidate withdrew

**API Calls:**
- `job_applications.select` - Get applications
- `job_applications.update` - Update application status

**UI Elements:**
- Application list
- Application details
- Accept button
- Reject button
- Status badges
- Offer letter actions

**Guard Components:**
- Employer role check
- Job ownership check

---

### 12. Data Verification

**Page:** `/admin/verify` (DataVerificationDashboard)

**Verification Flow:**
- Admin runs data validation checks
- Identifies data quality issues
- Can fix or flag issues
- Generates verification reports

**Verification States:**
- `unverified` - Data not verified
- `verified` - Data verified
- `flagged` - Data has issues

**API Calls:**
- Data verification RPCs
- Data cleanup RPCs

**UI Elements:**
- Verification dashboard
- Data quality metrics
- Validation results
- Fix actions
- Export reports

**Guard Components:**
- `ProtectedRoute` with `access:all` permission

---

## Pages with Approval Gates

### 1. Jobs Posting Gate

**Gate:** `ApprovedGuard` with `require="approved-employer"`  
**Page:** `/jobs/post`  
**Behavior:** Shows skeleton while checking, redirects or blocks if not approved

### 2. Profile Completion Gate

**Gate:** `RequireCompleteProfile`  
**Pages:** Dashboard, Directory, Jobs, Events, Groups, Mentorship  
**Behavior:** Redirects to `/complete-profile` if profile incomplete

### 3. Permission Gates

**Gate:** `ProtectedRoute` with `requiredPermission`  
**Pages:** Most authenticated pages  
**Behavior:** Redirects to `/access-denied` if permission missing

### 4. Group Admin Gate

**Gate:** `RequireGroupAdmin` (if used)  
**Page:** `/groups/:id/manage`  
**Behavior:** Redirects to group detail if not group admin

### 5. Employer Gate

**Gate:** `EmployerGuard`  
**Pages:** Directory, Groups  
**Behavior:** Redirects employers away from these pages

---

## Approval/Verification UI Patterns

### 1. Status Badges

```javascript
<StatusBadge status="pending" />
<StatusBadge status="approved" />
<StatusBadge status="rejected" />
```

### 2. Action Buttons

```javascript
<Button onClick={handleApprove}>Approve</Button>
<Button onClick={handleReject}>Reject</Button>
```

### 3. Confirmation Dialogs

```javascript
<ConfirmationDialog
  isOpen={showConfirm}
  onConfirm={handleConfirm}
  title="Confirm Approval"
  description="Are you sure you want to approve this item?"
/>
```

### 4. Reason Prompts

```javascript
const reason = window.prompt('Reason for rejection:');
if (reason) {
  await rejectWithReason(id, reason);
}
```

### 5. Skeleton Loading

```javascript
<ApprovedGuard require="approved-employer" skeleton={<div />}>
  <ProtectedRoute requiredPermission="post:jobs">
    <PostJob />
  </ProtectedRoute>
</ApprovedGuard>
```

---

## Summary

| Category | Pages | Total |
|----------|-------|-------|
| User Approval | 2 | 2 |
| Content Approval | 3 | 3 |
| Group Approval | 2 | 2 |
| Mentorship Approval | 2 | 2 |
| Email Verification | 1 | 1 |
| Profile Completion | 1 | 1 |
| Data Verification | 1 | 1 |
| **Total** | **12** | **12** |

### Approval Gates
- **ApprovedGuard:** 1 page
- **RequireCompleteProfile:** 6+ pages
- **ProtectedRoute:** 40+ pages
- **EmployerGuard:** 2 pages
- **RequireGroupAdmin:** 1 page

### Common Approval States
- `pending` - Awaiting review
- `approved` - Approved/verified
- `rejected` - Rejected/denied
- `archived` - Archived (groups)
- `verified` - Verified (data)
- `unverified` - Not verified (data)
