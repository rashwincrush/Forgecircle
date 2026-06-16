# Request/Response Types - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Core Type Definitions

### UUID
```typescript
type UUID = string; // Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

### ISO DateTime
```typescript
type ISODateTime = string; // Format: 2025-06-05T10:30:00.000Z
```

### Email
```typescript
type Email = string; // Valid email format
```

### Boolean
```typescript
type Boolean = true | false;
```

---

## User & Profile Types

### Profile
```typescript
interface Profile {
  id: UUID;
  full_name: string;
  email: Email;
  role: 'student' | 'alumni' | 'employer' | 'admin' | 'super_admin';
  approval_status: 'pending' | 'approved' | 'rejected';
  is_active: boolean;
  is_deleted: boolean;
  avatar_url: string | null;
  bio: string | null;
  location: string | null;
  current_job_title: string | null;
  company_name: string | null;
  graduation_year: number | null;
  degree: string | null;
  department: string | null;
  linkedin_url: string | null;
  twitter_url: string | null;
  github_url: string | null;
  is_mentor_visible: boolean;
  created_at: ISODateTime;
  updated_at: ISODateTime;
  last_sign_in_at: ISODateTime | null;
}
```

### Profile Approval Decision
```typescript
type ProfileApprovalDecision = 
  | 'approve' 
  | 'reject' 
  | 'block' 
  | 'unblock' 
  | 'deactivate' 
  | 'reactivate' 
  | 'reset';
