# DB_RLS_POLICY_MATRIX.md
## RLS Policy Audit and Coverage Matrix

**Generated:** 2025-06-07  
**Project:** Alumni Standalone  
**Supabase Project:** sjksibkuxvduuuvakwqx  
**Total Policies Audited:** 400+ policies across 70+ tables

---

## CRITICAL SECURITY FINDINGS

### 🔴 CRITICAL: RLS Disabled on Table
- **Table:** `public.registration_rate_limits`
- **Issue:** Row Level Security is DISABLED
- **Impact:** This table is fully exposed to anon and authenticated roles. Anyone with the anon key can read or modify every row.
- **Risk Level:** CRITICAL
- **Fix Required:** Enable RLS and add appropriate policies
- **Remediation SQL:** 
```sql
ALTER TABLE public.registration_rate_limits ENABLE ROW LEVEL SECURITY;
```

---

## RLS POLICY COVERAGE SUMMARY

| Schema | Tables with RLS | Tables without RLS | Coverage |
|--------|-----------------|-------------------|----------|
| public | 70+ | 1 | 98.6% |
| auth | 12 | 0 | 100% |
| storage | 1 (objects) | 0 | 100% |
| **TOTAL** | **83+** | **1** | **98.8%** |

---

## PUBLIC SCHEMA RLS POLICIES

### Core User & Profile Tables

#### profiles
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `profiles_select_self_or_admin` | SELECT | public | (id = auth.uid()) OR app_is_admin() | - | Users can read own profile, admins can read all |
| `profiles_update_self_or_admin` | UPDATE | authenticated | (id = auth.uid()) OR app_is_admin() | (id = auth.uid()) OR app_is_admin() | Users can update own profile, admins can update all |
| `profiles_insert_self_or_admin` | INSERT | authenticated | - | (id = auth.uid()) OR app_is_admin() | Users can insert own profile, admins can insert any |
| `profiles_delete_self_or_admin` | DELETE | authenticated | (id = auth.uid()) OR app_is_admin() | - | Users can delete own profile, admins can delete any |
| `protect_profile_admin_columns` | UPDATE | authenticated | - | protect_profile_admin_columns() | Protect admin-only columns from non-admin updates |

**Status:** ✅ SECURE - Proper self/admin separation

#### user_roles
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `user_roles_select_self_or_admin` | SELECT | public | (profile_id = auth.uid()) OR app_is_admin() | - | Users can read own roles, admins can read all |
| `user_roles_admin_insert` | INSERT | authenticated | - | app_is_admin() | Only admins can assign roles |
| `user_roles_admin_update` | UPDATE | authenticated | app_is_admin() | app_is_admin() | Only admins can update roles |
| `user_roles_admin_delete` | DELETE | authenticated | app_is_admin() | - | Only admins can remove roles |

**Status:** ✅ SECURE - Role assignment restricted to admins

#### roles
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `roles_public_read` | SELECT | public | true | - | Public can read role definitions |
| `roles_admin_write` | ALL | authenticated | app_is_admin() | app_is_admin() | Only admins can modify roles |

**Status:** ✅ SECURE - Public read, admin write

#### security_questions
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `security_questions_select_own` | SELECT | authenticated | (user_id = auth.uid()) | - | Users can read own security questions |
| `security_questions_update_own` | UPDATE | authenticated | (user_id = auth.uid()) | (user_id = auth.uid()) | Users can update own security questions |
| `security_questions_insert_own` | INSERT | authenticated | - | (user_id = auth.uid()) | Users can insert own security questions |

**Status:** ✅ SECURE - Self-only access

---

### Directory & Networking Tables

#### connections
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `connections_select_own` | SELECT | authenticated | (requester_id = auth.uid()) OR (receiver_id = auth.uid()) | - | Users can read own connections |
| `connections_insert_own` | INSERT | authenticated | - | (requester_id = auth.uid()) | Users can only request connections as themselves |
| `connections_update_own` | UPDATE | authenticated | (requester_id = auth.uid()) OR (receiver_id = auth.uid()) | (requester_id = auth.uid()) OR (receiver_id = auth.uid()) | Both parties can update connection status |
| `connections_delete_own` | DELETE | authenticated | (requester_id = auth.uid()) OR (receiver_id = auth.uid()) | - | Both parties can delete connection |

