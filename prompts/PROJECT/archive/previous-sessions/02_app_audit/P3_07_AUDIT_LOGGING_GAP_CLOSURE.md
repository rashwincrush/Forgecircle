# P3 07 — Audit Logging Gap Closure Review

**Date:** 2026-06-07
**Phase:** 3.7
**Status:** COMPLETE — Reviewed, no migrations created without human approval

---

## Existing Audit Infrastructure

| Table | What It Logs | Actor | Target | Metadata |
|-------|-------------|-------|--------|----------|
| `activity_log` | Generic activities | user_id | — | description, activity_type, metadata JSONB |
| `activity_events` | Activity events | — | — | — |
| `activity_logs` | Activity logs | — | — | — |
| `admin_analytics_audit_log` | Admin analytics | admin | — | — |
| `admin_deletion_audit_log` | Admin deletions | admin | user_id | deletion metadata |
| `admin_invalid_degree_programs_audit` | Degree program validation | admin | — | — |
| `ai_usage_logs` | AI feature usage | user_id | — | tokens, model, prompt |
| `avatar_upload_log` | Avatar uploads | user_id | — | URL, size |
| `blocked_user_actions_log` | Block/unblock actions | performed_by | user_id | actions_taken JSONB (cascades) |
| `calendar_consent_audit` | Calendar consent | user_id | — | consent_state |
| `email_consent_audit` | Email consent | user_id | — | consent_state |
| `email_logs` | Email delivery | — | recipient | status, provider |
| `group_audit_log` | Group changes | user_id | group_id | action, old_val, new_val |
| `group_membership_audit` | Membership changes | user_id | group_id | joined_at, left_at |
| `job_application_audit` | Job applications | user_id | job_id | status transitions |
| `mentorship_schedule_audit` | Mentorship sessions | user_id | session_id | schedule changes |
| `notification_audit` / `notification_audit_log` | Notification events | — | — | — |
| `profile_approval_audit` / `profile_approval_log` | Profile approvals | admin | user_id | approval_state |
| `user_activity_logs` | User activities | user_id | — | activity_type |
| `security_question_attempts` | Security question attempts | email | — | attempt_type, success, IP |
| `registration_rate_limits` | Registration attempts | IP | email | attempt_count |

---

## Gap Analysis

### 1. Storage Delete Operations — GAP

| Aspect | Finding |
|--------|---------|
| Current log | None found |
| Risk | Medium — deleted files (resumes, avatars, offer letters, event images) are not auditable |
| Recommended fix | Add trigger or edge function hook to log `storage.object_delete` events to `activity_log` |
| Actor | user_id (from auth) |
| Target | bucket_name, object_path |
| Metadata | file_size, deleted_at |

### 2. Notification Read/Open — PARTIAL

| Aspect | Finding |
|--------|---------|
| Current log | `notification_audit` / `notification_audit_log` tables exist |
| Risk | Low — need to verify these tables actually capture read/open events vs. just send events |
| Recommended fix | Verify schema; if only send events are logged, add read_at / opened_at tracking |
| Actor | user_id |
| Target | notification_id |
| Metadata | read_at, opened_at |

### 3. Message Read Receipts — GAP

| Aspect | Finding |
|--------|---------|
| Current log | None found |
| Risk | Low — read receipts are privacy-sensitive; logging may not be desirable |
| Recommended fix | If business requires read receipts for compliance, add `dm_message_reads` table; otherwise document as intentional omission |
| Actor | user_id |
| Target | message_id |
| Metadata | read_at |

### 4. Connection Accept/Decline — GAP

| Aspect | Finding |
|--------|---------|
| Current log | None found in audit tables; `connections` table tracks status but no historical audit |
| Risk | Low — status is in `connections` table, but no who/when audit trail |
| Recommended fix | Add insert to `activity_log` on connection status change (pending → accepted, pending → declined) |
| Actor | user_id (acceptor/decliner) |
| Target | connection_id, requester_id |
| Metadata | old_status, new_status, changed_at |

### 5. Password/Security Reset Activity — PARTIAL

| Aspect | Finding |
|--------|---------|
| Current log | `security_question_attempts` tracks failed attempts and lockouts; `password_reset_tokens` table exists |
| Risk | Low — attempt tracking is good; successful resets are not explicitly audited outside token table |
| Recommended fix | Log successful password resets to `activity_log` with type `'password_reset_completed'` |
| Actor | user_id (after verification) |
| Target | user_id |
| Metadata | reset_method ('email' or 'security_question'), completed_at |

### 6. Admin Export/Download — GAP

| Aspect | Finding |
|--------|---------|
| Current log | None found |
| Risk | Medium — GDPR/data portability exports should be auditable |
| Recommended fix | Add insert to `activity_log` on export initiation with type `'data_export'` |
| Actor | admin user_id |
| Target | export_type ('user_data', 'analytics', etc.) |
| Metadata | record_count, format, initiated_at |

### 7. Public Auth Abuse Events — PARTIAL

| Aspect | Finding |
|--------|---------|
| Current log | `registration_rate_limits` and `security_question_attempts` track abuse attempts |
| Risk | Low — rate limit tables serve as informal abuse logs |
| Recommended fix | If formal abuse reporting is needed, aggregate rate_limit tables into `activity_log` with type `'auth_abuse_detected'` |
| Actor | IP address |
| Target | endpoint |
| Metadata | attempt_count, threshold, blocked_until |

---

## Summary Table

| Action | Current Log? | Table/Function | Risk | Fix Needed | Auto-Fix? |
|--------|-------------|----------------|------|-----------|-----------|
| Storage delete | No | — | Medium | Add trigger or edge function | No |
| Notification read/open | Partial | `notification_audit` | Low | Verify schema | No |
| Message read receipt | No | — | Low | Intentional omission or add table | No |
| Connection accept/decline | No | `connections` only | Low | Add `activity_log` insert | No |
| Password reset success | Partial | `password_reset_tokens` | Low | Add `activity_log` insert | No |
| Admin export/download | No | — | Medium | Add `activity_log` insert | No |
| Auth abuse events | Partial | `registration_rate_limits`, `security_question_attempts` | Low | Aggregate to `activity_log` if needed | No |

---

## Recommended Priorities for Launch

| Priority | Action | Why |
|----------|--------|-----|
| **P1 (Before launch)** | Storage delete audit | Resumes and offer letters are sensitive; deletion must be traceable |
| **P2 (Before launch)** | Admin export audit | GDPR compliance requires traceability of data exports |
| **P3 (Post-launch)** | Connection accept/decline audit | Good for dispute resolution, but not blocking |
| **P4 (Post-launch)** | Password reset success audit | Already partially covered by token table |
| **P5 (Optional)** | Notification read receipt audit | Privacy-sensitive; only if business requires it |
| **P6 (Optional)** | Auth abuse formal audit | Rate limit tables are sufficient for most cases |

---

## No Migrations Created

Per operating rules, no migrations were created for these gaps because:
1. They are **non-blocking** for launch (existing tables handle core compliance)
2. Each requires **human approval** on schema design (what metadata to capture, retention policy)
3. Triggers on `storage.objects` require careful testing to avoid performance impact

When ready to implement, each gap should get:
- Migration file with rollback
- Test query proof
- Documentation update

---

## Next Step

Proceed to **P3.8 — Launch Checklist**.
