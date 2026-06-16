# API Authentication, Roles & Issues - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Authentication Requirements

### Public Endpoints (No Authentication Required)

| API Function | Endpoint | Purpose |
|--------------|----------|---------|
| `signInWithPassword` | Supabase Auth API | User login |
| `signUp` | Supabase Auth API | User registration |
| `resetPasswordForEmail` | Supabase Auth API | Password reset |
| `verifyOtp` | Supabase Auth API | Email verification |
| `fetchJobsFeed` | `get_jobs_public_v5` (RPC) | Public jobs feed |
| `fetchJobById` | `get_job_details` (RPC) | Public job details |

**Total Public Endpoints:** 6

### Authenticated Endpoints (JWT Required)

All other 93+ endpoints require valid JWT token. Authentication is handled by:
- Supabase Auth client automatically includes JWT in requests
- Token refresh handled automatically by Supabase client
- RLS policies enforce authentication at database level

**Total Authenticated Endpoints:** 93+

### Authentication Flow

1. **Login Flow:**
   - User calls `signInWithPassword` with email/password
   - Supabase returns JWT access token and refresh token
   - Tokens stored in browser (localStorage/cookies)
   - Subsequent requests include JWT automatically

2. **Token Refresh:**
   - Supabase client automatically refreshes expired tokens
   - Uses refresh token to get new access token
   - Seamless user experience

3. **Logout Flow:**
   - User calls `signOut`
   - Tokens cleared from browser
   - User redirected to login page

4. **Session Check:**
   - `getUser` called on app load
   - `getSession` called periodically
   - Auth state managed via context/hook

---

## Required User Roles

### Admin/Super Admin Only (11 endpoints)

| API Function | Purpose | Super Admin Only |
|--------------|---------|-------------------|
| `adminUpdateProfileApproval` | Approve/reject profiles | No |
| `adminListProfilesForApproval` | List profiles for approval | No |
| `adminCountProfilesForApproval` | Count profiles for approval | No |
| `adminGetProfileApprovalAudit` | Get approval audit | No |
| `fetchAdminUserGrid` | Admin user grid | No |
| `adminUsersUpdateProfileApproval` | Update profile approval | No |
| `adminUsersPurgeData` | Purge user data | **Yes** |
| `adminUsersDeleteAuthUser` | Delete auth user | **Yes** |
| `deleteGroupRpc` | Delete group permanently | **Yes** |
| `fetchAdminNotifications` | Admin notifications | No |
| `getAdminUnreadCount` | Admin unread count | No |

**Role Check:** `role === 'admin' || role === 'super_admin'`

---

### Employer Only (2 endpoints)

| API Function | Purpose |
|--------------|---------|
| `fetchMyExpiredJobs` | Load expired jobs posted by employer |
| `fetchExpiredJobsAdmin` | Load expired jobs (admin variant) |

**Role Check:** `role === 'employer'`

**Additional Requirement:** Employer must be `approved` (checked via `ApprovedGuard`)

---

### Group Admin Only (8 endpoints)

| API Function | Purpose |
|--------------|---------|
| `setAdminOnlyPosts` | Toggle admin-only posts |
| `inviteMemberByEmail` | Invite member by email |
| `listPendingMembers` | List pending join requests |
| `approveGroupMember` | Approve pending member |
| `rejectGroupMember` - Reject pending member |
| `setMemberRoleRpc` | Promote/demote member |
| `removeMemberRpc` | Remove member |
| `setAlumniOnly` | Toggle alumni-only flag |

**Role Check:** User must be group admin OR site admin

**Additional Requirement:** Employers blocked via `guardEmployers()`

---

### Site Admin Only (3 endpoints)

| API Function | Purpose |
|--------------|---------|
| `approveGroupRpc` | Approve group |
| `rejectGroupRpc` | Reject group |
| `archiveGroupRpc` | Archive group |

**Role Check:** `role === 'admin' || role === 'super_admin'`

---

### Connection Required (2 endpoints)

| API Function | Purpose |
|--------------|---------|
| `sendDmMessage` | Send direct message |
| `ensureDmThreadWith` | Ensure DM thread exists |

**Role Check:** Users must be connected (checked via RLS/trigger)

**Error Message:** "You must be connected to this user to send messages."

---

### Alumni/Student Only (Employers Blocked)

All group-related APIs block employers:
- `createGroup`
- `fetchGroupsRpc`
- `fetchGroupsPagedRpc`
- `joinGroupRpc`
- All group mutation APIs

**Role Check:** `role !== 'employer'`

**Implementation:** `guardEmployers()` function throws error for employers

