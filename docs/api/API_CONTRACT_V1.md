# Platform API Contract — Version 1.0

**Effective Date:** 2026-06-16  
**Status:** Active  
**Maintainer:** Platform Engineering  

---

## Versioning Policy

| Version | Status | Support Until | Notes |
|---------|--------|---------------|-------|
| 1.0 | **Active** | 2027-06-16 | Current stable version |

### Version Header
All API responses include: `X-API-Version: 1.0`

### Breaking Change Policy
- **Breaking changes** require a new major version
- **Minimum 90-day deprecation notice** before removing any endpoint
- Deprecated endpoints return `X-Deprecation-Notice` header

---

## Core RPC Endpoints

### Authentication & Profile
| Function | Auth Required | Description |
|----------|:-------------:|-------------|
| `get_profile_by_id(p_user_id)` | Yes | Fetch user profile |
| `fc_is_fully_approved()` | Yes | Check if current user is approved |
| `is_site_admin()` | Yes | Check if current user is admin |

### Messaging
| Function | Auth Required | Description |
|----------|:-------------:|-------------|
| `send_dm_message(p_thread_id, p_body, p_attachments)` | Yes | Send a direct message |
| `report_dm_message(p_message_id, p_reason)` | Yes | Report a message |
| `admin_resolve_message_report(p_report_id, p_status, p_notes)` | Admin | Resolve a report |

### Connections
| Function | Auth Required | Description |
|----------|:-------------:|-------------|
| `are_connected(p_user_a, p_user_b)` | Yes | Check connection status |
| `send_connection_request(p_recipient_id)` | Yes | Send connection request |

### Mentorship
| Function | Auth Required | Description |
|----------|:-------------:|-------------|
| `mentorship_request_create(p_mentor_id, p_message)` | Yes | Request mentorship |
| `mentorship_open_chat(p_relationship_id)` | Yes | Open chat for relationship |

### System
| Function | Auth Required | Description |
|----------|:-------------:|-------------|
| `health_check()` | No | System health ping |
| `get_feature_flags()` | No | Get all feature flag states |
| `get_security_context()` | Yes | Get current auth context |

### Dashboard
| Function | Auth Required | Description | Rate Limit |
|----------|:-------------:|-------------|:----------:|
| `get_dashboard_summary_for_user(p_user_id)` | Yes | Personalized dashboard metrics, events, jobs | 60/min |
| `get_admin_dashboard_metrics()` | Admin | Admin overview: alumni, jobs, events, mentorships | 60/min |
| `get_admin_registration_chart(p_days)` | Admin | Daily user registrations for chart widget | 60/min |
| `get_unread_message_count(p_user_id)` | Yes | Real-time unread DM count | 120/min |
| `export_admin_metrics(p_format)` | Admin | Structured metrics export (JSON/CSV-ready) | 10/min |
| `check_dashboard_rate_limit(p_rpc_name, p_max_calls, p_window_minutes)` | Yes | Internal rate limit enforcer | — |

---

## Error Codes

| Code | HTTP Equivalent | Description |
|------|----------------|-------------|
| `PGRST116` | 404 | Row not found |
| `exclusion_violation` | 429 | Rate limit exceeded |
| `insufficient_privilege` | 403 | Permission denied |
| `check_violation` | 400 | Validation failed |

---

## Rate Limits

| Scope | Limit | Window |
|-------|-------|--------|
| Messages (per thread) | 50 | 1 minute |
| Thread creation | 20 | 1 hour |
| API calls (per IP) | 100 | 15 minutes |
| Report submission | 5 | 1 hour |

---

## Data Retention Policy

| Data Type | Retention | Notes |
|-----------|-----------|-------|
| Messages (active) | Indefinite | Until user deletes |
| Messages (deleted) | 30 days | Then hard-purged |
| Audit logs | 7 years | Immutable — cannot be deleted |
| IP rate limit records | 24 hours | Auto-cleaned |
| Session tokens | Per Supabase JWT TTL | Default 1 hour |

---

## Security

- All endpoints require valid Supabase JWT (except `health_check`, `get_feature_flags`)
- Row Level Security (RLS) enforced on all tables
- No service_role key exposed to frontend
- HTTPS only — HTTP redirected to HTTPS at CDN level

---

*This document is the single source of truth for API contracts. Changes require a PR review.*