```

### Profile Approval Request
```typescript
interface ProfileApprovalRequest {
  profileId: UUID;
  decision: ProfileApprovalDecision;
  notes?: string | null;
}
```

### Profile Approval Response
```typescript
interface ProfileApprovalResponse {
  success: boolean;
  profile_id: UUID;
  status: string;
  notes?: string;
}
```

### Profile List Request
```typescript
interface ProfileListRequest {
  status?: 'pending' | 'approved' | 'rejected' | null;
  role?: 'student' | 'alumni' | 'employer' | 'admin' | null;
  search?: string | null;
  limit?: number;
  offset?: number;
}
```

### Profile List Response
```typescript
interface ProfileListResponse {
  id: UUID;
  full_name: string;
  email: Email;
  role: string;
  approval_status: string;
  created_at: ISODateTime;
  last_sign_in_at: ISODateTime;
  mentor_profile_status: string | null;
}[];
```

### Profile Count Response
```typescript
type ProfileCountResponse = number;
```

### Profile Audit Response
```typescript
interface ProfileAuditResponse {
  id: UUID;
  profile_id: UUID;
  action: string;
  actor_id: UUID;
  notes: string;
  created_at: ISODateTime;
}[];
```

---

## Admin User Types

### Admin User Grid Request
```typescript
interface AdminUserGridRequest {
  search?: string | null;
  role?: string | null;
  status?: string | null;
  page: number;
  pageSize: number;
}
```

### Admin User Grid Response
```typescript
interface AdminUserGridResponse {
  rows: {
    id: UUID;
    full_name: string;
    email: Email;
    role: string;
    approval_status: string;
    last_sign_in_at: ISODateTime;
    mentor_profile_status: string | null;
    created_at: ISODateTime;
  }[];
  totalCount: number;
}
```

### User Restore Request
```typescript
interface UserRestoreRequest {
  userId: UUID;
  reason?: string | null;
}
```

### User Restore Response
```typescript
interface UserRestoreResponse {
  success: boolean;
  user_id: UUID;
}
```

### User Toggle Active Request
```typescript
interface UserToggleActiveRequest {
  userId: UUID;
  isActive: boolean;
  reason?: string | null;
}
```

### User Toggle Active Response
```typescript
interface UserToggleActiveResponse {
  success: boolean;
  user_id: UUID;
  is_active: boolean;
}
```

### User Soft Delete Request
```typescript
interface UserSoftDeleteRequest {
  userId: UUID;
  reason?: string | null;
}
```

### User Soft Delete Response
```typescript
interface UserSoftDeleteResponse {
  success: boolean;
  user_id: UUID;
}
```

### User Purge Request
```typescript
interface UserPurgeRequest {
  userId: UUID;
}
```

### User Purge Response
```typescript
interface UserPurgeResponse {
  success: boolean;
  user_id: UUID;
  purged_tables: string[];
}
```

### User Delete Auth Request
```typescript
interface UserDeleteAuthRequest {
  userId: UUID;
}
```

### User Delete Auth Response
```typescript
interface UserDeleteAuthResponse {
  ok: boolean;
  status: number;
  body: string;
}
```

---

## Comment Types

### Comment
```typescript
interface Comment {
  id: UUID;
  post_id: UUID;
  author_id: UUID;
  content: string;
  created_at: ISODateTime;
  edited_at: ISODateTime | null;
  is_edited: boolean;
  profiles: {
    id: UUID;
    full_name: string;
    avatar_url: string | null;
  };
}
```

### Comment Create Request
```typescript
interface CommentCreateRequest {
  postId: UUID;
  content: string;
  groupId: UUID;
}
```

### Comment Update Request
```typescript
interface CommentUpdateRequest {
  commentId: UUID;
  content: string;
}
```

---

## Direct Message Types

### DM Thread
```typescript
interface DMThread {
  thread_id: UUID;
  other_user_id: UUID;
  other_user_name: string;
  other_user_avatar: string | null;
  last_message: string;
  last_message_at: ISODateTime;
  unread_count: number;
}
```

### DM Message
```typescript
interface DMMessage {
  id: UUID;
  thread_id: UUID;
  sender_id: UUID;
  body: string;
  content: string;
  message_type: 'text' | 'attachment';
  attachment_url: string | null;
  file_name: string | null;
  file_size: number | null;
  mime_type: string | null;
  created_at: ISODateTime;
  read_at: ISODateTime | null;
  metadata?: {
    message_type?: string;
    attachment_url?: string;
    file_name?: string;
    file_size?: number;
    mime_type?: string;
  };
}
```

### DM Thread Ensure Request
```typescript
interface DMThreadEnsureRequest {
  otherUserId: UUID;
  metadata?: object;
}
```

### DM Thread Ensure Response
```typescript
type DMThreadEnsureResponse = UUID; // Thread ID
```

### DM Message Send Request
```typescript
interface DMMessageSendRequest {
  threadId: UUID;
  body: string;
  metadata?: {
    message_type?: string;
    attachment_url?: string;
    file_name?: string;
    file_size?: number;
    mime_type?: string;
  };
}
```

### DM Message Send Response
```typescript
type DMMessageSendResponse = UUID; // Message ID
```

### DM Thread Messages Request
```typescript
interface DMThreadMessagesRequest {
  threadId: UUID;
  since?: ISODateTime;
}
```

### DM Thread Messages Response
```typescript
type DMThreadMessagesResponse = DMMessage[];
```

---

## Email Template Types

### Email Template
```typescript
interface EmailTemplate {
  id: UUID;
  template_key: string;
  subject: string;
  html_content: string;
  text_content: string | null;
  from_email: string;
  from_name: string;
  category: string;
  is_active: boolean;
  created_at: ISODateTime;
  updated_at: ISODateTime;
}
```

### Email Template List Request
```typescript
interface EmailTemplateListRequest {
  templateKey?: string;
  category?: string;
  isActive?: boolean;
  search?: string;
  limit?: number;
  offset?: number;
}
```

### Email Template List Response
```typescript
type EmailTemplateListResponse = EmailTemplate[];
```

### Email Template Get Request
```typescript
interface EmailTemplateGetRequest {
  templateId: UUID;
}
```

### Email Template Get Response
```typescript
type EmailTemplateGetResponse = EmailTemplate;
```

### Email Template Create Request
```typescript
interface EmailTemplateCreateRequest {
  templateKey: string;
  subject: string;
  htmlContent: string;
  textContent?: string;
  fromEmail?: string;
  fromName?: string;
  category?: string;
  isActive?: boolean;
}
```

### Email Template Create Response
```typescript
type EmailTemplateCreateResponse = EmailTemplate;
```

### Email Template Update Request
```typescript
interface EmailTemplateUpdateRequest {
  templateId: UUID;
  subject?: string;
  htmlContent?: string;
  textContent?: string;
  fromEmail?: string;
  fromName?: string;
  category?: string;
  isActive?: boolean;
  changeNotes?: string;
}
```

### Email Template Update Response
```typescript
type EmailTemplateUpdateResponse = EmailTemplate;
```

### Email Template Delete Request
```typescript
interface EmailTemplateDeleteRequest {
  templateId: UUID;
}
```

### Email Template Delete Response
```typescript
interface EmailTemplateDeleteResponse {
  success: boolean;
  template_id: UUID;
}
```

### Email Template Version
```typescript
interface EmailTemplateVersion {
  id: UUID;
  template_id: UUID;
  version_number: number;
  html_content: string;
  text_content: string;
  change_notes: string;
  created_at: ISODateTime;
}
```

### Email Template Versions Request
```typescript
interface EmailTemplateVersionsRequest {
  templateId: UUID;
  limit?: number;
  offset?: number;
}
```

### Email Template Versions Response
```typescript
type EmailTemplateVersionsResponse = EmailTemplateVersion[];
```

### Email Template Rollback Request
```typescript
interface EmailTemplateRollbackRequest {
  templateId: UUID;
  versionNumber: number;
}
```

### Email Template Rollback Response
```typescript
type EmailTemplateRollbackResponse = EmailTemplate;
```

### Email Template Test Send Request
```typescript
interface EmailTemplateTestSendRequest {
  templateKey: string;
  testEmail: Email;
  templateData?: object;
}
```

### Email Template Test Send Response
```typescript
interface EmailTemplateTestSendResponse {
  success: boolean;
  message: string;
}
```

---

## Group Types

### Group
```typescript
interface Group {
  id: UUID;
  name: string;
  description: string;
  is_private: boolean;
  is_admin_only_posts: boolean;
  is_archived: boolean;
  is_approved: boolean;
  approval_status: 'pending' | 'approved' | 'rejected';
  created_by: UUID;
  group_avatar_url: string | null;
  tags: string[];
  alumni_only: boolean;
  created_at: ISODateTime;
  updated_at: ISODateTime;
}
```

### Group Membership
```typescript
interface GroupMembership {
  group_id: UUID;
  user_id: UUID;
  role: 'admin' | 'member';
  status: 'active' | 'pending' | 'rejected';
  joined_at: ISODateTime;
}
```

### Group Create Request
```typescript
interface GroupCreateRequest {
  name: string;
  description?: string;
  isPrivate?: boolean;
  tags?: string[];
  alumniOnly?: boolean;
}
```

### Group Create Response
```typescript
type GroupCreateResponse = UUID; // Group ID
```

### Group List Request
```typescript
interface GroupListRequest {
  limit?: number;
  offset?: number;
  isAdmin?: boolean;
}
```

### Group List Response
```typescript
type GroupListResponse = Group[];
```

### Group Get Request
```typescript
interface GroupGetRequest {
  groupId: UUID;
  userId?: UUID;
}
```

### Group Get Response
```typescript
interface GroupGetResponse {
  group: Group;
  myMembership: {
    role: 'admin' | 'member';
    status: string;
  } | null;
}
```

### Group Post
```typescript
interface GroupPost {
  id: UUID;
  group_id: UUID;
  user_id: UUID;
  content: string;
  status: 'approved' | 'pending';
  created_at: ISODateTime;
  updated_at: ISODateTime;
}
```

### Group Post Create Request
```typescript
interface GroupPostCreateRequest {
  groupId: UUID;
  content: string;
  userId: UUID;
}
```

### Group Post Update Request
```typescript
interface GroupPostUpdateRequest {
  postId: UUID;
  content: string;
}
```

### Group Join Response
```typescript
type GroupJoinResponse = 'active' | 'pending';
```

### Group Invite Request
```typescript
interface GroupInviteRequest {
  groupId: UUID;
  email: Email;
}
```

### Group Pending Members Response
```typescript
interface GroupPendingMembersResponse {
  user_id: UUID;
  requested_at: ISODateTime;
}[];
```

### Group Member Role
```typescript
type GroupMemberRole = 'admin' | 'member';
```

### Group Member Role Set Request
```typescript
interface GroupMemberRoleSetRequest {
  groupId: UUID;
  userId: UUID;
  role: GroupMemberRole;
}
```

---

## Job Types

### Job
```typescript
interface Job {
  id: UUID;
  title: string;
  company_id: UUID;
  company_name: string;
  location: string;
  job_type: 'full-time' | 'part-time' | 'contract' | 'internship';
  experience_level: 'entry' | 'mid' | 'senior' | 'executive';
  department: string | null;
  industry: string | null;
  salary_min: number | null;
  salary_max: number | null;
  description: string;
  requirements: string | null;
  responsibilities: string | null;
  benefits: string | null;
  is_remote: boolean;
  external_link: string | null;
  application_deadline: ISODateTime | null;
  status: 'active' | 'expired' | 'closed';
  created_by: UUID;
  created_at: ISODateTime;
  updated_at: ISODateTime;
}
```

### Job Feed Request
```typescript
interface JobFeedRequest {
  limit?: number;
  offset?: number;
  sortBy?: string;
  sortOrder?: string;
  department?: string;
  jobType?: string;
  experienceLevel?: string;
  location?: string;
  industry?: string;
  salaryMin?: number;
  salaryMax?: number;
  postedSinceDays?: number;
}
```

### Job Feed Response
```typescript
type JobFeedResponse = Job[];
```

### Job Get Request
```typescript
interface JobGetRequest {
  jobId: UUID;
}
```

### Job Get Response
```typescript
type JobGetResponse = Job;
```

### Expired Jobs Request
```typescript
interface ExpiredJobsRequest {
  limit?: number;
  offset?: number;
  search?: string;
}
```

### Expired Jobs Response
```typescript
type ExpiredJobsResponse = Job[];
```

---

## Mentorship Types

### Mentorship Request
```typescript
interface MentorshipRequest {
  id: UUID;
  mentor_id: UUID;
  mentee_id: UUID;
  message: string | null;
  goals: string | null;
  status: 'pending' | 'accepted' | 'rejected' | 'cancelled';
  created_at: ISODateTime;
  updated_at: ISODateTime;
}
```

### Mentorship Relationship
```typescript
interface MentorshipRelationship {
  id: UUID;
  mentor_id: UUID;
  mentee_id: UUID;
  status: 'active' | 'ended' | 'paused';
  started_at: ISODateTime;
  ended_at: ISODateTime | null;
}
```

### Mentorship Request Create Request
```typescript
interface MentorshipRequestCreateRequest {
  mentorId: UUID;
  message?: string;
  goals?: string;
}
```

### Mentorship Request Create Response
```typescript
type MentorshipRequestCreateResponse = void;
```

### Mentorship End Request
```typescript
interface MentorshipEndRequest {
  otherUserId: UUID;
  reason?: string;
}
```

### Mentorship End Response
```typescript
type MentorshipEndResponse = void;
```

### Mentorship Full Disconnect Request
```typescript
interface MentorshipFullDisconnectRequest {
  otherUserId: UUID;
  reason?: string;
}
```

### Mentorship Full Disconnect Response
```typescript
type MentorshipFullDisconnectResponse = void;
```

### Mentorship Request Cancel Request
```typescript
interface MentorshipRequestCancelRequest {
  requestId: UUID;
}
```

### Mentorship Request Cancel Response
```typescript
type MentorshipRequestCancelResponse = void;
```

### Mentorship Request Respond Request
```typescript
interface MentorshipRequestRespondRequest {
  requestId: UUID;
  status: 'accepted' | 'rejected' | 'cancelled';
}
```

### Mentorship Request Respond Response
```typescript
interface MentorshipRequestRespondResponse {
  relationshipId: UUID | null;
}
```

### Mentorship Relationship End Request
```typescript
interface MentorshipRelationshipEndRequest {
  relationshipId: UUID;
  reason?: string;
}
```

### Mentorship Relationship End Response
```typescript
type MentorshipRelationshipEndResponse = void;
```

### Mentorship Chat Open Request
```typescript
interface MentorshipChatOpenRequest {
  relationshipId: UUID;
}
```

### Mentorship Chat Open Response
```typescript
interface MentorshipChatOpenResponse {
  conversationId: UUID;
}
```

### User Block Request
```typescript
interface UserBlockRequest {
  otherUserId: UUID;
  reason?: string;
}
```

### User Block Response
```typescript
type UserBlockResponse = void;
```

### Mentorship Session
```typescript
interface MentorshipSession {
  id: UUID;
  mentorship_request_id: UUID;
  scheduled_start_time: ISODateTime;
  scheduled_end_time: ISODateTime;
  timezone: string;
  meeting_url: string | null;
  session_notes: string | null;
  duration_minutes: number;
  created_at: ISODateTime;
}
```

### Mentorship Session Schedule Request
```typescript
interface MentorshipSessionScheduleRequest {
  requestId: UUID;
  startTime: ISODateTime;
  endTime: ISODateTime;
  timezone?: string;
  meetingUrl?: string;
  sessionNotes?: string;
  durationMinutes?: number;
}
```

### Mentorship Session Schedule Response
```typescript
type MentorshipSessionScheduleResponse = MentorshipSession;
```

### Mentorship Meeting Link Update Request
```typescript
interface MentorshipMeetingLinkUpdateRequest {
  requestId: UUID;
  meetingUrl: string;
  sessionNotes?: string;
}
```

### Mentorship Meeting Link Update Response
```typescript
type MentorshipMeetingLinkUpdateResponse = MentorshipSession;
```

### Scheduling Conflicts Request
```typescript
interface SchedulingConflictsRequest {
  userId: UUID;
  startTime: ISODateTime;
  endTime: ISODateTime;
}
```

### Scheduling Conflicts Response
```typescript
interface SchedulingConflictsResponse {
  id: UUID;
  mentor_id: UUID;
  mentee_id: UUID;
  scheduled_start_time: ISODateTime;
  scheduled_end_time: ISODateTime;
}[];
```

---

## Notification Types

### Notification Type
```typescript
type NotificationType = 
  | 'system'
  | 'connection'
  | 'message'
  | 'event'
  | 'event_created'
  | 'event_published'
  | 'event_updated'
  | 'job'
  | 'job_posted'
  | 'job_approved'
  | 'job_applied'
  | 'application'
  | 'application_status'
  | 'mentorship'
  | 'group'
  | 'group_join_request'
  | 'group_membership_approved'
  | 'group_membership_rejected'
  | 'group_admin_risk'
  | 'group_invite_received'
  | 'group_invite_accepted'
  | 'group_approved'
  | 'group_rejected'
  | 'group_deleted'
  | 'alert';