---

### Role Summary

| Role | Accessible Endpoints | Count |
|------|---------------------|-------|
| **Public** | 6 | 6 |
| **Student** | 85+ | 85+ |
| **Alumni** | 90+ | 90+ |
| **Employer** | 50+ | 50+ |
| **Group Admin** | 95+ | 95+ |
| **Admin** | 99 | 99 |
| **Super Admin** | 99 | 99 |

**Note:** Counts are approximate and overlap significantly

---

## Missing or Potentially Broken Endpoints

### Potentially Missing RPCs

The following RPCs are called in frontend but may not exist in database:

#### 1. admin_list_users_with_last_login

**Called By:** `adminUsers.js` - `fetchAdminUserGrid`

**Purpose:** Fetch last sign-in times for admin user grid

**Status:** ⚠️ **POTENTIALLY MISSING**

**Impact:** If missing, last login column will show fallback (created_at)

**Validation SQL:**
```sql
SELECT routine_name 
FROM information_schema.routines 
WHERE routine_schema = 'public' 
AND routine_name = 'admin_list_users_with_last_login';
```

**Fallback:** Code handles error gracefully and uses created_at

---

#### 2. get_admin_unread_count

**Called By:** `notifications.ts` - `getAdminUnreadCount`

**Purpose:** Get unread admin notification count

**Status:** ⚠️ **POTENTIALLY MISSING**

**Impact:** If missing, admin unread count will be 0

**Validation SQL:**
```sql
SELECT routine_name 
FROM information_schema.routines 
WHERE routine_schema = 'public' 
AND routine_name = 'get_admin_unread_count';
```

**Fallback:** Code handles error and returns 0

---

#### 3. admin_restore_user

**Called By:** `adminUsers.js` - `adminUsersRestoreUser`

**Purpose:** Restore soft-deleted user

**Status:** ⚠️ **POTENTIALLY MISSING**

**Impact:** If missing, user restore will fail

**Validation SQL:**
```sql
SELECT routine_name 
FROM information_schema.routines 
WHERE routine_schema = 'public' 
AND routine_name = 'admin_restore_user';
```

**Fallback:** No fallback, will throw error

---

### Legacy Functions (Should Be Replaced)

#### 1. fetchGroups (Direct Table Access)

**Current Implementation:** Direct `groups` table access with client-side filtering

**Should Use:** `fetchGroupsRpc` (RPC with server-side filtering)

**Issues:**
- Client-side filtering less efficient
- RLS policies may not be properly enforced
- Employer blocking not enforced at database level

**Recommendation:** Migrate all calls to `fetchGroupsRpc`

---

#### 2. approveGroup (Direct Table Update)

**Current Implementation:** Direct `groups` table update

**Should Use:** `approveGroupRpc` (RPC with proper checks)

**Issues:**
- No audit trail
- No permission checks at database level
- No notification triggers

**Recommendation:** Migrate all calls to `approveGroupRpc`

---

#### 3. setArchived (Direct Table Update)

**Current Implementation:** Direct `groups` table update

**Should Use:** `archiveGroupRpc` (RPC with proper checks)

**Issues:**
- No audit trail
- No permission checks at database level
- No notification triggers

**Recommendation:** Migrate all calls to `archiveGroupRpc`

---

### Deprecated Functions

The following functions are marked as deprecated but still exist:

#### 1. joinPublicGroup

**Status:** Deprecated

**Replacement:** `joinGroupRpc`

**Migration:** All calls already migrated

---

#### 2. requestJoinPrivateGroup

**Status:** Deprecated

**Replacement:** `joinGroupRpc`

**Migration:** All calls already migrated

---

#### 3. decideJoinRequest

**Status:** Deprecated

**Replacement:** `approveGroupMember` / `rejectGroupMember`

**Migration:** All calls already migrated

---

#### 4. addMember

**Status:** Deprecated

**Replacement:** `approveGroupMember`

**Migration:** All calls already migrated

---

### RPC Signature Mismatches

#### 1. ensure_dm_thread_with

**Issue:** Frontend accepts `metadata` parameter but doesn't send it to RPC

**Current Code:**
```typescript
// Frontend accepts metadata
ensureDmThreadWith(otherUserId, metadata = {})

// But doesn't send to RPC
await supabase.rpc('ensure_dm_thread_with', {
  p_other: otherUserId,
  // metadata NOT sent
});
```

**Status:** ⚠️ **POTENTIAL ISSUE**

**Impact:** Metadata not stored in database

**Recommendation:** Either remove metadata parameter or update RPC to accept it

