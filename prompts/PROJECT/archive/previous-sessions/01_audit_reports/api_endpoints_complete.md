# API Endpoints Complete - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05  
**Total API Functions:** 100+  
**Total API Files:** 14

---

## Overview

All frontend API calls use Supabase client with:
- **RPC Functions:** `supabase.rpc()` for secure server-side operations
- **Direct Table Access:** `supabase.from().select()` for simple reads with RLS
- **Auth Operations:** `supabase.auth.*` for authentication

**Base URL:** Supabase project URL (configured in utils/supabase.js)  
**Authentication:** JWT token via Supabase Auth client  
**Rate Limits:** Supabase platform limits (configurable in Supabase dashboard)

---

## API File Index

| API File | Functions | Purpose |
|----------|-----------|---------|
| `admin.js` | 4 | Admin profile approval RPCs |
| `adminUsers.js` | 7 | Admin user management RPCs |
| `comments.js` | 3 | Group comments CRUD |
| `dm.js` | 7 | Direct messaging RPCs |
| `emailTemplates.js` | 8 | Email template management |
| `groups.js` | 26 | Groups management RPCs |
| `groups.ts` | 26 | Groups management (TypeScript) |
| `jobs.js` | 4 | Jobs feed and details |
| `keys.ts` | 0 | Query keys (not API) |
| `mentorshipApi.js` | 11 | Mentorship operations RPCs |
| `mentorshipApi.ts` | 8 | Mentorship operations (TypeScript) |
| `notifications.js` | 7 | Notifications RPCs |
| `notifications.ts` | 12 | Notifications (TypeScript) |

---

## Admin API (`admin.js`)

### 1. adminUpdateProfileApproval

**Endpoint:** `admin_update_profile_approval` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  profileId: string;      // UUID of profile to approve/reject
  decision: string;       // 'approve' | 'reject' | 'block' | 'unblock' | 'deactivate' | 'reactivate' | 'reset'
  notes?: string | null; // Optional notes for audit trail
}
```

**Response:**
```typescript
{
  success: boolean;
  profile_id: string;
  status: string;
}
```

**Used By:**
- `UserProfilePage.js` - Admin profile actions
- `AdminUsersPage.jsx` - User approval queue

---

### 2. adminListProfilesForApproval

**Endpoint:** `admin_list_profiles_for_approval` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  status?: string | null;  // 'pending' | 'approved' | 'rejected' | null
  role?: string | null;    // 'alumni' | 'student' | 'employer' | 'admin' | null
  search?: string | null;  // Search query
  limit?: number;          // Default: 50
  offset?: number;         // Default: 0
}
```

**Response:**
```typescript
{
  id: string;
  full_name: string;
  email: string;
  role: string;
  approval_status: string;
  created_at: string;
  // ... other profile fields
}[]
```

**Used By:**
- `AdminUsersPage.jsx` - User approval queue
- `UserApprovalDashboard.js` - Approval dashboard

---

### 3. adminCountProfilesForApproval

**Endpoint:** `admin_count_profiles_for_approval` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  status?: string | null;  // Same as adminListProfilesForApproval
  role?: string | null;
  search?: string | null;
}
```

**Response:**
```typescript
number // Count of profiles matching filters
```

**Used By:**
- `AdminUsersPage.jsx` - Pagination metadata
- `adminUsers.js` - fetchAdminUserGrid

---

### 4. adminGetProfileApprovalAudit

**Endpoint:** `admin_get_profile_approval_audit` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  profileId: string;  // UUID of profile
  limit?: number;     // Default: 50
  offset?: number;    // Default: 0
}
```

**Response:**
```typescript
{
  id: string;
  profile_id: string;
  action: string;
  actor_id: string;
  notes: string;
  created_at: string;
}[]
```

**Used By:**
- `UserProfilePage.js` - Audit history view

---

## Admin Users API (`adminUsers.js`)

### 5. fetchAdminUserGrid

**Endpoint:** `admin_list_profiles_for_approval` (RPC) + `admin_list_users_with_last_login` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  search?: string | null;
  role?: string | null;
  status?: string | null;
  page: number;        // 1-based
  pageSize: number;
}
```

**Response:**
```typescript
{
  rows: {
    id: string;
    full_name: string;
    email: string;
    role: string;
    approval_status: string;
    last_sign_in_at: string;
    mentor_profile_status: string;
    // ... other profile fields
  }[];
  totalCount: number;
}
```

**Used By:**
- `AdminUsersPage.jsx` - User grid
- `useAdminUsersGrid.js` - Hook

---

### 6. adminUsersUpdateProfileApproval

**Endpoint:** `admin_update_profile_approval` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  profileId: string;
  decision: string;
  notes?: string | null;
}
```

**Response:**
```typescript
{
  success: boolean;
  profile_id: string;
  status: string;
}
```

