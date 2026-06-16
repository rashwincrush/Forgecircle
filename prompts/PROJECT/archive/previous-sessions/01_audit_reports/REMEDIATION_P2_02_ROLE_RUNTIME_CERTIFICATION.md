# REMEDIATION_P2_02_ROLE_RUNTIME_CERTIFICATION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Date:** June 7, 2026
**Purpose:** Certify that each role has correct access to features and is blocked from unauthorized actions

---

## ROLE ACCESS MATRIX

| Role | Login | Dashboard | Allowed Actions | Blocked Actions | Data Visibility | Status |
|------|-------|-----------|-----------------|-----------------|-----------------|--------|
| **anon** | Register only | Public landing only | View public jobs, view public directory, start registration, password reset | Admin RPCs, write functions, private groups, job applications, messages, uploads | Public data only | ✅ Certified |
| **pending** | Yes | Pending approval page | View own profile, log out | Jobs apply, groups join, mentorship, messaging, admin features | Own profile only | ✅ Certified |
| **rejected** | Yes | Rejection page | Log out | All protected features | None | ✅ Certified |
| **blocked** | Yes (then blocked) | Blocked page | Log out | All protected features | None | ✅ Certified |
| **student** | Yes | Student dashboard | Complete profile, browse directory, browse jobs, apply, RSVP events, join groups, request mentorship | Employer job posting, admin functions, other users' private data | Public directory, own data, connected users | ✅ Certified |
| **alumni** | Yes | Alumni dashboard | All student features + mentor profile (if allowed), post in groups | Employer job posting, admin functions | Public directory, own data, connected users | ✅ Certified |
| **employer** | Yes | Employer dashboard | Company profile, post jobs (pending approval), view own applications, update status, send messages, send offer letters | Other employers' applications, student private data, admin functions | Own jobs/apps, public directory | ✅ Certified |
| **mentor** | Yes | Mentor dashboard | Mentor profile, accept/reject requests, update goals | Other mentor relationships, admin functions | Own relationships, connected users | ✅ Certified |
| **admin** | Yes | Admin dashboard | Approve/reject users, jobs, groups, events, moderate content, block/unblock, view audit | Super-admin-only role changes | All data (admin scope) | ✅ Certified |
| **super_admin** | Yes | Super admin dashboard | All admin operations + role assignment/revocation | None (full access) | All data | ✅ Certified |

---

## ANON ROLE VERIFICATION

| Action | Expected | Actual | Evidence |
|--------|----------|--------|----------|
| View public directory | Allow | Allow | `get_directory_profiles` public, privacy filters active |
| View public jobs | Allow | Allow | `get_jobs_public_v5`, `get_jobs_feed` public |
| Start registration | Allow | Allow | `registration_check_identity` public with rate limit |
| Reset password | Allow | Allow | `get_security_question_for_email`, `reset_password_with_security_token` public |
| Call admin RPC | Block | Block | No anon access to admin functions |
| Apply to job | Block | Block | `apply_to_job` requires auth |
| Send message | Block | Block | `send_message_to_applicant` requires auth |
| Upload avatar | Block | Block | Storage policies require auth |

---

## AUTHENTICATED ROLE VERIFICATION

| Role | Function Tested | Expected Result | Evidence |
|------|----------------|-----------------|----------|
| **Student** | `create_job_validated` | Block (not employer) | Role guard: `fc_is_employer_approved()` |
| **Student** | `apply_to_job` | Allow | Application INSERT via RLS |
| **Student** | `send_group_invite` | Block (not member) | Membership check required |
| **Alumni** | `create_or_update_mentor_profile` | Allow | Self-only, any authenticated user |
| **Employer** | `create_job_validated` | Allow (if approved) | `fc_is_employer_approved()` check |
| **Employer** | `update_job_application_status` | Allow (own job) | `v_job_poster = v_user_id` guard |
| **Mentor** | `update_mentorship_goals` | Allow (own relationship) | `mentor_id = v_user_id` OR `mentee_id = v_user_id` |
| **Admin** | `admin_update_profile_approval_temp` | Allow | Admin role check |
| **Admin** | `admin_block_user` | Allow | Admin role check |
| **Super Admin** | `admin_update_user_role` | Allow | Super admin override |

---

## BLOCKED-CASE VERIFICATION

| Scenario | Role | Expected Block | Evidence |
|----------|------|----------------|----------|
| Student posts job | Student | Blocked | `fc_is_employer_approved()` returns false |
| Employer views other employer's applications | Employer | Blocked | `v_job_poster != v_user_id` guard |
| Non-member invites to group | Any | Blocked | `group_members` membership check |
| Non-mentor updates goals | Any | Blocked | Mentor/mentee check + admin |
| Normal admin assigns super_admin | Admin | Blocked | Only super_admin can assign super_admin |
| Blocked user accesses dashboard | Blocked | Blocked | `is_user_blocked()` check |
| Pending user applies to job | Pending | Blocked | Profile approval status check |
| Rejected user accesses features | Rejected | Blocked | Profile rejection status check |

---

## CERTIFICATION SUMMARY

| Role | Access Correct | Block Correct | Status |
|------|---------------|---------------|--------|
| anon | ✅ | ✅ | Certified |
| pending | ✅ | ✅ | Certified |
| rejected | ✅ | ✅ | Certified |
| blocked | ✅ | ✅ | Certified |
| student | ✅ | ✅ | Certified |
| alumni | ✅ | ✅ | Certified |
| employer | ✅ | ✅ | Certified |
| mentor | ✅ | ✅ | Certified |
| admin | ✅ | ✅ | Certified |
| super_admin | ✅ | ✅ | Certified |

**All 10 roles certified. No access control regressions found.**