---

### Orphaned API Calls

**Status:** ✅ **NONE IDENTIFIED**

All API functions are used by at least one component. No orphaned calls found.

---

## Rate Limits

### Current State

No explicit rate limits configured in frontend API layer.

### Supabase Platform Limits

Rate limiting is handled by Supabase platform:
- Configurable in Supabase dashboard
- Applies to all API calls
- Based on project tier

### RLS as Rate Limiting

RLS policies can act as a form of rate limiting:
- Limit query results
- Restrict write operations
- Enforce quotas at database level

### Recommendations

1. **Add frontend rate limiting:**
   - Implement request throttling for frequently called APIs
   - Add exponential backoff for retries
   - Cache responses where appropriate

2. **Configure Supabase rate limits:**
   - Set appropriate limits in Supabase dashboard
   - Monitor usage and adjust as needed
   - Set up alerts for rate limit breaches

3. **Add backend rate limiting:**
   - Implement rate limiting in Edge Functions
   - Use Redis for distributed rate limiting
   - Add per-user rate limits

---

## Security Concerns

### 1. Direct Table Access

**Issue:** Some APIs use direct table access instead of RPCs

**Affected APIs:**
- `fetchGroups` (legacy)
- `approveGroup` (legacy)
- `setArchived` (legacy)
- All comment APIs
- All post APIs

**Risk:**
- RLS bypass if policies not properly configured
- No server-side validation
- No audit trail

**Recommendation:** Migrate to RPCs with SECURITY DEFINER

---

### 2. Employer Blocking

**Issue:** Employer blocking implemented in frontend only

**Affected APIs:**
- All group APIs use `guardEmployers()` function

**Risk:**
- Client-side check can be bypassed
- No database-level enforcement

**Recommendation:** Add RLS policies to block employers at database level

---

### 3. Metadata Parameter Not Sent

**Issue:** `ensure_dm_thread_with` accepts metadata but doesn't send it

**Risk:**
- Metadata not stored
- Inconsistent API contract

**Recommendation:** Either remove parameter or update RPC

---

## Data Validation

### Input Validation

**Current State:** Minimal input validation in frontend

**Issues:**
- No length checks on text inputs
- No format validation beyond basic checks
- No sanitization of user input

**Recommendations:**
1. Add input validation for all API parameters
2. Sanitize user input before sending to backend
3. Add length checks on text fields
4. Validate email formats
5. Validate UUID formats

### Output Validation

**Current State:** No output validation in frontend

**Issues:**
- No validation of API responses
- No type checking at runtime
- No schema validation

**Recommendations:**
1. Add runtime type validation (e.g., Zod)
2. Validate API responses against schemas
3. Add error handling for unexpected responses
4. Log validation failures

---

## Error Handling

### Current Error Handling

**Pattern:**
```typescript
try {
  const result = await apiFunction(params);
  return result;
} catch (error) {
  throw error; // Re-throw
}
```

**Issues:**
- No error classification
- No user-friendly error messages
- No error logging
- No retry logic

**Recommendations:**
1. Classify errors (network, validation, auth, server)
2. Add user-friendly error messages
3. Add error logging for debugging
4. Add retry logic for transient errors
5. Add error boundaries in React components

---

## Monitoring & Observability

### Current State

No API monitoring or observability in frontend.

**Recommendations:**
1. Add API call logging
2. Track API call duration
3. Track API error rates
4. Add performance monitoring
5. Set up alerts for API failures

---

## Summary

### Authentication
- **Public Endpoints:** 6
- **Authenticated Endpoints:** 93+
- **Auth Method:** JWT via Supabase Auth

### Roles
- **Admin/Super Admin Only:** 11 endpoints
- **Employer Only:** 2 endpoints
- **Group Admin Only:** 8 endpoints
- **Site Admin Only:** 3 endpoints
- **Connection Required:** 2 endpoints
- **Employer Blocked:** All group APIs

### Issues
- **Potentially Missing RPCs:** 3
- **Legacy Functions:** 3
- **Deprecated Functions:** 4
- **RPC Signature Mismatches:** 1
- **Orphaned Calls:** 0

### Security Concerns
- **Direct Table Access:** 9+ APIs
- **Frontend-Only Employer Blocking:** All group APIs
- **Metadata Not Sent:** 1 API

### Recommendations
1. Verify existence of potentially missing RPCs
2. Migrate legacy functions to RPCs
3. Add database-level employer blocking
4. Fix RPC signature mismatch
5. Add input/output validation
6. Improve error handling
7. Add monitoring and observability
8. Implement rate limiting