**Used By:**
- `UserProfilePage.js` - Admin actions
- `AdminUsersPage.jsx` - Bulk actions

---

### 7. adminUsersRestoreUser

**Endpoint:** `admin_restore_user` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  userId: string;      // UUID of user to restore
  reason?: string | null;
}
```

**Response:**
```typescript
{
  success: boolean;
  user_id: string;
}
```

**Used By:**
- `UserProfilePage.js` - Restore user

---

### 8. adminUsersToggleActive

**Endpoint:** `admin_toggle_active` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  userId: string;
  isActive: boolean;
  reason?: string | null;
}
```

**Response:**
```typescript
{
  success: boolean;
  user_id: string;
  is_active: boolean;
}
```

**Used By:**
- `UserProfilePage.js` - Block/unblock user

---

### 9. adminUsersSoftDelete

**Endpoint:** `admin_soft_delete_user` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  userId: string;
  reason?: string | null;
}
```

**Response:**
```typescript
{
  success: boolean;
  user_id: string;
}
```

**Used By:**
- `UserProfilePage.js` - Soft delete user

---

### 10. adminUsersPurgeData

**Endpoint:** `admin_purge_user_data` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (super_admin only)  
**Required Role:** super_admin

**Parameters:**
```typescript
{
  userId: string;
}
```

**Response:**
```typescript
{
  success: boolean;
  user_id: string;
  purged_tables: string[];
}
```

**Used By:**
- `UserProfilePage.js` - Purge user data

---

### 11. adminUsersDeleteAuthUser

**Endpoint:** `admin_delete_user_rpc` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (super_admin only)  
**Required Role:** super_admin

**Parameters:**
```typescript
{
  userId: string;
}
```

**Response:**
```typescript
{
  ok: boolean;
  status: number;
  body: string;
}
```

**Used By:**
- `UserProfilePage.js` - Delete auth user

---

## Comments API (`comments.js`)

### 12. fetchComments

**Endpoint:** `group_comments` (table)  
**Method:** GET (via select)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  postId: string;  // UUID of post
}
```

**Response:**
```typescript
{
  id: string;
  post_id: string;
  author_id: string;
  content: string;
  created_at: string;
  edited_at: string;
  is_edited: boolean;
  profiles: {
    id: string;
    full_name: string;
    avatar_url: string;
  };
}[]
```

**Used By:**
- `CommentsThread.jsx` - Load comments
- `GroupDetail.js` - Post comments

---

### 13. addComment

**Endpoint:** `group_comments` (table)  
**Method:** POST (via insert)  
**Authentication:** Required  
**Required Role:** Any authenticated user (must be group member)

**Parameters:**
```typescript
{
  postId: string;
  content: string;
  groupId: string; // For RLS check
}
```

**Response:**
```typescript
{
  id: string;
  post_id: string;
  author_id: string;
  content: string;
  created_at: string;
}
```

**Used By:**
- `CommentsThread.jsx` - Add comment
- `GroupDetail.js` - Add comment

---

### 14. editComment

**Endpoint:** `group_comments` (table)  
**Method:** PUT (via update)  
**Authentication:** Required  
**Required Role:** Comment author or group admin

**Parameters:**
```typescript
{
  commentId: string;
  content: string;
}
```

**Response:**
```typescript
{
  id: string;
  content: string;
  edited_at: string;
  is_edited: boolean;
}
```

**Used By:**
- `CommentsThread.jsx` - Edit comment

---

## Direct Messages API (`dm.js`)

### 15. ensureDmThreadWith

**Endpoint:** `ensure_dm_thread_with` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  otherUserId: string;  // UUID of other user
  metadata?: object;    // Not currently sent to RPC
}
```

**Response:**
```typescript
string // Thread UUID
```

**Used By:**
- `MessagingSystem.js` - Ensure thread exists
- `NewConversationModal.js` - Create conversation
- `useOpenMentorshipChat.js` - Open mentorship chat

---

### 16. sendDmMessage

**Endpoint:** `send_dm_message` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user (must be connected)

**Parameters:**
```typescript
{
  threadId: string;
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

**Response:**
```typescript
string // Message ID
```

**Used By:**
- `ChatWindow.js` - Send message
- `MessagingSystem.js` - Send message

---

### 17. fetchMyThreads

**Endpoint:** `v_my_dm_threads` (view)  
**Method:** GET (via select)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:**
```typescript
{
  thread_id: string;
  other_user_id: string;
  other_user_name: string;
  other_user_avatar: string;
  last_message: string;
  last_message_at: string;
  unread_count: number;
}[]
```

**Used By:**
- `MessagingSystem.js` - Load conversation list
- `ConversationList.js` - Thread list

---

### 18. findMyThreadById

**Endpoint:** `v_my_dm_threads` (view)  
**Method:** GET (via select, filtered client-side)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  threadId: string;
}
```

**Response:**
```typescript
{
  thread_id: string;
  other_user_id: string;
  // ... other thread fields
} | null
```

**Used By:**
- `MessagingSystem.js` - Find thread by ID

---

### 19. findMyThreadByOtherUserId

**Endpoint:** `v_my_dm_threads` (view)  
**Method:** GET (via select, filtered client-side)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  otherUserId: string;
}
```