```

### Notification Metadata
```typescript
interface NotificationMetadata {
  audience?: 'user' | 'admin';
  severity?: 'critical' | 'warning' | 'info';
  entity_id?: string;
  entity_type?: 'job' | 'event' | 'mentorship' | 'connection' | 'application' | 'group' | 'profile';
  action_required?: boolean;
  relationship_id?: string;
  status?: string;
  original_type?: string;
  group_id?: string;
  tab?: string;
  mentor_user_id?: string;
  [key: string]: any;
}
```

### Notification
```typescript
interface Notification {
  id: UUID;
  recipient_id: UUID;
  type: NotificationType;
  title: string;
  message: string;
  link?: string | null;
  metadata?: NotificationMetadata | null;
  is_read: boolean;
  read_at?: ISODateTime | null;
  created_at: ISODateTime;
}
```

### Admin Notification
```typescript
interface AdminNotification extends Notification {
  severity?: 'critical' | 'warning' | 'info';
  entity_type?: string;
  entity_id?: string;
  action_required?: boolean;
}
```

### Notification Fetch Request
```typescript
interface NotificationFetchRequest {
  limit?: number;
  offset?: number;
  type?: NotificationType;
  unreadOnly?: boolean;
  readOnly?: boolean;
}
```

### Notification Fetch Response
```typescript
type NotificationFetchResponse = Notification[];
```

### Notification Mark Read Request
```typescript
interface NotificationMarkReadRequest {
  id: UUID;
}
```

### Notification Mark Read Response
```typescript
type NotificationMarkReadResponse = void;
```

### Notification Mark Unread Request
```typescript
interface NotificationMarkUnreadRequest {
  id: UUID;
}
```

### Notification Mark Unread Response
```typescript
type NotificationMarkUnreadResponse = void;
```

### Notification Mark All Read Response
```typescript
type NotificationMarkAllReadResponse = void;
```

### Notification Unread Count Response
```typescript
type NotificationUnreadCountResponse = number;
```

### Admin Notification Fetch Request
```typescript
interface AdminNotificationFetchRequest {
  limit?: number;
  offset?: number;
  severity?: 'critical' | 'warning' | 'info';
  unreadOnly?: boolean;
}
```

### Admin Notification Fetch Response
```typescript
type AdminNotificationFetchResponse = AdminNotification[];
```

### Admin Unread Count Response
```typescript
type AdminUnreadCountResponse = number;
```

---

## Authentication Types

### Auth User
```typescript
interface AuthUser {
  id: UUID;
  email: Email;
  email_confirmed_at: ISODateTime | null;
  created_at: ISODateTime;
  updated_at: ISODateTime;
  last_sign_in_at: ISODateTime | null;
  user_metadata: object;
  app_metadata: object;
}
```

### Auth Session
```typescript
interface AuthSession {
  access_token: string;
  refresh_token: string;
  expires_in: number;
  token_type: string;
  user: AuthUser;
}
```

### Sign In Request
```typescript
interface SignInRequest {
  email: Email;
  password: string;
}
```

### Sign In Response
```typescript
interface SignInResponse {
  data: {
    user: AuthUser;
    session: AuthSession;
  };
  error: Error | null;
}
```

### Sign Up Request
```typescript
interface SignUpRequest {
  email: Email;
  password: string;
  options?: {
    data?: object;
    emailRedirectTo?: string;
  };
}
```

### Sign Up Response
```typescript
interface SignUpResponse {
  data: {
    user: AuthUser;
    session: AuthSession | null;
  };
  error: Error | null;
}
```

### Sign Out Response
```typescript
interface SignOutResponse {
  error: Error | null;
}
```

### Reset Password Request
```typescript
interface ResetPasswordRequest {
  email: Email;
  options?: {
    redirectTo?: string;
  };
}
```

### Reset Password Response
```typescript
interface ResetPasswordResponse {
  data: object;
  error: Error | null;
}
```

### Update User Request
```typescript
interface UpdateUserRequest {
  password?: string;
  data?: object;
}
```

### Update User Response
```typescript
interface UpdateUserResponse {
  data: {
    user: AuthUser;
  };
  error: Error | null;
}
```

### Verify OTP Request
```typescript
interface VerifyOTPRequest {
  email?: Email;
  token: string;
  type: 'email' | 'sms' | 'recovery' | 'signup';
}
```

### Verify OTP Response
```typescript
interface VerifyOTPResponse {
  data: {
    user: AuthUser;
    session: AuthSession | null;
  };
  error: Error | null;
}
```

### Get User Response
```typescript
interface GetUserResponse {
  data: {
    user: AuthUser | null;
  };
  error: Error | null;
}
```

### Get Session Response
```typescript
interface GetSessionResponse {
  data: {
    session: AuthSession | null;
  };
  error: Error | null;
}
```

---

## Error Types

### API Error
```typescript
interface APIError {
  message: string;
  code?: string;
  details?: string;
  hint?: string;
}
```

### Common Error Codes
```typescript
type ErrorCode = 
  | 'PGRST116' // Table not found
  | 'PGRST202' // RPC signature mismatch
  | '42501'    // RLS violation
  | '23503'    // Foreign key violation
  | '23505'    // Unique constraint violation
  | 'PGRST301' // Not found
  | 'PGRST302' // Unauthorized
  | 'PGRST303' // Forbidden
  | 'EMPLOYER_POLICY'; // Employer blocked