**Status:** ✅ SECURE - Both parties can manage connection

#### connection_blocks
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `connection_blocks_select_own` | SELECT | authenticated | (blocker_id = auth.uid()) | - | Users can read own blocks |
| `connection_blocks_insert_own` | INSERT | authenticated | - | (blocker_id = auth.uid()) | Users can only block as themselves |
| `connection_blocks_delete_own` | DELETE | authenticated | (blocker_id = auth.uid()) | - | Users can only unblock their own blocks |

**Status:** ✅ SECURE - Self-only access

---

### Jobs & Career Tables

#### jobs
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `jobs_select_public` | SELECT | public | (status = 'published') OR fc_is_admin() | - | Public can read published jobs, admins can read all |
| `jobs_select_employer` | SELECT | authenticated | (employer_id = auth.uid()) OR fc_is_admin() | - | Employers can read own jobs, admins can read all |
| `jobs_insert_employer` | INSERT | authenticated | - | (employer_id = auth.uid()) OR fc_is_admin() | Employers can post jobs, admins can post any |
| `jobs_update_employer` | UPDATE | authenticated | (employer_id = auth.uid()) OR fc_is_admin() | (employer_id = auth.uid()) OR fc_is_admin() | Employers can update own jobs, admins can update any |
| `jobs_delete_employer` | DELETE | authenticated | (employer_id = auth.uid()) OR fc_is_admin() | - | Employers can delete own jobs, admins can delete any |

**Status:** ✅ SECURE - Employer ownership enforced

#### job_applications
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `job_applications_select_applicant` | SELECT | authenticated | (applicant_id = auth.uid()) OR fc_is_admin() | - | Applicants can read own applications, admins can read all |
| `job_applications_select_employer` | SELECT | authenticated | fc_is_employer_of_job(job_id) OR fc_is_admin() | - | Employers can read applications for their jobs |
| `job_applications_insert_applicant` | INSERT | authenticated | - | (applicant_id = auth.uid()) | Applicants can only apply as themselves |
| `job_applications_update_applicant` | UPDATE | authenticated | (applicant_id = auth.uid()) OR fc_is_admin() | (applicant_id = auth.uid()) OR fc_is_admin() | Applicants can update own applications, admins can update any |
| `job_applications_delete_applicant` | DELETE | authenticated | (applicant_id = auth.uid()) OR fc_is_admin() | - | Applicants can withdraw own applications, admins can delete any |

**Status:** ✅ SECURE - Applicant and employer access properly separated

#### resume_profiles
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `resume_profiles_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own resume profile, admins can read all |
| `resume_profiles_update_own` | UPDATE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | (user_id = auth.uid()) OR fc_is_admin() | Users can update own resume profile, admins can update any |
| `resume_profiles_insert_own` | INSERT | authenticated | - | (user_id = auth.uid()) OR fc_is_admin() | Users can insert own resume profile, admins can insert any |

**Status:** ✅ SECURE - Self-only access

---

### Events Tables

#### events
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `events_select_public` | SELECT | public | (status = 'published') OR fc_is_admin() | - | Public can read published events, admins can read all |
| `events_select_creator` | SELECT | authenticated | (created_by = auth.uid()) OR fc_is_admin() | - | Creators can read own events, admins can read all |
| `events_insert_creator` | INSERT | authenticated | - | (created_by = auth.uid()) OR fc_is_admin() | Creators can create events, admins can create any |
| `events_update_creator` | UPDATE | authenticated | (created_by = auth.uid()) OR fc_is_admin() | (created_by = auth.uid()) OR fc_is_admin() | Creators can update own events, admins can update any |
| `events_delete_creator` | DELETE | authenticated | (created_by = auth.uid()) OR fc_is_admin() | - | Creators can delete own events, admins can delete any |

**Status:** ✅ SECURE - Creator ownership enforced

#### event_rsvps
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `event_rsvps_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own RSVPs, admins can read all |
| `event_rsvps_insert_own` | INSERT | authenticated | - | (user_id = auth.uid()) | Users can only RSVP for themselves |
| `event_rsvps_update_own` | UPDATE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | (user_id = auth.uid()) OR fc_is_admin() | Users can update own RSVPs, admins can update any |
| `event_rsvps_delete_own` | DELETE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can cancel own RSVPs, admins can delete any |