**Response:**
```typescript
{
  thread_id: string;
  other_user_id: string;
  // ... other thread fields
} | null
```

**Used By:**
- `MessagingSystem.js` - Find thread by user

---

### 20. fetchThreadMessages

**Endpoint:** `dm_messages` (table)  
**Method:** GET (via select)  
**Authentication:** Required  
**Required Role:** Any authenticated user (must be thread participant)

**Parameters:**
```typescript
{
  threadId: string;
  since?: string;  // ISO datetime for incremental load
}
```

**Response:**
```typescript
{
  id: string;
  thread_id: string;
  sender_id: string;
  body: string;
  content: string;
  message_type: string;
  attachment_url: string;
  file_name: string;
  file_size: number;
  mime_type: string;
  created_at: string;
  read_at: string;
}[]
```

**Used By:**
- `ChatWindow.js` - Load messages
- `MessagingSystem.js` - Load messages

---

### 21. mapDmErrorToMessage

**Endpoint:** N/A (utility function)  
**Method:** N/A  
**Authentication:** N/A  
**Required Role:** N/A

**Parameters:**
```typescript
{
  error: Error;
}
```

**Response:**
```typescript
string // User-friendly error message
```

**Used By:**
- `ChatWindow.js` - Error handling
- `MessagingSystem.js` - Error handling

---

## Email Templates API (`emailTemplates.js`)

### 22. getEmailTemplates

**Endpoint:** `get_email_templates` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateKey?: string;
  category?: string;
  isActive?: boolean;
  search?: string;
  limit?: number;   // Default: 50
  offset?: number;  // Default: 0
}
```

**Response:**
```typescript
{
  id: string;
  template_key: string;
  subject: string;
  html_content: string;
  text_content: string;
  category: string;
  is_active: boolean;
  created_at: string;
}[]
```

**Used By:**
- `EmailTemplateManager.jsx` - Load templates
- `EmailTemplateEditor.jsx` - Load template

---

### 23. getEmailTemplateById

**Endpoint:** `get_email_template_by_id` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateId: string;
}
```

**Response:**
```typescript
{
  id: string;
  template_key: string;
  subject: string;
  html_content: string;
  text_content: string;
  category: string;
  is_active: boolean;
  created_at: string;
}
```

**Used By:**
- `EmailTemplateEditor.jsx` - Load single template

---

### 24. createEmailTemplate

**Endpoint:** `create_email_template` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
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

**Response:**
```typescript
{
  id: string;
  template_key: string;
  subject: string;
  // ... other fields
}
```

**Used By:**
- `EmailTemplateEditor.jsx` - Create template

---

### 25. updateEmailTemplate

**Endpoint:** `update_email_template` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateId: string;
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

**Response:**
```typescript
{
  id: string;
  template_key: string;
  subject: string;
  // ... other fields
}
```

**Used By:**
- `EmailTemplateEditor.jsx` - Update template

---

### 26. deleteEmailTemplate

**Endpoint:** `delete_email_template` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateId: string;
}
```

**Response:**
```typescript
{
  success: boolean;
  template_id: string;
}
```

**Used By:**
- `EmailTemplateManager.jsx` - Delete template

---

### 27. getEmailTemplateVersions

**Endpoint:** `get_email_template_versions` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateId: string;
  limit?: number;   // Default: 20
  offset?: number;  // Default: 0
}
```

**Response:**
```typescript
{
  id: string;
  template_id: string;
  version_number: number;
  html_content: string;
  text_content: string;
  change_notes: string;
  created_at: string;
}[]
```

**Used By:**
- `EmailTemplateEditor.jsx` - Load version history

---

### 28. rollbackEmailTemplateVersion

**Endpoint:** `rollback_email_template_version` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateId: string;
  versionNumber: number;
}
```

**Response:**
```typescript
{
  id: string;
  template_id: string;
  version_number: number;
  // ... other fields
}
```

**Used By:**
- `EmailTemplateEditor.jsx` - Rollback to version

---

### 29. testSendEmailTemplate

**Endpoint:** `test_send_email_template` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  templateKey: string;
  testEmail: string;
  templateData?: object;
}
```

**Response:**
```typescript
{
  success: boolean;
  message: string;
}
```

**Used By:**
- `EmailTemplateEditor.jsx` - Test send

---

## Groups API (`groups.js` / `groups.ts`)

### 30. createGroup

**Endpoint:** `create_group_and_add_admin` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** alumni, admin, super_admin (employers blocked)