```

---

## Utility Types

### Pagination Request
```typescript
interface PaginationRequest {
  limit?: number;
  offset?: number;
}
```

### Pagination Response
```typescript
interface PaginationResponse<T> {
  data: T[];
  totalCount: number;
  limit: number;
  offset: number;
}
```

### Search Request
```typescript
interface SearchRequest {
  search?: string;
}
```

### Filter Request
```typescript
interface FilterRequest {
  filters?: Record<string, any>;
}
```

### Sort Request
```typescript
interface SortRequest {
  sortBy?: string;
  sortOrder?: 'asc' | 'desc';
}
```

---

## Type Guards

### IsUUID
```typescript
function isUUID(value: string): boolean {
  return /^[0-9a-f-]{36}$/i.test(value);
}
```

### IsEmail
```typescript
function isEmail(value: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
}
```

### IsISODateTime
```typescript
function isISODateTime(value: string): boolean {
  return /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}.\d{3}Z$/.test(value);
}
```

---

## Type Exports Summary

| Category | Types | Count |
|----------|-------|-------|
| Core Types | 5 | 5 |
| User & Profile | 10 | 10 |
| Admin User | 8 | 8 |
| Comment | 3 | 3 |
| Direct Message | 8 | 8 |
| Email Template | 12 | 12 |
| Group | 18 | 18 |
| Job | 6 | 6 |
| Mentorship | 18 | 18 |
| Notification | 14 | 14 |
| Authentication | 12 | 12 |
| Error | 2 | 2 |
| Utility | 4 | 4 |
| **Total** | **120** | **120** |

---

## Data Contract Validation Rules

### Required Fields
- All UUID fields must be valid UUID format
- All email fields must be valid email format
- All datetime fields must be ISO 8601 format
- All boolean fields must be true or false

### Optional Fields
- Fields marked with `| null` are optional
- Optional fields may be omitted from requests
- Optional fields in responses may be null

### Enum Values
- Role must be one of: student, alumni, employer, admin, super_admin
- Approval status must be one of: pending, approved, rejected
- Job type must be one of: full-time, part-time, contract, internship
- Experience level must be one of: entry, mid, senior, executive

### Array Fields
- Tags array must contain strings
- Array fields may be empty

### Object Fields
- Metadata fields may contain any key-value pairs
- Nested objects must match their type definitions

---

## Type Safety Notes

### TypeScript vs JavaScript
- TypeScript files (.ts) have full type definitions
- JavaScript files (.js) use JSDoc comments for type hints
- Runtime validation should be added for critical paths

### Supabase Type Generation
- Supabase can generate TypeScript types from database schema
- Run: `supabase gen types typescript --local > types/database.ts`
- Use generated types for database operations

### Type Inference
- Supabase client provides type inference for select queries
- Use generic types for RPC calls: `supabase.rpc<T>('function', params)`
- Custom types defined in this file for complex responses

---

## Migration Notes

### Adding New Types
1. Define the interface or type in the appropriate section
2. Add request/response types for new API functions
3. Update the type count summary
4. Add validation rules if needed

### Updating Existing Types
1. Make changes backward compatible when possible
2. Add new optional fields instead of removing required fields
3. Update validation rules accordingly
4. Document breaking changes

### Type Deprecation
1. Mark deprecated types with `@deprecated` JSDoc comment
2. Create new types to replace deprecated ones
3. Update API functions to use new types
4. Remove deprecated types after migration period