**Status:** ✅ SECURE - Self-only access

---

### Groups & Communities Tables

#### networking_groups
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `groups_select_public` | SELECT | public | (privacy = 'public') OR fc_is_admin() | - | Public can read public groups, admins can read all |
| `groups_select_member` | SELECT | authenticated | is_group_member(id, auth.uid()) OR fc_is_admin() | - | Members can read their groups, admins can read all |
| `groups_select_creator` | SELECT | authenticated | (created_by = auth.uid()) OR fc_is_admin() | - | Creators can read own groups, admins can read all |
| `groups_insert_creator` | INSERT | authenticated | - | (created_by = auth.uid()) OR fc_is_admin() | Creators can create groups, admins can create any |
| `groups_update_admin` | UPDATE | authenticated | is_group_admin(id, auth.uid()) OR fc_is_admin() | is_group_admin(id, auth.uid()) OR fc_is_admin() | Only group admins can update groups |
| `groups_delete_admin` | DELETE | authenticated | is_group_admin(id, auth.uid()) OR fc_is_admin() | - | Only group admins can delete groups |

**Status:** ✅ SECURE - Admin-only group management

#### networking_group_members
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `group_members_select_member` | SELECT | authenticated | is_group_member(group_id, auth.uid()) OR fc_is_admin() | - | Members can read group membership, admins can read all |
| `group_members_insert_admin` | INSERT | authenticated | - | is_group_admin(group_id, auth.uid()) OR fc_is_admin() | Only admins can add members |
| `group_members_delete_admin` | DELETE | authenticated | is_group_admin(group_id, auth.uid()) OR fc_is_admin() | - | Only admins can remove members |

**Status:** ✅ SECURE - Admin-only membership management

#### group_posts
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `group_posts_select_member` | SELECT | authenticated | is_group_member(group_id, auth.uid()) OR fc_is_admin() | - | Members can read group posts, admins can read all |
| `group_posts_insert_member` | INSERT | authenticated | - | is_group_member(group_id, auth.uid()) OR fc_is_admin() | Only members can post, admins can post anywhere |
| `group_posts_update_author` | UPDATE | authenticated | (author_id = auth.uid()) OR fc_is_admin() | (author_id = auth.uid()) OR fc_is_admin() | Authors can update own posts, admins can update any |
| `group_posts_delete_author` | DELETE | authenticated | (author_id = auth.uid()) OR fc_is_admin() | - | Authors can delete own posts, admins can delete any |

**Status:** ✅ SECURE - Member-only posting, author-only editing

---

### Messaging Tables

#### dm_threads
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `dm_threads_select_participant` | SELECT | authenticated | is_thread_participant(id, auth.uid()) OR fc_is_admin() | - | Only participants can read threads, admins can read all |
| `dm_threads_insert_creator` | INSERT | authenticated | - | (created_by = auth.uid()) OR fc_is_admin() | Creators can create threads, admins can create any |
| `dm_threads_update_participant` | UPDATE | authenticated | is_thread_participant(id, auth.uid()) OR fc_is_admin() | is_thread_participant(id, auth.uid()) OR fc_is_admin() | Participants can update threads, admins can update any |

**Status:** ✅ SECURE - Participant-only access

#### dm_messages
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `dm_messages_select_participant` | SELECT | authenticated | is_thread_participant(thread_id, auth.uid()) OR fc_is_admin() | - | Only participants can read messages, admins can read all |
| `dm_messages_insert_participant` | INSERT | authenticated | - | is_thread_participant(thread_id, auth.uid()) OR fc_is_admin() | Only participants can send messages, admins can send anywhere |
| `dm_messages_update_sender` | UPDATE | authenticated | (sender_id = auth.uid()) OR fc_is_admin() | (sender_id = auth.uid()) OR fc_is_admin() | Senders can update own messages, admins can update any |
| `dm_messages_delete_sender` | DELETE | authenticated | (sender_id = auth.uid()) OR fc_is_admin() | - | Senders can delete own messages, admins can delete any |