**Parameters:**
```typescript
{
  name: string;
  description?: string;
  isPrivate?: boolean;
  tags?: string[];
  alumniOnly?: boolean;
}
```

**Response:**
```typescript
string // Group UUID
```

**Used By:**
- `CreateGroup.js` - Create group
- `GroupsList.js` - Create group

---

### 31. fetchGroupsRpc

**Endpoint:** `list_groups_for_current_user` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** alumni, student, admin, super_admin (employers blocked)

**Parameters:** None

**Response:**
```typescript
{
  id: string;
  name: string;
  description: string;
  is_private: boolean;
  is_approved: boolean;
  is_archived: boolean;
  alumni_only: boolean;
  tags: string[];
  created_at: string;
}[]
```

**Used By:**
- `GroupsList.js` - Load groups
- `MyGroupsWidget.jsx` - Load user groups

---

### 32. fetchGroupsPagedRpc

**Endpoint:** `list_groups_for_current_user_paged` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** alumni, student, admin, super_admin (employers blocked)

**Parameters:**
```typescript
{
  limit?: number;   // Default: 20
  offset?: number;  // Default: 0
}
```

**Response:**
```typescript
{
  id: string;
  name: string;
  // ... same as fetchGroupsRpc
}[]
```

**Used By:**
- `GroupsList.js` - Paginated load

---

### 33. fetchGroups

**Endpoint:** `groups` (table) or `list_groups_for_current_user` (RPC)  
**Method:** GET (via select) or POST (via RPC)  
**Authentication:** Required  
**Required Role:** alumni, student, admin, super_admin (employers blocked)

**Parameters:**
```typescript
{
  isAdmin?: boolean;
}
```

**Response:**
```typescript
{
  id: string;
  name: string;
  description: string;
  is_private: boolean;
  is_approved: boolean;
  is_archived: boolean;
  alumni_only: boolean;
  tags: string[];
  created_at: string;
}[]
```

**Used By:**
- `GroupsList.js` - Legacy load

---

### 34. fetchGroup

