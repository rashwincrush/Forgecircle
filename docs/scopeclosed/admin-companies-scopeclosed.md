# Scope Closed — `/admin/companies` Company CRM Page

**Page:** `/admin/companies` (Company CRM — List + Detail)
**Date closed:** 2026-07-08 02:21 IST
**Closed by:** Devin (FADOS V4, frontend-only scope)
**Scope tag:** 100% TIGHT — frontend-only, zero backend changes

---

## Blocked / Not Done Items

These items were identified during discovery but intentionally excluded from
this implementation cycle. They are recorded here so they are never lost and
can be picked up in a separate, explicitly approved task if needed.

### 1. Applications Tab (Company Detail)

| Field | Value |
|---|---|
| **What** | Tab showing all `job_applications` for jobs belonging to this company |
| **Why blocked** | Requires either a 2-step query (fetch jobs → fetch applications for those jobs) or a new RPC to aggregate applications by company. Both are outside the approved tight frontend-only scope. |
| **Backend needed** | Optional new RPC `get_applications_for_company(p_company_id)` OR frontend 2-step query using existing `jobs` + `job_applications` tables |
| **Effort if unblocked** | Medium |

### 2. Offers Tab (Company Detail)

| Field | Value |
|---|---|
| **What** | Tab showing all `offer_letters` for jobs belonging to this company (CTC, role, status, joining date) |
| **Why blocked** | Same as Applications — requires 2-step query via `jobs.company_id` → `offer_letters.job_id` or a new RPC. Outside tight scope. |
| **Backend needed** | Optional new RPC `get_offers_for_company(p_company_id)` OR frontend 2-step query |
| **Effort if unblocked** | Medium |

### 3. Referrals Tab (Company Detail)

| Field | Value |
|---|---|
| **What** | Tab showing alumni referral impact for this company's jobs (`alumni_referrals` table) |
| **Why blocked** | Requires 2-step query via `jobs.company_id` → `alumni_referrals.job_id` or a new RPC. Outside tight scope. |
| **Backend needed** | Optional new RPC `get_referrals_for_company(p_company_id)` OR frontend 2-step query |
| **Effort if unblocked** | Medium |

### 4. Activity Timeline (Company Detail)

| Field | Value |
|---|---|
| **What** | Chronological timeline of all changes to this company (status changes, note updates, owner reassignments, drive creations) |
| **Why blocked** | No `company_activity_log` table exists in the database. Would require a new table + a trigger to log changes + a query to retrieve logs. This is a backend/schema change — explicitly forbidden in this scope. |
| **Backend needed** | New `company_activity_log` table + `AFTER INSERT/UPDATE` trigger on `companies` + optional trigger on `placement_drives` and `jobs` for company-scoped events |
| **Effort if unblocked** | High |

### 5. Bulk Actions (List Page)

| Field | Value |
|---|---|
| **What** | Select multiple companies → batch update `verification_status` or `placement_owner_id` |
| **Why blocked** | Would require either looping `updateCompanyCrm` calls (N requests, not ideal) or a new RPC `bulk_update_companies` for atomic batch update. The RPC is a backend change — outside scope. |
| **Backend needed** | Optional new RPC `bulk_update_companies(p_ids[], p_updates)` |
| **Effort if unblocked** | Medium |

### 6. Server-Side Pagination & Search (List Page)

| Field | Value |
|---|---|
| **What** | Move search/filter/pagination from client-side to server-side using Supabase range queries + ilike filters |
| **Why blocked** | Current `fetchCompaniesForCrm` fetches all rows and filters client-side. Server-side would work with existing backend (no schema change) but would require rewriting the query helper + filter logic. Kept client-side to stay tight. Not blocked by backend — just not done. |
| **Backend needed** | None — can be done with existing Supabase query capabilities |
| **Effort if unblocked** | Low-Medium |

### 7. Logo Upload Widget (Create/Edit Page)

| Field | Value |
|---|---|
| **What** | UI to upload a company logo to Supabase Storage and save the URL to `companies.logo_url` |
| **Why blocked** | `logo_url` column already exists and is now displayed in the UI. However, uploading requires Supabase Storage bucket integration + upload logic + RLS on the storage bucket. This is a storage/backend concern — outside frontend-only scope. |
| **Backend needed** | Storage bucket + bucket RLS policy (not a table/schema change, but still a backend resource) |
| **Effort if unblocked** | Medium |

### 8. Company Description & Size Fields

| Field | Value |
|---|---|
| **What** | Add `description` (rich text) and `size` (enum: startup/small/medium/large/enterprise) columns to `companies` table |
| **Why blocked** | These columns do not exist in the current schema. Adding them is a schema migration — explicitly forbidden in this scope. |
| **Backend needed** | New migration: `ALTER TABLE companies ADD COLUMN description TEXT, ADD COLUMN size TEXT` + enum constraint + RLS already covers `*` |
| **Effort if unblocked** | Low (migration) + Low (frontend) |

### 9. Saved Views Persistence to Backend

| Field | Value |
|---|---|
| **What** | Persist saved views per-user in the database instead of localStorage |
| **Why blocked** | Would need a new `user_saved_views` table or a `user_preferences` JSONB column on `profiles`. Backend change — outside scope. |
| **Backend needed** | New table or column + RLS |
| **Effort if unblocked** | Medium |

### 10. Export Companies (CSV)

| Field | Value |
|---|---|
| **What** | Export filtered company list as CSV |
| **Why blocked** | Can be done frontend-only (no backend change) but was not requested in this scope and would add significant code. Not blocked — just not done. |
| **Backend needed** | None |
| **Effort if unblocked** | Low |

---

## Summary

| Category | Count |
|---|---|
| Items blocked by backend/schema change requirement | 6 (Applications, Offers, Referrals, Activity Timeline, Bulk Actions RPC, Saved Views persistence) |
| Items blocked by storage/backend resource | 1 (Logo Upload) |
| Items not blocked but not done (frontend-only, just not requested) | 3 (Server-side pagination, Description/Size fields, CSV Export) |
| **Total deferred items** | **10** |

---

## Scope Closure Statement

The `/admin/companies` page scope is **CLOSED** as of 2026-07-08 02:21 IST.

No further work will be done on this page unless Ashwin explicitly opens a new
task with a new scope freeze block. All items above are recorded for future
reference and must not be silently implemented without explicit approval.

**Gate tag:** STAGE-SAFE
**Scope integrity:** 100% tight — frontend-only, zero backend changes verified