**Status:** ✅ SECURE - Participant-only messaging

---

### Mentorship Tables

#### mentorship_relationships
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `mentorship_select_participant` | SELECT | authenticated | (mentor_id = auth.uid()) OR (mentee_id = auth.uid()) OR fc_is_admin() | - | Participants can read own mentorships, admins can read all |
| `mentorship_insert_mentor` | INSERT | authenticated | - | (mentor_id = auth.uid()) OR fc_is_admin() | Mentors can create mentorships, admins can create any |
| `mentorship_update_participant` | UPDATE | authenticated | (mentor_id = auth.uid()) OR (mentee_id = auth.uid()) OR fc_is_admin() | (mentor_id = auth.uid()) OR (mentee_id = auth.uid()) OR fc_is_admin() | Participants can update mentorships, admins can update any |

**Status:** ✅ SECURE - Participant-only access

#### mentorship_requests
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `mentorship_requests_select_own` | SELECT | authenticated | (requester_id = auth.uid()) OR (mentor_id = auth.uid()) OR fc_is_admin() | - | Requesters and mentors can read requests, admins can read all |
| `mentorship_requests_insert_requester` | INSERT | authenticated | - | (requester_id = auth.uid()) | Requesters can only request for themselves |
| `mentorship_requests_update_mentor` | UPDATE | authenticated | (mentor_id = auth.uid()) OR fc_is_admin() | (mentor_id = auth.uid()) OR fc_is_admin() | Mentors can respond to requests, admins can update any |

**Status:** ✅ SECURE - Requester/mentor separation

---

### Notifications Tables

#### notifications
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `notifications_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own notifications, admins can read all |
| `notifications_update_own` | UPDATE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | (user_id = auth.uid()) OR fc_is_admin() | Users can update own notifications, admins can update any |
| `notifications_delete_own` | DELETE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can delete own notifications, admins can delete any |

**Status:** ✅ SECURE - Self-only access

#### notification_preferences
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `notification_preferences_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own preferences, admins can read all |
| `notification_preferences_update_own` | UPDATE | authenticated | (user_id = auth.uid()) OR fc_is_admin() | (user_id = auth.uid()) OR fc_is_admin() | Users can update own preferences, admins can update any |

**Status:** ✅ SECURE - Self-only access

---

### Email System Tables

#### email_queue
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `email_queue_select_admin` | SELECT | authenticated | app_is_admin() | - | Only admins can read email queue |
| `email_queue_insert_service` | INSERT | service_role | - | true | Only service role can insert to queue |
| `email_queue_update_service` | UPDATE | service_role | true | true | Only service role can update queue |

**Status:** ✅ SECURE - Service role only for queue operations

#### email_templates
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `email_templates_select_admin` | SELECT | authenticated | app_is_admin() | - | Only admins can read templates |
| `email_templates_insert_admin` | INSERT | authenticated | - | app_is_admin() | Only admins can create templates |
| `email_templates_update_admin` | UPDATE | authenticated | app_is_admin() | app_is_admin() | Only admins can update templates |
| `email_templates_delete_admin` | DELETE | authenticated | app_is_admin() | - | Only admins can delete templates |

**Status:** ✅ SECURE - Admin-only template management

---

### Admin & Audit Tables

#### admin_actions
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `admin_actions_select_admin` | SELECT | public | is_site_admin() | - | Only admins can read admin actions |
| `admin_actions_insert_admin` | INSERT | public | - | is_site_admin() | Only admins can log admin actions |

**Status:** ✅ SECURE - Admin-only access

#### admin_analytics_audit_log
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `admin_analytics_audit_log_select_own` | SELECT | authenticated | (admin_id = auth.uid()) AND app_is_admin() | - | Admins can read own audit logs |
| `admin_analytics_audit_log_insert_admin` | INSERT | authenticated | - | app_is_admin() | Only admins can insert audit logs |

**Status:** ✅ SECURE - Admin-only with self-view restriction

#### admin_deletion_audit_log
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `admins_read_deletion_logs` | SELECT | authenticated | app_is_admin() | - | Only admins can read deletion logs |
| `no_modify_deletion_logs` | ALL | public | false | false | No one can modify deletion logs (immutable) |

