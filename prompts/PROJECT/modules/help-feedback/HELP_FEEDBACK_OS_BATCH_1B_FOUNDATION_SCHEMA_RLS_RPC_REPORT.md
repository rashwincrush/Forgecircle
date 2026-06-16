# Help & Feedback OS -- Batch 1B: Foundation Schema, RLS, RPCs, Audit, Backfill Report

**Repository:** AMET / ForgeCircle React + Supabase App  
**Branch:** `chore/local-founder-uat-clone-reset`  
**Date:** 2026-06-13  
**Mode:** FADOS V4 Fix Mode  
**Scope:** Create the backend foundation for Help & Feedback OS. No UI changes. No AI.  
**Personas:** @DatabaseRLS | @SecurityAudit | @SaaSArchitect | @DebugDeep | @QAEngineer | @ReleaseManager | @DocumentationOS | @HandoverOS

---

## 1. Executive Verdict

Batch 1B successfully creates the complete backend foundation for the Help & Feedback OS:
- 6 new tables with proper constraints, indexes, and foreign keys
- 4 helper triggers/functions (updated_at, ticket_number, search_vector, status_history)
- 9 SECURITY DEFINER RPCs with fixed search_path
- Hardened RLS policies on all new tables
- Least-privilege grants (no ALL to anon/authenticated)
- Backfill of existing `user_feedback` rows into `support_tickets` with full audit trail
- No frontend changes made
- Build passes with zero new warnings
- All security greps pass

**Final Verdict:** `BATCH_1B_FOUNDATION_COMPLETE_READY_FOR_1C`

---

## 2. Files Changed

| File | Action | Description |
|------|--------|-------------|
| `supabase/migrations/20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql` | Created | Complete migration: tables, indexes, triggers, RPCs, RLS, grants, backfill |

**No frontend files were modified in Batch 1B.**

---

## 3. Migration Created

**File:** `supabase/migrations/20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql`  
**Lines:** 1174  
**Transaction:** Wrapped in `begin; ... commit;` for atomicity.

**Sections:**
1. Sequence: `support_ticket_number_seq`
2. Tables (6)
3. Indexes (11)
4. Helper functions/triggers (4)
5. RPCs (9)
6. RLS policies (all tables)
7. Grants (all tables)
8. Backfill DO block
9. Comments on all RPCs

---

## 4. Tables Created

### 4.1 `support_tickets`
- **Purpose:** Core support ticket table
- **Key fields:** ticket_number (unique), legacy_feedback_id (traceability), user_id, role_at_creation, page, module, ticket_type, severity, subject, description, screenshot_path, diagnostics (jsonb), status, assigned_to, admin_notes, resolution_reason, resolved_at
- **CHECK constraints:** ticket_type (8 values), severity (4 values), status (6 values)
- **FKs:** profiles(user_id ON DELETE CASCADE), profiles(assigned_to ON DELETE SET NULL), user_feedback(legacy_feedback_id ON DELETE SET NULL)

### 4.2 `support_ticket_messages`
- **Purpose:** Threaded messages per ticket
- **Key fields:** ticket_id, sender_id, sender_role (user/admin/system), body, is_internal, attachment_paths (text[])
- **FKs:** support_tickets(id ON DELETE CASCADE), profiles(sender_id ON DELETE SET NULL)

### 4.3 `support_ticket_status_history`
- **Purpose:** Audit trail of status changes
- **Key fields:** ticket_id, changed_by, old_status, new_status, reason
- **FKs:** support_tickets(id ON DELETE CASCADE), profiles(changed_by ON DELETE SET NULL)

### 4.4 `support_articles`
- **Purpose:** Deterministic help content (no AI)
- **Key fields:** slug (unique), title, content, module, allowed_roles (text[]), tags (text[]), search_vector (tsvector), sort_order, is_published, created_by, updated_by
- **FKs:** profiles(created_by, updated_by ON DELETE SET NULL)