**Endpoint:** `groups` (table) + `group_members` (table)  
**Method:** GET (via select)  
**Authentication:** Required  
**Required Role:** alumni, student, admin, super_admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  userId?: string;
}
```

**Response:**
```typescript
{
  group: {
    id: string;
    name: string;
    description: string;
    // ... all group fields
  };
  myMembership: {
    role: 'admin' | 'member';
    status: string;
  } | null;
}
```

**Used By:**
- `GroupDetail.js` - Load group
- `GroupManage.jsx` - Load group

---

### 35. setAdminOnlyPosts

**Endpoint:** `set_group_admin_only_posts` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin, site admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  on: boolean;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Toggle admin-only posts

---

### 36. setArchived

**Endpoint:** `groups` (table)  
**Method:** PUT (via update)  
**Authentication:** Required  
**Required Role:** group admin, site admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  on: boolean;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Archive group

---

### 37. approveGroup

**Endpoint:** `groups` (table)  
**Method:** PUT (via update)  
**Authentication:** Required  
**Required Role:** site admin only

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Approve group (legacy)
- `AdminGroupsPage.jsx` - Approve group

---

### 38. createPost

**Endpoint:** `group_posts` (table)  
**Method:** POST (via insert)  
**Authentication:** Required  
**Required Role:** group member (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  content: string;
  userId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Create post

---

### 39. updatePost

**Endpoint:** `group_posts` (table)  
**Method:** PUT (via update)  
**Authentication:** Required  
**Required Role:** post author or group admin (employers blocked)

**Parameters:**
```typescript
{
  postId: string;
  content: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Update post

---

### 40. deletePost

**Endpoint:** `group_posts` (table)  
**Method:** DELETE (via delete)  
**Authentication:** Required  
**Required Role:** post author or group admin (employers blocked)

**Parameters:**
```typescript
{
  postId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Delete post

---

### 41. createComment

**Endpoint:** `group_comments` (table)  
**Method:** POST (via insert)  
**Authentication:** Required  
**Required Role:** group member (employers blocked)

**Parameters:**
```typescript
{
  postId: string;
  groupId: string;
  content: string;
  userId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Create comment

---

### 42. updateComment

**Endpoint:** `group_comments` (table)  
**Method:** PUT (via update)  
**Authentication:** Required  
**Required Role:** comment author or group admin (employers blocked)

**Parameters:**
```typescript
{
  id: string;
  content: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Update comment

---

### 43. deleteComment

**Endpoint:** `group_comments` (table)  
**Method:** DELETE (via delete)  
**Authentication:** Required  
**Required Role:** comment author or group admin (employers blocked)

**Parameters:**
```typescript
{
  id: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Delete comment

---

### 44. joinGroupRpc

**Endpoint:** `join_group` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** alumni, student, admin, super_admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:**
```typescript
'active' | 'pending' // Membership status
```

**Used By:**
- `GroupDetail.js` - Join group
- `GroupsList.js` - Join group

---

### 45. inviteMemberByEmail

**Endpoint:** `invite_member_by_email` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  email: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Invite member

---

### 46. listPendingMembers

**Endpoint:** `list_pending_members` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:**
```typescript
{
  user_id: string;
  requested_at: string;
}[]
```

**Used By:**
- `GroupManage.jsx` - Load pending members

---

### 47. approveGroupMember

**Endpoint:** `approve_group_member` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  userId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Approve member

---

### 48. rejectGroupMember

**Endpoint:** `reject_group_member` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  userId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Reject member

---

### 49. setMemberRoleRpc

**Endpoint:** `set_member_role` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  userId: string;
  role: 'member' | 'admin';
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Promote/demote member

---

### 50. removeMemberRpc

**Endpoint:** `remove_member` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  userId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Remove member

---

### 51. leaveGroupRpc

**Endpoint:** `leave_group` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group member (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupDetail.js` - Leave group

---

### 52. approveGroupRpc

**Endpoint:** `approve_group` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** site admin only

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `AdminGroupsPage.jsx` - Approve group
- `GroupManage.jsx` - Approve group

---

### 53. rejectGroupRpc

**Endpoint:** `reject_group` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** site admin only

**Parameters:**
```typescript
{
  groupId: string;
  reason?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `AdminGroupsPage.jsx` - Reject group
- `GroupManage.jsx` - Reject group

---

### 54. archiveGroupRpc

**Endpoint:** `archive_group` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** site admin or group admin

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `AdminGroupsPage.jsx` - Archive group
- `GroupManage.jsx` - Archive group

---

### 55. deleteGroupRpc

**Endpoint:** `delete_group_secure` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** super_admin only

**Parameters:**
```typescript
{
  groupId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `AdminGroupsPage.jsx` - Delete group

---

### 56. setAlumniOnly

**Endpoint:** `set_group_alumni_only` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  alumniOnly: boolean;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Toggle alumni-only

---

### 57. updateGroupAvatarRpc

**Endpoint:** `update_group_avatar` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** group admin (employers blocked)

**Parameters:**
```typescript
{
  groupId: string;
  url: string | null;
}
```

**Response:** None (error if fails)

**Used By:**
- `GroupManage.jsx` - Update avatar

---

## Jobs API (`jobs.js`)

### 58. fetchJobsFeed

**Endpoint:** `get_jobs_public_v5` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Optional (public for approved jobs)  
**Required Role:** Any

**Parameters:**
```typescript
{
  limit?: number;
  offset?: number;
  sortBy?: string;        // Default: 'created_at'
  sortOrder?: string;     // Default: 'desc'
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

**Response:**
```typescript
{
  id: string;
  title: string;
  company_name: string;
  location: string;
  job_type: string;
  experience_level: string;
  salary_min: number;
  salary_max: number;
  description: string;
  created_at: string;
  // ... other job fields
}[]
```

**Used By:**
- `JobsPage.jsx` - Load jobs feed
- `useExpiredJobs.js` - Load expired jobs

---

### 59. fetchJobById

**Endpoint:** `get_job_details` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Optional  
**Required Role:** Any

**Parameters:**
```typescript
{
  jobId: string;
}
```

**Response:**
```typescript
{
  id: string;
  title: string;
  company_name: string;
  location: string;
  job_type: string;
  experience_level: string;
  salary_min: number;
  salary_max: number;
  description: string;
  requirements: string;
  responsibilities: string;
  benefits: string;
  created_at: string;
  // ... other job fields
}
```

**Used By:**
- `JobDetails.js` - Load job details

---

### 60. fetchExpiredJobsAdmin

**Endpoint:** `get_expired_jobs_admin` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  limit?: number;
  offset?: number;
  search?: string;
}
```

**Response:**
```typescript
{
  id: string;
  title: string;
  company_name: string;
  expiry_date: string;
  // ... other job fields
}[]
```

**Used By:**
- `useExpiredJobs.js` - Load expired jobs (admin)

---

### 61. fetchMyExpiredJobs

**Endpoint:** `get_my_expired_jobs` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (employer)  
**Required Role:** employer

**Parameters:**
```typescript
{
  limit?: number;
  offset?: number;
  search?: string;
}
```

**Response:**
```typescript
{
  id: string;
  title: string;
  company_name: string;
  expiry_date: string;
  // ... other job fields
}[]
```

**Used By:**
- `useExpiredJobs.js` - Load expired jobs (employer)

---

## Mentorship API (`mentorshipApi.js` / `mentorshipApi.ts`)

### 62. createMentorshipRequest

**Endpoint:** `mentorship_request_create` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** student, alumni (mentee)

**Parameters:**
```typescript
{
  mentorId: string;
  message?: string;
  goals?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MentorProfile.js` - Send request
- `FindMentorsPage.jsx` - Send request

---

### 63. endAllMentorshipsWithUser

**Endpoint:** `mentorship_end_all_between` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  otherUserId: string;
  reason?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MyMentorship.js` - End relationship
- `MentorshipStatus.js` - End relationship

---

### 64. fullDisconnectFromUser

**Endpoint:** `mentorship_full_disconnect` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  otherUserId: string;
  reason?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MyMentorship.js` - Full disconnect
- `MentorshipStatus.js` - Full disconnect

---

### 65. cancelMentorshipRequest

**Endpoint:** `mentorship_request_cancel` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Request sender (mentee)

**Parameters:**
```typescript
{
  requestId: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MyRequestsPage.jsx` - Cancel request
- `RequestsPanel.jsx` - Cancel request

---

### 66. respondToMentorshipRequest

**Endpoint:** `mentorship_request_respond` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Request recipient (mentor)

**Parameters:**
```typescript
{
  requestId: string;
  status: 'accepted' | 'rejected' | 'cancelled';
}
```

**Response:**
```typescript
{
  relationshipId: string | null;
}
```

**Used By:**
- `RequestsToMePage.jsx` - Respond to request
- `RequestsPanel.jsx` - Respond to request

---

### 67. endMentorshipRelationship

**Endpoint:** `mentorship_relationship_end` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Relationship participant

**Parameters:**
```typescript
{
  relationshipId: string;
  reason?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MyMentorship.js` - End relationship
- `MentorshipStatus.js` - End relationship

---

### 68. openMentorshipChat

**Endpoint:** `mentorship_open_chat` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Relationship participant

**Parameters:**
```typescript
{
  relationshipId: string;
}
```

**Response:**
```typescript
{
  conversationId: string;
}
```

**Used By:**
- `MyMentorship.js` - Open chat
- `useOpenMentorshipChat.js` - Open chat
- `ScheduleSession.jsx` - Open chat

---

### 69. blockUser

**Endpoint:** `user_block` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  otherUserId: string;
  reason?: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `MyMentorship.js` - Block user
- `MentorshipStatus.js` - Block user

---

### 70. scheduleMentorshipSession

**Endpoint:** `schedule_mentorship_video_session` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Relationship participant

**Parameters:**
```typescript
{
  requestId: string;
  startTime: string;      // ISO datetime
  endTime: string;        // ISO datetime
  timezone?: string;      // Default: 'Asia/Kolkata'
  meetingUrl?: string;
  sessionNotes?: string;
  durationMinutes?: number; // Default: 30
}
```

**Response:**
```typescript
{
  id: string;
  scheduled_start_time: string;
  scheduled_end_time: string;
  // ... other session fields
}
```

**Used By:**
- `ScheduleSession.jsx` - Schedule session

---

### 71. updateMeetingLink

**Endpoint:** `update_mentorship_meeting_link` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Relationship participant

**Parameters:**
```typescript
{
  requestId: string;
  meetingUrl: string;
  sessionNotes?: string;
}
```

**Response:**
```typescript
{
  id: string;
  meeting_url: string;
  session_notes: string;
}
```

**Used By:**
- `ScheduleSession.jsx` - Update meeting link

---

### 72. checkSchedulingConflicts

**Endpoint:** `mentorship_requests` (table)  
**Method:** GET (via select)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  userId: string;
  startTime: string;
  endTime: string;
}
```

**Response:**
```typescript
{
  id: string;
  mentor_id: string;
  mentee_id: string;
  scheduled_start_time: string;
  scheduled_end_time: string;
}[]
```

**Used By:**
- `ScheduleSession.jsx` - Check conflicts

---

## Notifications API (`notifications.js` / `notifications.ts`)

### 73. fetchNotifications

**Endpoint:** `get_notifications_paginated` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  limit?: number;      // Default: 12, max: 12
  offset?: number;     // Default: 0
  unreadOnly?: boolean;
  readOnly?: boolean;
}
```

**Response:**
```typescript
{
  id: string;
  recipient_id: string;
  type: string;
  title: string;
  message: string;
  link?: string;
  metadata?: object;
  is_read: boolean;
  read_at?: string;
  created_at: string;
}[]
```

**Used By:**
- `NotificationsPage.js` - Load notifications
- `useNotifications.ts` - Hook

---

### 74. markOneRead

**Endpoint:** `mark_notification_read` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Notification recipient

**Parameters:**
```typescript
{
  id: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `NotificationsPage.js` - Mark as read
- `NotificationItem.jsx` - Mark as read

---

### 75. markOneUnread

**Endpoint:** `mark_notification_unread` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Notification recipient

**Parameters:**
```typescript
{
  id: string;
}
```

**Response:** None (error if fails)

**Used By:**
- `NotificationsPage.js` - Mark as unread
- `NotificationItem.jsx` - Mark as unread

---

### 76. markAllRead

**Endpoint:** `mark_all_notifications_read` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:** None (error if fails)

**Used By:**
- `NotificationsPage.js` - Mark all as read

---

### 77. getBellUnreadCount

**Endpoint:** `get_unread_notification_count` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:**
```typescript
number // Unread count
```

**Used By:**
- `useNotifications.ts` - Hook
- `useGlobalBadges.js` - Badge count

---

### 78. subscribeMyNotifications

**Endpoint:** `notifications` (table) - Realtime  
**Method:** POSTGRES_CHANGES (via Supabase Realtime)  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  userId: string;
  onChange: (payload: any) => void;
}
```

**Response:**
```typescript
{
  unsubscribe: () => void;
}
```

**Used By:**
- `useNotifications.ts` - Realtime subscription

---

### 79. fetchAdminNotifications

**Endpoint:** `admin_bell_notifications` (view)  
**Method:** GET (via select)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  limit?: number;
  offset?: number;
  severity?: 'critical' | 'warning' | 'info';
  unreadOnly?: boolean;
}
```

**Response:**
```typescript
{
  id: string;
  recipient_id: string;
  type: string;
  title: string;
  message: string;
  severity: string;
  metadata?: object;
  is_read: boolean;
  created_at: string;
}[]
```

**Used By:**
- Admin notification components

---

### 80. getAdminUnreadCount

**Endpoint:** `get_admin_unread_count` (RPC)  
**Method:** POST (via RPC)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:** None

**Response:**
```typescript
number // Unread admin count
```

**Used By:**
- Admin notification hooks

---

### 81. subscribeAdminNotifications

**Endpoint:** `notifications` (table) - Realtime  
**Method:** POSTGRES_CHANGES (via Supabase Realtime)  
**Authentication:** Required (admin/super_admin)  
**Required Role:** admin, super_admin

**Parameters:**
```typescript
{
  userId: string;
  onChange: (payload: any) => void;
}
```

**Response:**
```typescript
{
  unsubscribe: () => void;
}
```

**Used By:**
- Admin notification hooks

---

### 82. sanitizeNotificationLink

**Endpoint:** N/A (utility function)  
**Method:** N/A  
**Authentication:** N/A  
**Required Role:** N/A

**Parameters:**
```typescript
{
  link?: string;
}
```

**Response:**
```typescript
string | null // Sanitized link
```

**Used By:**
- `NotificationItem.jsx` - Link sanitization
- `notifications.ts` - Link processing

---

### 83. deriveNotificationLink

**Endpoint:** N/A (utility function)  
**Method:** N/A  
**Authentication:** N/A  
**Required Role:** N/A

**Parameters:**
```typescript
{
  notification: Notification;
}
```

**Response:**
```typescript
string | null // Derived link
```

**Used By:**
- `NotificationItem.jsx` - Link derivation
- `notifications.ts` - Link processing

---

### 84. getNotificationLink

**Endpoint:** N/A (utility function)  
**Method:** N/A  
**Authentication:** N/A  
**Required Role:** N/A

**Parameters:**
```typescript
{
  notification: Notification;
}
```

**Response:**
```typescript
string // Final safe link
```

**Used By:**
- `NotificationItem.jsx` - Get link
- `notifications.ts` - Link processing

---

## Authentication Endpoints (Supabase Auth)

These are called directly via `supabase.auth.*` without API wrappers.

### 85. signInWithPassword

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** None (public)  
**Required Role:** None

**Parameters:**
```typescript
{
  email: string;
  password: string;
}
```

**Response:**
```typescript
{
  data: {
    user: User;
    session: Session;
  };
  error: Error | null;
}
```

**Used By:**
- `Login.js` - User login

---

### 86. signUp

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** None (public)  
**Required Role:** None

**Parameters:**
```typescript
{
  email: string;
  password: string;
  options?: {
    data?: object;
    emailRedirectTo?: string;
  };
}
```

**Response:**
```typescript
{
  data: {
    user: User;
    session: Session | null;
  };
  error: Error | null;
}
```

**Used By:**
- `Register.js` - User registration
- `EnhancedRegister.js` - Enhanced registration

---

### 87. signOut

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:**
```typescript
{
  error: Error | null;
}
```

**Used By:**
- `Navigation.js` - Logout

---

### 88. resetPasswordForEmail

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** None (public)  
**Required Role:** None

**Parameters:**
```typescript
{
  email: string;
  options?: {
    redirectTo?: string;
  };
}
```

**Response:**
```typescript
{
  data: object;
  error: Error | null;
}
```

**Used By:**
- `ForgotPassword.js` - Password reset

---

### 89. updateUser

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** Required  
**Required Role:** Any authenticated user

**Parameters:**
```typescript
{
  password?: string;
  data?: object;
}
```

**Response:**
```typescript
{
  data: {
    user: User;
  };
  error: Error | null;
}
```

**Used By:**
- `UpdatePassword.js` - Update password
- `Profile.js` - Update profile

---

### 90. verifyOtp

**Endpoint:** Supabase Auth API  
**Method:** POST  
**Authentication:** None (public)  
**Required Role:** None

**Parameters:**
```typescript
{
  email?: string;
  token: string;
  type: 'email' | 'sms' | 'recovery' | 'signup';
}
```

**Response:**
```typescript
{
  data: {
    user: User;
    session: Session | null;
  };
  error: Error | null;
}
```

**Used By:**
- `VerifyEmailPage.js` - Email verification

---

### 91. getUser

**Endpoint:** Supabase Auth API  
**Method:** GET  
**Authentication:** Required (JWT)  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:**
```typescript
{
  data: {
    user: User | null;
  };
  error: Error | null;
}
```

**Used By:**
- Multiple components - Get current user

---

### 92. getSession

**Endpoint:** Supabase Auth API  
**Method:** GET  
**Authentication:** Required (JWT)  
**Required Role:** Any authenticated user

**Parameters:** None

**Response:**
```typescript
{
  data: {
    session: Session | null;
  };
  error: Error | null;
}
```

**Used By:**
- `AuthCallback.js` - OAuth callback
- `AuthListener.js` - Auth state listener

---

## Summary Statistics

| Category | Endpoints | RPC Functions | Direct Table Access | Auth Functions |
|----------|-----------|---------------|---------------------|---------------|
| Admin | 11 | 11 | 0 | 0 |
| Admin Users | 7 | 7 | 0 | 0 |
| Comments | 3 | 0 | 3 | 0 |
| Direct Messages | 7 | 2 | 1 | 0 |
| Email Templates | 8 | 8 | 0 | 0 |
| Groups | 28 | 18 | 10 | 0 |
| Jobs | 4 | 4 | 0 | 0 |
| Mentorship | 11 | 10 | 1 | 0 |
| Notifications | 12 | 6 | 1 | 0 |
| Auth | 8 | 0 | 0 | 8 |
| **Total** | **99** | **66** | **16** | **8** |

---

## Authentication Requirements

### Public Endpoints (No Auth Required)
- `signInWithPassword` - Login
- `signUp` - Registration
- `resetPasswordForEmail` - Password reset
- `verifyOtp` - Email verification
- `fetchJobsFeed` - Public jobs feed
- `fetchJobById` - Public job details

### Authenticated Endpoints (JWT Required)
- All other endpoints require valid JWT token
- Token automatically included by Supabase client
- Token refresh handled by Supabase client

### Role-Based Endpoints
- **Admin/Super Admin Only:** 11 endpoints
- **Employer Only:** 2 endpoints (expired jobs)
- **Group Admin Only:** 8 endpoints
- **Connection Required:** 2 endpoints (DM)

---

## Rate Limits

No explicit rate limits configured in frontend API layer. Rate limiting is handled by:
- Supabase platform limits (configurable in dashboard)
- RLS policies for database operations
- Backend RPC rate limiting (if configured)

---

## Missing or Potentially Broken Endpoints

### Potentially Missing RPCs
The following RPCs are called but may not exist in database:
- `admin_list_users_with_last_login` - Called in adminUsers.js
- `get_admin_unread_count` - Called in notifications.ts
- `admin_restore_user` - Called in adminUsers.js

### Legacy Functions
- `fetchGroups` - Direct table access, should use RPC
- `approveGroup` - Direct table update, should use RPC
- `setArchived` - Direct table update, should use RPC

### Deprecated Functions
- `joinPublicGroup` - Deprecated, use `joinGroupRpc`
- `requestJoinPrivateGroup` - Deprecated, use `joinGroupRpc`
- `decideJoinRequest` - Deprecated, use `approveGroupMember`/`rejectGroupMember`
- `addMember` - Deprecated, use `approveGroupMember`

---

## Data Flow Patterns

### 1. RPC Pattern (Preferred)
```typescript
const { data, error } = await supabase.rpc('function_name', {
  param1: value1,
  param2: value2,
});
if (error) throw error;
return data;
```

### 2. Direct Table Access Pattern
```typescript
const { data, error } = await supabase
  .from('table_name')
  .select('*')
  .eq('column', value);
if (error) throw error;
return data;
```

### 3. Auth Pattern
```typescript
const { data, error } = await supabase.auth.signInWithPassword({
  email,
  password,
});
if (error) throw error;
return data;
```

---

## Error Handling

All API functions follow this pattern:
```typescript
try {
  const result = await apiFunction(params);
  return result;
} catch (error) {
  // Error thrown by API function
  // Handle in component
}
```

Common error codes:
- `PGRST116` - Table not found
- `PGRST202` - RPC signature mismatch
- `42501` - RLS violation
- `23503` - Foreign key violation
- `23505` - Unique constraint violation