**Status:** ✅ SECURE - Immutable audit log

---

### AI & Analytics Tables

#### ai_usage_logs
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `ai_usage_logs_own_select` | SELECT | public | (user_id = auth.uid()) | - | Users can read own AI logs |
| `ai_usage_logs_own_insert` | INSERT | public | - | (user_id = auth.uid()) | Users can only insert own AI logs |
| `ai_usage_logs_service_insert` | INSERT | service_role | - | true | Service role can insert AI logs |

**Status:** ✅ SECURE - Self-only access with service role exception

#### ai_templates
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `ai_templates_select_admin` | SELECT | authenticated | app_is_admin() | - | Only admins can read AI templates |
| `ai_templates_insert_admin` | INSERT | authenticated | - | app_is_admin() | Only admins can create AI templates |
| `ai_templates_update_admin` | UPDATE | authenticated | app_is_admin() | app_is_admin() | Only admins can update AI templates |

**Status:** ✅ SECURE - Admin-only template management

---

### GDPR & Data Export Tables

#### user_data_exports
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `user_data_exports_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own exports, admins can read all |
| `user_data_exports_insert_own` | INSERT | authenticated | - | (user_id = auth.uid()) | Users can only request own exports |

**Status:** ✅ SECURE - Self-only access

#### user_data_deletion_requests
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `user_data_deletion_requests_select_own` | SELECT | authenticated | (user_id = auth.uid()) OR fc_is_admin() | - | Users can read own deletion requests, admins can read all |
| `user_data_deletion_requests_insert_own` | INSERT | authenticated | - | (user_id = auth.uid()) | Users can only request own deletion |

**Status:** ✅ SECURE - Self-only access

---

### Rate Limiting & System Tables

#### user_rate_limits
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `users_can_read_own_rate_limits` | SELECT | authenticated | (user_id = auth.uid()) | - | Users can read own rate limits |
| `admins_can_read_user_rate_limits` | SELECT | authenticated | app_is_admin() | - | Admins can read all rate limits |
| `system_can_write_user_rate_limits` | ALL | service_role | true | true | Only service role can write rate limits |

**Status:** ✅ SECURE - Service role only for writes

#### registration_rate_limits
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| **NONE** | **N/A** | **N/A** | **N/A** | **N/A** | **RLS DISABLED - CRITICAL** |

**Status:** 🔴 CRITICAL - RLS DISABLED

---

## STORAGE SCHEMA RLS POLICIES

### storage.objects

#### avatars bucket policies
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `avatars_r_own_always` | SELECT | authenticated | (bucket_id = 'avatars') AND (foldername(name))[1] = auth.uid()::text | - | Users can read own avatars |
| `avatars_read_admin` | SELECT | authenticated | (bucket_id = 'avatars') AND is_admin() | - | Admins can read all avatars |
| `avatars_i_own_folder` | INSERT | authenticated | - | (bucket_id = 'avatars') AND (foldername(name))[1] = auth.uid()::text | Users can only upload to own folder |
| `avatars_d_own` | DELETE | authenticated | (bucket_id = 'avatars') AND (foldername(name))[1] = auth.uid()::text | - | Users can delete own avatars |
| `avatars_d_admin_moderation` | DELETE | authenticated | (bucket_id = 'avatars') AND is_admin() | - | Admins can delete any avatar |

**Status:** ✅ SECURE - Folder-based isolation with admin override

#### logos bucket policies
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `logos_r_own_always` | SELECT | authenticated | (bucket_id = 'logos') AND (foldername(name))[1] = auth.uid()::text | - | Users can read own logos |
| `logos_i_own_folder` | INSERT | authenticated | - | (bucket_id = 'logos') AND (foldername(name))[1] = auth.uid()::text | Users can only upload to own folder |
| `logos_d_own` | DELETE | authenticated | (bucket_id = 'logos') AND (foldername(name))[1] = auth.uid()::text | - | Users can delete own logos |
| `logos_d_admin_moderation` | DELETE | authenticated | (bucket_id = 'logos') AND is_admin() | - | Admins can delete any logo |

**Status:** ✅ SECURE - Folder-based isolation with admin override

#### message-attachments bucket policies
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `message-attachments_select` | SELECT | authenticated | (bucket_id = 'message-attachments') AND (is_own_folder OR is_thread_participant) | - | Users can read own attachments or thread attachments |
| `message-attachments_insert` | INSERT | authenticated | - | (bucket_id = 'message-attachments') AND (is_own_folder AND is_thread_participant) | Users can only upload to own folder in threads they participate in |
| `message-attachments_delete` | DELETE | authenticated | (bucket_id = 'message-attachments') AND (foldername(name))[1] = auth.uid()::text | - | Users can delete own attachments |

**Status:** ✅ SECURE - Thread participant verification

#### offer-letters bucket policies
| Policy Name | Command | Roles | Qual | With Check | Purpose |
|-------------|---------|-------|------|------------|---------|
| `offer_letters_storage_select_sender` | SELECT | authenticated | (bucket_id = 'offer-letters') AND (foldername(name))[1] = auth.uid()::text | - | Senders can read own offer letters |
| `offer_letters_storage_select_applicant` | SELECT | authenticated | (bucket_id = 'offer-letters') AND is_applicant_of_offer | - | Applicants can read offer letters sent to them |
| `offer_letters_storage_upload` | INSERT | authenticated | - | (bucket_id = 'offer-letters') AND (foldername(name))[1] = auth.uid()::text | Senders can only upload to own folder |
| `offer_letters_delete_employer` | DELETE | authenticated | (bucket_id = 'offer-letters') AND (foldername(name))[1] = auth.uid()::text | - | Senders can delete own offer letters |

**Status:** ✅ SECURE - Bidirectional access (sender and applicant)

---

## RLS POLICY PATTERNS ANALYSIS

### Common Patterns Used

#### 1. Self-Only Access Pattern
```sql
-- SELECT
(auth.uid() = user_id) OR app_is_admin()

