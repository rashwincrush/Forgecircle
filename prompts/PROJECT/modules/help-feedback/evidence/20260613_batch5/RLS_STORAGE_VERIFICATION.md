# Batch 5 RLS and Storage Verification

**Date:** 2026-06-13
**Scope:** Database policies, RPC security, storage RLS

---

## 1. RPC Security Verification

All 9 support RPCs in `20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql`:

| RPC | SECURITY DEFINER | search_path | Auth Check | Role Validation | Status Enum | Path Validation |
|-----|-----------------|-------------|------------|-----------------|-------------|-----------------|
| create_support_ticket | Yes | public, pg_temp | auth.uid() | is_fully_approved() | N/A | N/A |
| list_my_support_tickets | Yes | public, pg_temp | auth.uid() | ticket owner only | N/A | N/A |
| get_support_ticket_detail | Yes | public, pg_temp | auth.uid() | owner or admin | N/A | N/A |
| add_support_ticket_message | Yes | public, pg_temp | auth.uid() | owner or admin | N/A | **Yes (Batch 4)** |
| search_support_articles | Yes | public, pg_temp | auth.uid() | any approved | N/A | N/A |
| record_support_search | Yes | public, pg_temp | auth.uid() | any approved | N/A | N/A |
| admin_list_support_tickets | Yes | public, pg_temp | auth.uid() | app_is_admin() | N/A | N/A |
| admin_update_support_ticket_status | Yes | public, pg_temp | auth.uid() | app_is_admin() | Yes | N/A |
| admin_assign_support_ticket | Yes | public, pg_temp | auth.uid() | app_is_admin() | N/A | N/A |

**Result:** All 9 RPCs are `SECURITY DEFINER` with fixed `search_path = public, pg_temp`.

**Verdict:** PASS

---

## 2. Attachment Path Validation (Batch 4 Hardening)

Validation rules in `add_support_ticket_message`:

| Rule | Implementation | Error Code |
|------|---------------|------------|
| Prefix match | `path LIKE 'tickets/{ticketId}/%'` | 22023 |
| No directory traversal | `path NOT LIKE '%..%'` | 22023 |
| No backslashes | `path NOT LIKE '%\\%'` | 22023 |
| No double slashes | `path NOT LIKE '%//%'` | 22023 |
| Allowed extensions | `png, jpg, jpeg, webp, gif, pdf` | 22023 |

**Verdict:** PASS

---

## 3. Storage RLS Policies

Bucket: `support_attachments` (private)

| Policy | Operation | Condition |
|--------|-----------|-----------|
| support_attachments_upload | INSERT | authenticated |
| support_attachments_select_owner | SELECT | owner = auth.uid() |
| support_attachments_select_admin | SELECT | app_is_admin() |
| support_attachments_delete_owner | DELETE | owner = auth.uid() |
| support_attachments_delete_admin | DELETE | app_is_admin() |

**No public SELECT policy. No anon access.**

**Verdict:** PASS

---

## 4. Notification Safety

| RPC | Notifies User | Condition | Isolation |
|-----|---------------|-----------|-----------|
| add_support_ticket_message | Yes | Admin + public reply + not self | EXCEPTION WHEN OTHERS THEN NULL |
| admin_update_support_ticket_status | Yes | Status actually changed | EXCEPTION WHEN OTHERS THEN NULL |

**Notification failures never block primary operation.**

**Verdict:** PASS

---

## 5. Role Matrix Verification

| Action | Student | Alumni | Employer | Admin | Super Admin | Anon | Pending |
|--------|---------|--------|----------|-------|-------------|------|---------|
| Create ticket | Yes* | Yes* | Yes* | Yes* | Yes* | No | No |
| Read own tickets | Yes | Yes | Yes | Yes | Yes | No | No |
| Read other tickets | No | No | No | No | No | No | No |
| Update status | No | No | No | Yes | Yes | No | No |
| Assign ticket | No | No | No | Yes | Yes | No | No |
| Send internal msg | No | No | No | Yes | Yes | No | No |
| Read admin queue | No | No | No | Yes | Yes | No | No |

*Requires `is_fully_approved()` and `auth.uid()`.

**Verdict:** PASS