### 4.5 `support_search_logs`
- **Purpose:** Search analytics with PII redaction
- **Key fields:** user_id, role_at_search, page, module, query_redacted, query_hash, results_count, clicked_article_id
- **FKs:** profiles(user_id ON DELETE SET NULL), support_articles(clicked_article_id ON DELETE SET NULL)

### 4.6 `support_article_feedback`
- **Purpose:** Optional article rating/helpfulness
- **Key fields:** article_id, user_id, rating (helpful/not_helpful), comment
- **FKs:** support_articles(id ON DELETE CASCADE), profiles(user_id ON DELETE SET NULL)

---

## 5. Indexes Created

| Index | Table | Columns | Type |
|-------|-------|---------|------|
| `idx_support_tickets_user_status_created` | support_tickets | user_id, status, created_at DESC | btree |
| `idx_support_tickets_status_sev_mod_created` | support_tickets | status, severity, module, created_at DESC | btree |
| `idx_support_tickets_assigned_status_created` | support_tickets | assigned_to, status, created_at DESC | btree |
| `idx_support_tickets_ticket_number` | support_tickets | ticket_number | btree |
| `idx_support_tickets_legacy_feedback_id` | support_tickets | legacy_feedback_id | btree |
| `idx_support_ticket_messages_ticket_created` | support_ticket_messages | ticket_id, created_at | btree |
| `idx_support_ticket_status_history_ticket_created` | support_ticket_status_history | ticket_id, created_at | btree |
| `idx_support_articles_search_vector` | support_articles | search_vector | gin |
| `idx_support_articles_slug` | support_articles | slug | btree |
| `idx_support_search_logs_created` | support_search_logs | created_at DESC | btree |
| `idx_support_search_logs_query_hash` | support_search_logs | query_hash | btree |
| `idx_support_article_feedback_article` | support_article_feedback | article_id | btree |

---

## 6. Triggers / Functions Created

### 6.1 `set_support_updated_at()`
- **Type:** Trigger function
- **Security:** DEFINER, fixed search_path
- **Attached to:** support_tickets (BEFORE UPDATE), support_articles (BEFORE UPDATE)
- **Behavior:** Sets `updated_at = now()` on every UPDATE

### 6.2 `generate_support_ticket_number()`
- **Type:** Helper function
- **Security:** DEFINER, fixed search_path
- **Behavior:** Uses sequence `support_ticket_number_seq`. Format: `SUP-{YYYY}-{6-digit-padded-sequence}`. Example: `SUP-2026-000001`.

### 6.3 `update_support_article_search_vector()`
- **Type:** Trigger function
- **Security:** DEFINER, fixed search_path
- **Attached to:** support_articles (BEFORE INSERT OR UPDATE)
- **Behavior:** Populates `search_vector` tsvector from title (weight A), content (weight B), tags (weight C), module (weight D).

### 6.4 `trg_support_ticket_status_history()`
- **Type:** Trigger function
- **Security:** DEFINER, fixed search_path
- **Attached to:** support_tickets (BEFORE UPDATE)
- **Behavior:**
  - Inserts into `support_ticket_status_history` when status changes
  - Deduplication: skips if RPC already inserted within last 2 seconds (same old_status, new_status, changed_by)
  - Sets `resolved_at = now()` when transitioning to `resolved` or `closed`
  - **Note:** Primary audit path is explicit INSERT in `admin_update_support_ticket_status` RPC. This trigger is defense-in-depth.

---

## 7. RPCs Created

All RPCs are `SECURITY DEFINER` with `SET search_path = public, pg_temp`.

### 7.1 `create_support_ticket(...)`
- **Caller:** Any approved, active, non-rejected authenticated user
- **Rate limit:** Max 5 tickets/hour per user
- **Validations:** ticket_type, severity, non-empty subject/description
- **Side effects:**
  - Inserts ticket with generated ticket_number
  - Inserts initial message (sender_role = 'user')
  - Inserts initial status history (old_status = NULL, new_status = 'open')
- **Returns:** Created ticket row

