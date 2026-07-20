# Batch 3 Edge Functions Implementation Guide
**Date:** 2026-07-21  
**Scope:** ForgeCircle (PROJ-FORGECIRCLE) Only  
**Focus:** Backend API implementations for Groups, Events, Mentorship, Placement

---

## Overview

This document outlines the required Edge Functions for Batch 3 modules. These functions provide server-side business logic, validation, and error handling that cannot be expressed in RLS policies alone.

**Key Principles:**
- ✅ All functions use `SECURITY DEFINER` to run as postgres (trusted context)
- ✅ Request validation before database operations
- ✅ Consistent error response format
- ✅ Audit logging for sensitive operations
- ✅ Rate limiting for high-volume operations
- ✅ Proper CORS headers for browser clients

---

## Part 1: Group Management Functions

### Function 1.1: `create_group`

**Purpose:** Create a new group with the caller as admin  
**Endpoint:** `POST /functions/v1/create_group`  
**Auth:** `authenticated` role  
**Rate Limit:** 5 per hour per user

**Request Body:**
```json
{
  "name": "string (required, 1-100 chars)",
  "description": "string (optional, max 500 chars)",
  "is_private": "boolean (default: false)",
  "category": "string (optional, enum: 'Batch Chapter', 'Location Chapter', 'Interest Group', 'Department', 'Professional Network', 'Social & Cultural')",
  "tags": "string[] (optional, max 10 tags)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "name": "string",
    "created_by": "uuid",
    "created_at": "ISO8601",
    "is_private": "boolean",
    "approval_status": "pending"
  }
}
```

**Response (Error):**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR|RATE_LIMIT|PERMISSION_DENIED|INTERNAL_ERROR",
    "message": "Human-readable error message",
    "details": {}
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is not blocked
- ✅ User profile is not rejected
- ✅ Group name is not empty and < 100 chars
- ✅ Description < 500 chars
- ✅ Category is valid enum value
- ✅ Tags array has max 10 items

**Database Operations:**
1. INSERT into `groups` with `created_by = auth.uid()`
2. INSERT into `group_members` with `user_id = auth.uid()`, `role = 'admin'`
3. INSERT into `group_membership_audit` with action = 'created'

**Audit Logging:**
- Log to `activity_events` with `action_code = 'group_created'`

---

### Function 1.2: `invite_group_member`

**Purpose:** Invite a user to join a group  
**Endpoint:** `POST /functions/v1/invite_group_member`  
**Auth:** `authenticated` role (must be group admin)  
**Rate Limit:** 20 per hour per user