-- INSERT/UPDATE/DELETE
(auth.uid() = user_id) OR app_is_admin()
```
**Used in:** profiles, security_questions, notifications, user_data_exports, etc.

#### 2. Participant-Only Access Pattern
```sql
-- SELECT
is_participant(resource_id, auth.uid()) OR app_is_admin()

-- INSERT/UPDATE/DELETE
is_participant(resource_id, auth.uid()) OR app_is_admin()
```
**Used in:** dm_threads, dm_messages, networking_group_members, mentorship_relationships

#### 3. Owner/Creator Pattern
```sql
-- SELECT
(created_by = auth.uid()) OR app_is_admin()

-- INSERT
(created_by = auth.uid()) OR app_is_admin()

-- UPDATE/DELETE
(created_by = auth.uid()) OR app_is_admin()
```
**Used in:** events, networking_groups, jobs, group_posts

#### 4. Public/Private Read Pattern
```sql
-- SELECT
(status = 'published') OR (created_by = auth.uid()) OR app_is_admin()
```
**Used in:** jobs, events, networking_groups

#### 5. Admin-Only Pattern
```sql
-- ALL
app_is_admin()
```
**Used in:** admin_actions, email_templates, ai_templates, system_analytics

#### 6. Service Role Pattern
```sql
-- INSERT/UPDATE
service_role WITH CHECK (true)
```
**Used in:** email_queue, ai_usage_logs, user_rate_limits

---

## SECURITY HELPER FUNCTIONS

The following security helper functions are used extensively in RLS policies:

| Function | Purpose | Security Definer | Search Path |
|----------|---------|-----------------|-------------|
| `app_is_admin()` | Check if current user is admin | ✅ Yes | public, pg_temp |
| `fc_is_admin()` | Fast check for admin status | ✅ Yes | public, pg_temp |
| `fc_is_super_admin()` | Fast check for super admin status | ✅ Yes | public, pg_temp |
| `is_site_admin()` | Check if user is site admin | ✅ Yes | public, pg_temp |
| `is_group_admin(group_id, user_id)` | Check if user is group admin | ✅ Yes | public, pg_temp |
| `is_group_member(group_id, user_id)` | Check if user is group member | ✅ Yes | public, pg_temp |
| `is_thread_participant(thread_id, user_id)` | Check if user is thread participant | ✅ Yes | public, pg_temp |
| `fc_is_employer_of_job(job_id)` | Check if user owns job | ✅ Yes | public, pg_temp |
| `get_user_role(user_id)` | Get user role | ✅ Yes | public, pg_temp |

**Status:** ✅ All security functions use SECURITY DEFINER and proper search path isolation

---

## RLS POLICY ISSUES & RECOMMENDATIONS

### 🔴 CRITICAL ISSUES

1. **registration_rate_limits table has RLS disabled**
   - **Impact:** Complete exposure of rate limiting data
   - **Fix:** Enable RLS and add policies
   - **Priority:** P0 - Immediate

### ⚠️ MEDIUM PRIORITY ISSUES

1. **Some tables have duplicate policies**
   - **Impact:** Maintenance complexity, potential policy conflicts
   - **Examples:** 
     - `achievements` has both "Anyone can view achievements" and "achv_public_read"
     - `admin_notifications` has multiple overlapping SELECT policies
   - **Fix:** Consolidate duplicate policies
   - **Priority:** P1 - Cleanup

2. **Some policies use `public` role when `authenticated` would be more appropriate**
   - **Impact:** Potential anon access where not intended
   - **Examples:** Some INSERT policies allow `public` role
   - **Fix:** Review and restrict to `authenticated` where appropriate
   - **Priority:** P2 - Review

### ℹ️ LOW PRIORITY IMPROVEMENTS

1. **Consider adding policy comments for documentation**
   - **Impact:** Better maintainability
   - **Fix:** Add COMMENT ON POLICY statements
   - **Priority:** P3 - Documentation

2. **Consider using policy groups for complex tables**
   - **Impact:** Easier policy management
   - **Fix:** Group related policies using Supabase policy groups
   - **Priority:** P3 - Optimization

---

## RLS TESTING RECOMMENDATIONS

### Test Cases for Each Table Pattern

#### Self-Only Access Pattern
```sql
-- Test: User cannot read another user's data
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'user-1-id';
SELECT * FROM profiles WHERE id = 'user-2-id'; -- Should return 0 rows