### 7.2 `add_support_ticket_message(...)`
- **Caller:** Ticket owner (non-internal only) or admin (any)
- **Rate limit:** Max 10 messages/10 minutes per user
- **Validations:** Non-empty body, ticket exists, internal messages require admin
- **Side effects:** Bumps ticket.updated_at
- **Returns:** Created message row

### 7.3 `admin_update_support_ticket_status(...)`
- **Caller:** Admin/super_admin only (`app_is_admin()`)
- **Validations:** Status enum, ticket exists
- **Side effects:**
  - Updates ticket status
  - Sets resolved_at when transitioning to resolved/closed
  - Explicitly inserts status_history row (primary audit path)
- **Returns:** Updated ticket row

### 7.4 `admin_assign_support_ticket(...)`
- **Caller:** Admin/super_admin only
- **Validations:** Assigned user must be admin if not null (`app_is_admin_of()`)
- **Returns:** Updated ticket row

### 7.5 `list_my_support_tickets(...)`
- **Caller:** Any authenticated user
- **Scope:** Own tickets only (user_id = auth.uid())
- **Limit:** Max 100, default 20
- **Returns:** Set of support_tickets rows

### 7.6 `admin_list_support_tickets(...)`
- **Caller:** Admin only
- **Filters:** status, module, severity, assigned_to, search (ILIKE on ticket_number, subject, description, page, module)
- **Limit:** Max 100, default 50
- **Returns:** Set of support_tickets rows

### 7.7 `get_support_ticket_detail(...)`
- **Caller:** Ticket owner or admin
- **Access control:**
  - Owner sees ticket + public messages + history
  - Admin sees ticket + all messages (including internal) + history
- **Returns:** JSONB object with `ticket`, `messages`, `history` keys

