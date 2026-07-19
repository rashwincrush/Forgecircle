# V2 Support / Audit Workflow

**Date:** 2026-07-19  
**Scope:** Break-glass support access, tenant owner approval, session expiry, audit logging, and revocation  
**Audience:** Platform support admin, tenant owner, platform auditor  

---

## Models

| Table | Purpose |
|-------|---------|
| `public.support_access_sessions` | Tracks break-glass support sessions requested by platform staff |
| `public.audit_events` | Immutable audit log for all privileged actions |
| `public.tenant_memberships` | Normal tenant membership roles |
| `public.platform_memberships` | Platform-wide roles (`platform_owner`, `platform_admin`, `implementation_admin`, `support_admin`, `auditor`) |

`support_access_sessions.status` uses `support_session_status_enum`: `requested`, `approved`, `denied`, `active`, `expired`, `revoked`.

---

## Break-Glass Support Session Flow

### 1. Support Admin Requests Access

A platform support admin (`support_admin` or `implementation_admin`) creates a request:

```sql
INSERT INTO public.support_access_sessions (
  tenant_id,
  requested_by,
  access_reason,
  sensitivity_level,
  expires_at
)
VALUES (
  <tenant_id>,
  <support_admin_user_id>,
  'Investigating job import failure for tenant-a',
  'medium',
  now() + interval '2 hours'
);
```

Required fields:
- `tenant_id`: target tenant
- `requested_by`: support staff user id
- `access_reason`: free-text business reason
- `sensitivity_level`: `low`, `medium`, `high`, `critical`
- `expires_at`: absolute timestamp; recommended max 4 hours for live support, 24 hours for implementation setup

### 2. Tenant Owner Approval

The `tenant_owner` of the target tenant reviews and approves:

```sql
UPDATE public.support_access_sessions
SET status = 'approved',
    approved_by = <tenant_owner_id>,
    starts_at = now()
WHERE id = <session_id>
  AND status = 'requested';
```

Approval must:
- Be performed by a user with `tenant_memberships.role = 'tenant_owner'` for the same `tenant_id`.
- Be logged to `audit_events`.

### 3. Audit Event on Approval

```sql
INSERT INTO public.audit_events (
  scope_type,
  tenant_id,
  actor_id,
  actor_platform_role,
  actor_tenant_role,
  action_code,
  entity_type,
  entity_id,
  before_data,
  after_data,
  metadata
)
VALUES (
  'platform',
  <tenant_id>,
  <tenant_owner_id>,
  NULL,
  'tenant_owner',
  'support_session_approved',
  'support_access_sessions',
  <session_id>,
  '{"status":"requested"}'::jsonb,
  '{"status":"approved"}'::jsonb,
  jsonb_build_object(
    'requested_by', <support_admin_id>,
    'access_reason', 'Investigating job import failure for tenant-a',
    'expires_at', <expires_at>
  )
);
```

### 4. Session Becomes Active

Once approved, the support admin's platform role grants temporary access to the tenant's data for the duration of the session. Access checks should:
- Verify `support_access_sessions.status = 'approved'` and `now() BETWEEN starts_at AND expires_at`.
- Verify the requesting user has a `platform_memberships.role` of `support_admin` or `implementation_admin`.
- Log every read/write as `audit_events` with `scope_type = 'support_session'` and reference the `session_id`.

### 5. Support Actions Under Session

All actions performed during a support session must be logged:

```sql
INSERT INTO public.audit_events (
  scope_type,
  tenant_id,
  actor_id,
  actor_platform_role,
  action_code,
  entity_type,
  entity_id,
  before_data,
  after_data,
  metadata
)
VALUES (
  'support_session',
  <tenant_id>,
  <support_admin_id>,
  'support_admin',
  'support_data_accessed',
  'import_batches',
  <batch_id>,
  NULL,
  NULL,
  jsonb_build_object('support_access_session_id', <session_id>, 'action', 'viewed import batch')
);
```

### 6. Expiry

A cron or Edge Function should run every 15 minutes:

```sql
UPDATE public.support_access_sessions
SET status = 'expired'
WHERE status = 'approved'
  AND expires_at < now();
```

Expired sessions are logged to `audit_events`.

### 7. Revocation

Tenant owner or platform owner can revoke early:

```sql
UPDATE public.support_access_sessions
SET status = 'revoked'
WHERE id = <session_id>;
```

Log `support_session_revoked`.

---

## Support Tickets

| Table | Purpose |
|-------|---------|
| `public.support_tickets` | Ticket header |
| `public.support_ticket_messages` | Threaded messages; `is_internal` flag for agent-only notes |

### Create Ticket

```sql
INSERT INTO public.support_tickets (
  tenant_id,
  requester_id,
  priority,
  subject,
  description,
  category,
  source
)
VALUES (
  <tenant_id>,
  <user_id>,
  'high',
  'Cannot import alumni CSV',
  'The dry run says validation failed but no details shown.',
  'import',
  'web'
);
```

### Add Message

```sql
INSERT INTO public.support_ticket_messages (
  support_ticket_id,
  author_id,
  is_internal,
  body
)
VALUES (
  <ticket_id>,
  <support_admin_id>,
  true,
  'Asked tenant admin to share the CSV header row.'
);
```

Internal messages (`is_internal = true`) should only be visible to platform/support staff, not the tenant requester. Enforce via RLS.

---

## Audit Events Required

| Event | Action Code | Actor |
|-------|-------------|-------|
| Support session requested | `support_session_requested` | Support admin |
| Support session approved | `support_session_approved` | Tenant owner |
| Support session denied | `support_session_denied` | Tenant owner |
| Support session activated | `support_session_activated` | System |
| Support session expired | `support_session_expired` | System |
| Support session revoked | `support_session_revoked` | Tenant owner / platform owner |
| Support data accessed | `support_data_accessed` | Support admin |
| Support data modified | `support_data_modified` | Support admin |
| Support ticket created | `support_ticket_created` | User / admin |
| Support ticket message added | `support_ticket_message_added` | User / admin |
| Support ticket resolved | `support_ticket_resolved` | Support admin |

---

## RLS / Authorization Notes

- `support_access_sessions` RLS should allow `platform_owner`, `platform_admin`, and `support_admin` to view all rows; tenant owners can only view rows for their `tenant_id`.
- `support_tickets` RLS: tenant users see their own tickets; tenant admins see all tickets for their tenant; support staff see all tickets.
- `support_ticket_messages` RLS: hide `is_internal = true` rows from tenant requesters.
- Audit events are immutable; no `UPDATE` or `DELETE` grants to any role except `service_role`.