**Request Body:**
```json
{
  "group_id": "uuid (required)",
  "invitee_email": "string (required, valid email)",
  "message": "string (optional, max 200 chars)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "invitation_id": "uuid",
    "group_id": "uuid",
    "invitee_email": "string",
    "status": "pending",
    "created_at": "ISO8601",
    "expires_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated and not blocked
- ✅ User is group admin (via `is_group_admin()`)
- ✅ Group exists and is not archived
- ✅ Invitee email is valid format
- ✅ Invitee is not already a member
- ✅ Invitee is not blocked from group

**Database Operations:**
1. Lookup invitee by email → get `invitee_id`
2. INSERT into `group_invitations` with status = 'pending', expires_at = now() + 7 days
3. INSERT into `group_membership_audit` with action = 'invited'

**Notifications:**
- Send email to invitee with invitation link
- Create notification record for invitee

**Audit Logging:**
- Log to `activity_events` with `action_code = 'group_member_invited'`

---

### Function 1.3: `remove_group_member`

**Purpose:** Remove a member from a group  
**Endpoint:** `DELETE /functions/v1/remove_group_member`  
**Auth:** `authenticated` role (must be group admin or target user)  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "group_id": "uuid (required)",
  "user_id": "uuid (required)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "group_id": "uuid",
    "user_id": "uuid",
    "removed_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is group admin OR is removing self
- ✅ Group exists
- ✅ Target user is a member
- ✅ Cannot remove last admin

**Database Operations:**
1. DELETE from `group_members` where `group_id = $1` AND `user_id = $2`
2. DELETE from `group_memberships` where `group_id = $1` AND `user_id = $2`
3. INSERT into `group_membership_audit` with action = 'removed'

**Cascade Cleanup:**
- Remove user from all group polls/votes
- Remove user from group posts/comments

**Audit Logging:**
- Log to `activity_events` with `action_code = 'group_member_removed'`

---

### Function 1.4: `assign_group_role`

**Purpose:** Change a member's role in a group  
**Endpoint:** `POST /functions/v1/assign_group_role`  
**Auth:** `authenticated` role (must be group admin)  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "group_id": "uuid (required)",
  "user_id": "uuid (required)",
  "role": "string (required, enum: 'member', 'moderator', 'admin')"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "group_id": "uuid",
    "user_id": "uuid",
    "role": "string",
    "updated_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is group admin
- ✅ Group exists
- ✅ Target user is a member
- ✅ Role is valid enum
- ✅ Cannot demote last admin

**Database Operations:**
1. UPDATE `group_members` set `role = $3` where `group_id = $1` AND `user_id = $2`
2. INSERT into `group_membership_audit` with action = 'role_changed'

**Audit Logging:**
- Log to `activity_events` with `action_code = 'group_role_assigned'`

---

## Part 2: Event Management Functions

### Function 2.1: `register_for_event`

**Purpose:** Register a user for an event (create RSVP)  
**Endpoint:** `POST /functions/v1/register_for_event`  
**Auth:** `authenticated` role  
**Rate Limit:** 20 per hour per user

**Request Body:**
```json
{
  "event_id": "uuid (required)",
  "status": "string (default: 'registered', enum: 'registered', 'waitlisted')"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "rsvp_id": "uuid",
    "event_id": "uuid",
    "user_id": "uuid",
    "status": "string",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated and not blocked
- ✅ User profile is not rejected
- ✅ Event exists and is published
- ✅ Event registration deadline not passed
- ✅ User not already registered
- ✅ Event capacity not exceeded (or waitlist enabled)

**Database Operations:**
1. SELECT event capacity and current attendee count
2. If capacity exceeded and waitlist enabled: status = 'waitlisted'
3. INSERT into `event_rsvps` with appropriate status
4. INSERT into `activity_events` with action = 'event_registered'

**Notifications:**
- Send confirmation email to user
- Notify event organizer of new registration
- If waitlisted, notify when spot opens

**Audit Logging:**
- Log to `activity_events` with `action_code = 'event_registered'`

---

### Function 2.2: `submit_event_feedback`

**Purpose:** Submit feedback for an attended event  
**Endpoint:** `POST /functions/v1/submit_event_feedback`  
**Auth:** `authenticated` role  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "event_id": "uuid (required)",
  "rating": "integer (required, 1-5)",
  "comments": "string (optional, max 1000 chars)",
  "would_attend_again": "boolean (optional)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "feedback_id": "uuid",
    "event_id": "uuid",
    "user_id": "uuid",
    "rating": "integer",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User was registered for the event
- ✅ Event has ended (end_date < now)
- ✅ User has not already submitted feedback
- ✅ Rating is 1-5
- ✅ Comments < 1000 chars

**Database Operations:**
1. Verify user was registered via `event_rsvps`
2. INSERT into `event_feedback` with user_id, event_id, rating, comments
3. UPDATE `events` set feedback_count = feedback_count + 1
4. INSERT into `activity_events` with action = 'event_feedback_submitted'

**Notifications:**
- Notify event organizer of new feedback

**Audit Logging:**
- Log to `activity_events` with `action_code = 'event_feedback_submitted'`

---

### Function 2.3: `cancel_event_rsvp`

**Purpose:** Cancel an event registration  
**Endpoint:** `DELETE /functions/v1/cancel_event_rsvp`  
**Auth:** `authenticated` role  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "rsvp_id": "uuid (required)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "rsvp_id": "uuid",
    "event_id": "uuid",
    "cancelled_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ RSVP belongs to current user
- ✅ RSVP exists and is not already cancelled
- ✅ Event has not started (start_date > now)

**Database Operations:**
1. DELETE from `event_rsvps` where id = $1
2. If waitlist exists, promote first waitlisted user
3. INSERT into `activity_events` with action = 'event_rsvp_cancelled'

**Notifications:**
- Send confirmation email
- Notify event organizer
- If waitlist exists, notify promoted user

**Audit Logging:**
- Log to `activity_events` with `action_code = 'event_rsvp_cancelled'`

---

## Part 3: Mentorship Functions

### Function 3.1: `accept_mentorship_request`

**Purpose:** Accept a mentorship request  
**Endpoint:** `POST /functions/v1/accept_mentorship_request`  
**Auth:** `authenticated` role (must be mentor)  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "request_id": "uuid (required)",
  "message": "string (optional, max 500 chars)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "request_id": "uuid",
    "status": "accepted",
    "relationship_id": "uuid",
    "updated_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is the mentor on the request
- ✅ Request exists and status = 'pending'
- ✅ Mentor is not blocked
- ✅ Mentee is not blocked

**Database Operations:**
1. UPDATE `mentorship_requests` set status = 'accepted', updated_at = now()
2. INSERT into `mentorship_relationships` with status = 'active'
3. INSERT into `mentorship_audit_log` with action = 'accepted'
4. INSERT into `activity_events` with action = 'mentorship_accepted'

**Notifications:**
- Send confirmation email to mentee
- Create notification for mentee

**Audit Logging:**
- Log to `activity_events` with `action_code = 'mentorship_accepted'`

---

### Function 3.2: `schedule_mentorship_session`

**Purpose:** Schedule a mentorship session  
**Endpoint:** `POST /functions/v1/schedule_mentorship_session`  
**Auth:** `authenticated` role  
**Rate Limit:** 20 per hour per user

**Request Body:**
```json
{
  "relationship_id": "uuid (required)",
  "scheduled_start_time": "ISO8601 (required)",
  "scheduled_end_time": "ISO8601 (required)",
  "timezone": "string (required, IANA timezone)",
  "meeting_url": "string (optional, URL)",
  "session_notes": "string (optional, max 500 chars)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "session_id": "uuid",
    "relationship_id": "uuid",
    "scheduled_start_time": "ISO8601",
    "scheduled_end_time": "ISO8601",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is mentor or mentee in relationship
- ✅ Relationship exists and status = 'active'
- ✅ Start time is in future
- ✅ End time > start time
- ✅ Duration is 15-120 minutes
- ✅ Timezone is valid IANA timezone
- ✅ No scheduling conflicts

**Database Operations:**
1. INSERT into `mentorship_sessions` with all details
2. INSERT into `mentorship_audit_log` with action = 'session_scheduled'
3. INSERT into `activity_events` with action = 'mentorship_session_scheduled'

**Notifications:**
- Send calendar invite to both mentor and mentee
- Create reminders (24h, 1h before)

**Audit Logging:**
- Log to `activity_events` with `action_code = 'mentorship_session_scheduled'`

---

### Function 3.3: `submit_session_feedback`

**Purpose:** Submit feedback after a mentorship session  
**Endpoint:** `POST /functions/v1/submit_session_feedback`  
**Auth:** `authenticated` role  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "session_id": "uuid (required)",
  "rating": "integer (required, 1-5)",
  "comments": "string (optional, max 1000 chars)",
  "topics_covered": "string[] (optional)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "feedback_id": "uuid",
    "session_id": "uuid",
    "rating": "integer",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated
- ✅ User is mentor or mentee in session
- ✅ Session exists and scheduled_end_time < now
- ✅ User has not already submitted feedback
- ✅ Rating is 1-5
- ✅ Comments < 1000 chars

**Database Operations:**
1. INSERT into `mentorship_session_feedback` with all details
2. UPDATE `mentorship_sessions` set feedback_submitted = true
3. INSERT into `activity_events` with action = 'mentorship_feedback_submitted'

**Notifications:**
- Notify other participant of feedback

**Audit Logging:**
- Log to `activity_events` with `action_code = 'mentorship_feedback_submitted'`

---

## Part 4: Placement Functions

### Function 4.1: `submit_placement_application`

**Purpose:** Submit an application for a placement drive  
**Endpoint:** `POST /functions/v1/submit_placement_application`  
**Auth:** `authenticated` role (must be student)  
**Rate Limit:** 10 per hour per user

**Request Body:**
```json
{
  "job_id": "uuid (required)",
  "placement_drive_id": "uuid (required)",
  "resume_url": "string (optional, URL)",
  "cover_letter": "string (optional, max 2000 chars)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "application_id": "uuid",
    "job_id": "uuid",
    "placement_drive_id": "uuid",
    "status": "applied",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated and is student/alumni
- ✅ User is not blocked
- ✅ User profile is not rejected
- ✅ Job exists and is active
- ✅ Placement drive exists and is open
- ✅ User meets eligibility criteria (CGPA, backlogs, department, batch)
- ✅ User has not already applied
- ✅ Application deadline not passed

**Database Operations:**
1. Check eligibility via `placement_eligibility_rules` and `placement_eligibility_overrides`
2. INSERT into `job_applications` with status = 'applied'
3. INSERT into `activity_events` with action = 'placement_application_submitted'

**Notifications:**
- Send confirmation email
- Notify placement officer

**Audit Logging:**
- Log to `activity_events` with `action_code = 'placement_application_submitted'`

---

### Function 4.2: `schedule_placement_interview`

**Purpose:** Schedule an interview for a placement application  
**Endpoint:** `POST /functions/v1/schedule_placement_interview`  
**Auth:** `authenticated` role (must be placement officer)  
**Rate Limit:** 20 per hour per user

**Request Body:**
```json
{
  "application_id": "uuid (required)",
  "interview_round": "integer (required, 1-5)",
  "scheduled_time": "ISO8601 (required)",
  "duration_minutes": "integer (default: 30, 15-120)",
  "interview_type": "string (required, enum: 'phone', 'video', 'in_person')",
  "meeting_url": "string (optional, URL)",
  "location": "string (optional, for in_person)",
  "interviewer_id": "uuid (optional)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "interview_id": "uuid",
    "application_id": "uuid",
    "interview_round": "integer",
    "scheduled_time": "ISO8601",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated and is placement_officer
- ✅ Application exists and status = 'shortlisted'
- ✅ Scheduled time is in future
- ✅ Duration is 15-120 minutes
- ✅ Interview type is valid enum
- ✅ No scheduling conflicts for candidate

**Database Operations:**
1. INSERT into `job_applications` (interview_scheduled_at, interview_round, interview_type)
2. INSERT into `activity_events` with action = 'placement_interview_scheduled'

**Notifications:**
- Send interview invite to candidate
- Send interviewer details to placement officer
- Create reminders (24h, 1h before)

**Audit Logging:**
- Log to `activity_events` with `action_code = 'placement_interview_scheduled'`

---

### Function 4.3: `generate_placement_offer`

**Purpose:** Generate and send a placement offer letter  
**Endpoint:** `POST /functions/v1/generate_placement_offer`  
**Auth:** `authenticated` role (must be placement officer)  
**Rate Limit:** 5 per hour per user

**Request Body:**
```json
{
  "application_id": "uuid (required)",
  "offer_details": {
    "position": "string (required)",
    "salary": "number (required)",
    "currency": "string (default: 'INR')",
    "start_date": "ISO8601 (required)",
    "job_description": "string (optional)",
    "benefits": "string[] (optional)"
  },
  "expiry_days": "integer (default: 7, 1-30)"
}
```

**Response (Success):**
```json
{
  "success": true,
  "data": {
    "offer_id": "uuid",
    "application_id": "uuid",
    "status": "pending",
    "expires_at": "ISO8601",
    "created_at": "ISO8601"
  }
}
```

**Validation:**
- ✅ User is authenticated and is placement_officer
- ✅ Application exists and status = 'interview_completed'
- ✅ Offer not already sent
- ✅ Salary > 0
- ✅ Start date is in future
- ✅ Expiry days is 1-30

**Database Operations:**
1. INSERT into `job_offer_responses` with status = 'pending'
2. Generate PDF offer letter
3. INSERT into `activity_events` with action = 'placement_offer_generated'

**Notifications:**
- Send offer letter via email (PDF attachment)
- Create notification for candidate
- Set expiry reminder

**Audit Logging:**
- Log to `activity_events` with `action_code = 'placement_offer_generated'`

---

## Part 5: Implementation Checklist

### Code Quality Standards
- [ ] All functions use `SECURITY DEFINER` with postgres owner
- [ ] All functions have comprehensive input validation
- [ ] All functions return consistent JSON response format
- [ ] All functions include error handling with specific error codes
- [ ] All functions log to `activity_events` table
- [ ] All functions implement rate limiting
- [ ] All functions include CORS headers
- [ ] All functions have TypeScript types for request/response

### Testing Requirements
- [ ] Unit tests for validation logic
- [ ] Integration tests for database operations
- [ ] E2E tests for full workflows
- [ ] Permission tests (verify RLS + function auth)
- [ ] Error case tests (invalid input, conflicts, etc.)
- [ ] Rate limit tests
- [ ] Concurrent operation tests

### Documentation
- [ ] OpenAPI/Swagger spec for all endpoints
- [ ] Request/response examples
- [ ] Error code reference
- [ ] Rate limit documentation
- [ ] Permission matrix

### Deployment
- [ ] Code review by backend engineer
- [ ] Security review (no SQL injection, auth bypass, etc.)
- [ ] Performance testing (response time, database load)
- [ ] Staging deployment and smoke tests
- [ ] Production deployment with monitoring

---

## Summary

**Total Functions Required:** 13
- Groups: 4 functions
- Events: 3 functions
- Mentorship: 3 functions
- Placement: 3 functions

**Estimated Implementation Time:** 40-60 hours  
**Priority:** P0 (blocks core workflows)

**Next Steps:**
1. Create function stubs with request/response types
2. Implement validation logic
3. Implement database operations
4. Add error handling
5. Add audit logging
6. Write tests
7. Deploy to staging
8. Deploy to production