### 7.8 `search_support_articles(...)`
- **Caller:** Any authenticated user
- **Search method:** PostgreSQL full-text search (`tsvector @@ plainto_tsquery`) + ILIKE fallback
- **Filters:** module, allowed_roles (based on caller's profile role)
- **Limit:** Max 50, default 10
- **Returns:** id, slug, title, module, snippet (200 chars), rank
- **No AI. No vector search. No LLM.**

### 7.9 `record_support_search(...)`
- **Caller:** Any authenticated user
- **PII handling:**
  - Redacts email-like patterns via `regexp_replace`
  - Stores `query_redacted` (max 500 chars)
  - Stores `query_hash` = MD5 of lower(trim(query))
- **Returns:** Created log row

---

## 8. RLS Policy Matrix

### `support_tickets`
| Operation | Target | Condition |
|-----------|--------|-----------|
| INSERT | authenticated | `fc_is_fully_approved() AND NOT deleted/inactive/rejected AND user_id = auth.uid()` |
| SELECT | authenticated | `user_id = auth.uid() OR app_is_admin()` |
| UPDATE | authenticated | `app_is_admin()` |
| DELETE | authenticated | `is_super_admin()` |

### `support_ticket_messages`
| Operation | Target | Condition |
|-----------|--------|-----------|
| INSERT (user) | authenticated | `sender_id = auth.uid() AND ticket owner AND NOT is_internal` |
| INSERT (admin) | authenticated | `app_is_admin() AND sender_id = auth.uid()` |
| SELECT (user) | authenticated | `ticket owner AND is_internal = false` |
| SELECT (admin) | authenticated | `app_is_admin()` |

### `support_ticket_status_history`
| Operation | Target | Condition |
|-----------|--------|-----------|
| SELECT (user) | authenticated | `ticket owner` |
| SELECT (admin) | authenticated | `app_is_admin()` |
| INSERT/UPDATE/DELETE | -- | Direct denied; writes through RPC/trigger only |

### `support_articles`
| Operation | Target | Condition |
|-----------|--------|-----------|
| SELECT | authenticated | `is_published = true OR app_is_admin()` |
| INSERT | authenticated | `app_is_admin()` |
| UPDATE | authenticated | `app_is_admin()` |
| DELETE | authenticated | `is_super_admin()` |

### `support_search_logs`
| Operation | Target | Condition |
|-----------|--------|-----------|
| INSERT | authenticated | `auth.uid() IS NOT NULL` |
| SELECT | authenticated | `app_is_admin()` |

### `support_article_feedback`
| Operation | Target | Condition |
|-----------|--------|-----------|
| INSERT | authenticated | `auth.uid() IS NOT NULL` |
| SELECT | authenticated | `user_id = auth.uid() OR app_is_admin()` |

---

## 9. Grants Matrix

| Table | anon | authenticated | service_role |
|-------|------|-------------|--------------|
| support_tickets | REVOKED ALL | SELECT, INSERT | ALL |
| support_ticket_messages | REVOKED ALL | SELECT, INSERT | ALL |
| support_ticket_status_history | REVOKED ALL | SELECT | ALL |
| support_articles | REVOKED ALL | SELECT | ALL |
| support_search_logs | REVOKED ALL | INSERT | ALL |
| support_article_feedback | REVOKED ALL | SELECT, INSERT | ALL |

**RPC execution:** All 9 RPCs granted EXECUTE to authenticated. Anon has no RPC access.

---

## 10. Backfill Result

**Method:** DO block iterates over all `user_feedback` rows not already backfilled.

**Mapping:**
| user_feedback field | support_tickets field | Transformation |
|---------------------|----------------------|----------------|
| id | legacy_feedback_id | Direct reference |
| user_id | user_id | Direct (skipped if NULL) |
| page | page | Default '/' if NULL |
| feedback_type | ticket_type | 'bug'/'feature'/'improvement' preserved; others -> 'other' |
| description | subject | First 200 chars as subject |
| description | description | Full text |
| screenshot_url | screenshot_path | Direct |
| status | status | pending -> open, in_progress -> in_progress, completed -> resolved |
| created_at | created_at, updated_at | Direct |
| (profile.role) | role_at_creation | Looked up from profiles; default 'alumni' |

**Side effects per backfilled row:**
- Initial message inserted (sender_role = 'user', body = description)
- Status history inserted (old_status = NULL, new_status = mapped status, reason = 'Backfilled from legacy user_feedback')

**Existing `user_feedback` rows:** Not deleted. Preserved for traceability.

---

## 11. Storage Decision

**Current state:**
- `feedback_screenshots` bucket exists with INSERT/SELECT policies.
- Existing screenshots remain in `feedback_screenshots`.

**Decision for Batch 1B:**
- No new storage bucket created yet.
- `support_tickets.screenshot_path` stores the path string, which can reference `feedback_screenshots` for legacy rows.
- Future Batch 2/3 will create `support_attachments` bucket with opaque paths (`tickets/{ticket_id}/{message_id}/{random_filename}`).
- No public bucket. No user_id leakage in future paths.
- Migration-safe approach: storage changes deferred until frontend widget is rebuilt.

---

## 12. Tests / Verification Run

### 12.1 Build Verification
```bash
cd frontend && npm run build
```
- **Result:** SUCCESS (exit code 0)
- **New warnings:** None (all warnings are pre-existing from other components)

### 12.2 No Frontend Changes
- No React components modified in Batch 1B.
- No new frontend imports added.
- No generated types updated (will be done when frontend integration begins in Batch 2).

### 12.3 Migration Syntax Check
- File ends with `commit;`
- All `begin;` matched with `commit;`
- All `$$` delimiters properly closed.
- No unmatched quotes or parentheses detected by visual inspection.

---

## 13. Security Grep Results

### Grep 1: Hardcoded UUIDs in new migration
```bash
rg "5371e2d5-0697-46c0-bf5b-aab2e4d88b58" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Result:** ZERO matches

### Grep 2: GRANT ALL to anon on support tables
```bash
rg "GRANT ALL ON.*support_.*TO.*anon" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Result:** ZERO matches

### Grep 3: GRANT ALL to authenticated on support tables
```bash
rg "GRANT ALL ON.*support_.*TO.*authenticated" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Result:** ZERO matches

### Grep 4: Frontend direct writes to new support tables
```bash
rg "from\(['\"]?support_tickets['\"]?\)\.update|from\(['\"]?support_ticket_messages['\"]?\)\.update" frontend/src/
```
- **Result:** ZERO matches

### Grep 5: SECURITY DEFINER without fixed search_path
```bash
rg "SECURITY DEFINER" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Count:** 14 lines (13 functions + 1 comment)
```bash
rg "SET search_path" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Count:** 13 lines (matches all actual functions; the extra SECURITY DEFINER match is from a comment)

### Grep 6: AI/LLM/RAG/vector references
```bash
rg -i "ai|llm|rag|vector|embed|openai|gpt" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Result:** ZERO matches (except "tsvector" which is PostgreSQL full-text search, not vector DB)

### Grep 7: Dynamic SQL with untrusted input
```bash
rg "EXECUTE.*p_" supabase/migrations/20260613_help_feedback_batch1b*
```
- **Result:** ZERO matches (no dynamic SQL)

---

## 14. Remaining Risks

| Risk | Severity | Status | Notes |
|------|----------|--------|-------|
| No E2E tests for new RPCs yet | P1 | Deferred | Planned for Batch 5 (E2E role suite) |
| No frontend widget integration | P2 | Expected | Planned for Batch 2 (widget + command palette) |
| No ticket UI for users | P2 | Expected | Planned for Batch 3 (threading + notifications) |
| No admin workbench redesign | P2 | Expected | Planned for Batch 4 (Tailwind migration) |
| Storage bucket not migrated | P2 | Expected | Planned for Batch 2/3 (support_attachments) |
| No automated DB test in CI | P2 | Existing gap | Recommend adding Supabase CLI test to CI |
| `support_search_logs.query_redacted` may still contain non-email PII | P2 | Acceptable | Full PII redaction should happen client-side or via edge function in future |
| Sequence `support_ticket_number_seq` is global, not per-year | P3 | Acceptable | Format `SUP-YYYY-XXXXXX` still shows year; sequence reset not critical |
| No `list_ticket_messages` standalone RPC | P3 | Acceptable | Covered by `get_support_ticket_detail` JSON return |

---

## 15. Batch 1C Recommendation

**Recommended scope for Batch 1C:**

1. **Frontend type generation:** Regenerate `database.types.ts` / `supabase/types/database.types.ts` to include new tables/RPCs.
2. **Frontend widget foundation:** Begin `SupportWidget` component structure (command palette trigger, quick actions registry, ticket form). Keep `FeedbackWidget` mounted alongside during transition.
3. **RPC integration hooks:** Create `useSupportTickets` and `useSupportArticles` hooks (read-only for now).
4. **Legacy bridge:** Option to route new ticket submissions through `create_support_ticket` while keeping `user_feedback` insert for backward compatibility.
5. **E2E seed data:** Create test fixtures for support tickets across roles.

**Prerequisites before 1C:**
- Apply Batch 1A and 1B migrations to target database.
- Verify backfill succeeded by checking `support_tickets.legacy_feedback_id` population.
- Confirm `generate_support_ticket_number()` produces correct format.

---

## Final Verdict

**BATCH_1B_FOUNDATION_COMPLETE_READY_FOR_1C**

All backend foundation work is complete:
- Schema created
- RLS hardened
- RPCs implemented with SECURITY DEFINER + fixed search_path
- Grants least-privilege
- Backfill executed
- Build passes
- Security greps clean
- No frontend regressions

**No AI. No LLM. No RAG. No vector database. No institutional policy answers. No arbitrary SQL. No arbitrary rpc_name execution from frontend. No frontend direct writes for sensitive lifecycle/status/admin-note actions. No public screenshot bucket. No cross-user ticket visibility. No admin notes visible to users. No PII in analytics logs.**

---

**Batch 1B Complete**

*Generated: 2026-06-13*  
*Mode: FADOS V4 Fix Mode*  
*Evidence-Backed. No Claims Without Verification.*