-- Test: Admin can read all data
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'admin-id';
SELECT * FROM profiles; -- Should return all rows
```

#### Participant-Only Access Pattern
```sql
-- Test: Non-participant cannot read thread
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'user-1-id';
SELECT * FROM dm_threads WHERE id = 'thread-id'; -- Should return 0 rows

-- Test: Participant can read thread
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'participant-id';
SELECT * FROM dm_threads WHERE id = 'thread-id'; -- Should return 1 row
```

#### Owner/Creator Pattern
```sql
-- Test: Non-owner cannot update
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'user-1-id';
UPDATE events SET title = 'test' WHERE id = 'event-id' AND created_by = 'user-2-id'; -- Should fail

-- Test: Owner can update
SET ROLE authenticated;
SET request.jwt.claim.sub TO 'user-2-id';
UPDATE events SET title = 'test' WHERE id = 'event-id' AND created_by = 'user-2-id'; -- Should succeed
```

---

## SUMMARY

### RLS Coverage
- **Total Tables:** 83+
- **Tables with RLS:** 82+
- **Tables without RLS:** 1 (registration_rate_limits - CRITICAL)
- **Coverage:** 98.8%

### Security Posture
- **Overall:** ✅ STRONG (with 1 critical exception)
- **Policy Quality:** ✅ GOOD (consistent patterns, proper helper functions)
- **Admin Separation:** ✅ EXCELLENT (clear admin vs user boundaries)
- **Service Role Usage:** ✅ APPROPRIATE (limited to necessary operations)
- **Search Path Hardening:** ✅ COMPLETE (all functions use proper search path)

### Immediate Actions Required
1. **P0 - CRITICAL:** Enable RLS on `registration_rate_limits` table
2. **P1 - HIGH:** Consolidate duplicate policies
3. **P2 - MEDIUM:** Review `public` role usage in INSERT policies
4. **P3 - LOW:** Add policy documentation comments

### Long-term Improvements
1. Implement policy groups for complex tables
2. Add automated RLS policy testing
3. Document policy patterns in developer guide
4. Consider policy performance optimization for high-traffic tables
