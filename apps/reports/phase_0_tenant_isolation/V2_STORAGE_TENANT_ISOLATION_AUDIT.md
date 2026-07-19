# ForgeCircle V2 — Stage 11 Storage Tenant Isolation Audit

**Date:** 2026-07-20
**Scope:** Supabase Storage (`storage.*` schema on `127.0.0.1:54322`), `apps/web/src/**/*.js`, `supabase/functions/**/*.ts`
**Source of truth:** live `storage.buckets`, `pg_policies`, `pg_class`, `storage.objects` definition, plus code inspection
**Status:** Discovery / audit only. No code or DB changes were made. No commit or push.

---

## 1. Executive Summary

The local database only contains **two** storage buckets (`csv_files`, `images`) and **three** RLS policies, **all** of them on `csv_files`. The frontend and edge functions reference at least **11 additional buckets** (`avatars`, `resumes`, `logos`, `company-logos`, `event-images`, `news-images`, `group_avatars`, `group_posts`, `message-attachments`, `offer-letters`, `support_attachments`) that are **missing** from the current DB. As a result, most file types have **no tenant isolation** in the current schema, and several code paths either target buckets that do not exist or rely on public URLs / `service_role` bypasses that ignore tenant boundaries.

The only bucket with active RLS, `csv_files`, is **not** path-scoped to the tenant prefix and therefore still allows cross-tenant access for any tenant admin.

**Overall verdict:** **FAIL** for Stage 11 storage tenant isolation.

---

## 2. Methodology

```sql
-- Buckets
SELECT id, name, public, file_size_limit, allowed_mime_types
FROM storage.buckets;

-- RLS policies on storage tables
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'storage';

-- RLS enabled flags
SELECT relname, relrowsecurity, relforcerowsecurity
FROM pg_class
WHERE relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'storage');
```

Code inspection used ripgrep across `apps/web/src` and `supabase/functions` for patterns:
- `supabase\.storage\.from`
- `\.from\(['"]...['"]\)\.(upload|download|remove|getPublicUrl|createSignedUrl|list)`

---

## 3. Database Inventory

### 3.1 Storage buckets

| id | name | public | file_size_limit | allowed_mime_types |
|---|---|---|---|---|
| images | images | false | 52428800 | `{image/png,image/jpeg}` |
| csv_files | csv_files | false | 10485760 | `{text/csv,application/vnd.ms-excel,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet}` |

### 3.2 RLS policies on `storage.objects`

| policy | cmd | roles | qual / with_check |
|---|---|---|---|
| csv_files_delete_admin | DELETE | authenticated | `(bucket_id = 'csv_files') AND is_tenant_admin(current_tenant_id())` |
| csv_files_select_admin | SELECT | authenticated | `(bucket_id = 'csv_files') AND is_tenant_admin(current_tenant_id())` |
| csv_files_upload_admin | INSERT | authenticated | `(bucket_id = 'csv_files') AND is_tenant_admin(current_tenant_id())` |

### 3.3 RLS state

- `storage.objects`: RLS enabled (`relrowsecurity = t`).
- `storage.buckets`: RLS enabled (`relrowsecurity = t`) but **no policies** exist.
- `images` bucket has **no** RLS policies; with RLS enabled and no policies, authenticated users cannot access it unless `service_role` is used.

---

## 4. Frontend / Edge Storage Access Map

### 4.1 Frontend `supabase.storage.from(...)` calls

| Bucket | Purpose | Operation | Path convention in code | Location |
|---|---|---|---|---|
| `avatars` | Profile avatars | upload / getPublicUrl / delete (via RPC) | `${userId}/${timestamp}.${ext}` | `services/avatar.js` L137-169, L178 |
| `resumes` | User resumes | upload / getSignedUrl / remove | `${userId}/${timestamp}-${random}.${ext}` | `ProfileResume.js` L62-65, L119-126, L198-200; `ApplyDialog.jsx` L154-157; `JobApplicationStatus.js` L70-73; `ManageJobApplications.js` L276-279, L758-761 |
| `logos` | Job / company logos | upload / getPublicUrl | `${userId}/${uuid}_${name}` or `company-logos/${companyId}-${timestamp}.${ext}` | `PostJob.js` L1037-1053, L1304-1320; `EditCompanyProfile.js` L98-109 |
| `company-logos` | Job edit logos | upload / getPublicUrl | `${userId}/${timestamp}_${name}` | `EditJob.js` L234-249 |
| `group_avatars` | Group avatars | upload / getPublicUrl | `${groupId}/avatar.${ext}` | `GroupDetail.js` L877-884; `CreateGroup.js` L85-101; `utils/supabase.js` L1569-1588 |
| `group_posts` | Group post images | upload / getPublicUrl | `${groupId}/${postId}/${timestamp}-${safeName}` | `utils/supabase.js` L1604-1620 |
| `message-attachments` | DM attachments | upload / getPublicUrl | `${userId}/${threadId}/${timestamp}.${ext}` | `ChatWindow.js` L508-523 |
| `message_attachments` | DM attachments (unused helper) | upload / createSignedUrl | `${userId}/${timestamp}-${file.name}` | `utils/supabase.js` L994-1014 |
| `event-images` | Event cover / payment proof | upload / getPublicUrl | `${userId}/${eventId}-${timestamp}.${ext}` or `${userId}/${eventId}-proof-${timestamp}.${ext}` | `saveEventImage.js` L21-34; `EventDetail.js` L663-672 |
| `news-images` | News feature images | upload / getPublicUrl / remove | `${userId}/${newsId}/${timestamp}.${ext}` | `api/news.js` L33, L279, L526-543 |
| `offer-letters` | Offer letters | upload / remove / createSignedUrl | `${employerId}/${applicationId}/${timestamp}_${name}` | `ManageJobApplications.js` L562-585; `StudentPlacementStatusSection.jsx` L175-177; `AdminDriveOffersPage.jsx` L153-155 |
| `csv_files` | CSV imports | upload | `${tenantId}/${timestamp}_${random}.${ext}` | `components/Admin/CSVImportExport.js` L289-303 |
| `support_attachments` | Support ticket files | upload / createSignedUrl / remove | `tickets/${ticketId}/${randomFilename}` | `api/supportAttachments.js` L8, L69-96, L104-128 |

### 4.2 Edge Function storage access

| Function | Bucket | Operation | Path handling | Location |
|---|---|---|---|---|
| `import-processor` | `csv_files` | download | Tries `${tenantId}/${fileName}` then `${fileName}` using `supabaseAdmin` (service role) | `processor.ts` L38, L53-61 |

The edge function authenticates the caller, resolves a default tenant, checks `isTenantAdmin`, then downloads `body.filePath` **without validating that the path begins with the resolved tenant ID**.

---

## 5. Bucket Inventory & Isolation Verdict

| Bucket | Exists in DB | Path convention | Read policy | Write policy | Delete policy | Public? | Isolation verdict |
|---|---|---|---|---|---|---|---|
| `csv_files` | Yes | `${tenantId}/${fileName}` (code) | `is_tenant_admin(current_tenant_id())` — no path token check | `is_tenant_admin(current_tenant_id())` — no path token check | `is_tenant_admin(current_tenant_id())` — no path token check | false | **FAIL** — any tenant admin can read/write/delete any tenant's prefix |
| `images` | Yes | Not referenced in code | None | None | None | false | **FAIL** — RLS on but no policies; if reused, unprotected |
| `avatars` | **No** | `${userId}/${filename}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; no isolation |
| `resumes` | **No** | `${userId}/${filename}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; no isolation |
| `logos` | **No** | Mixed: `${userId}/...` and `company-logos/${companyId}-...` in same bucket | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; path collision risk |
| `company-logos` | **No** | `${userId}/${filename}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; conflicts with `logos` bucket usage |
| `group_avatars` | **No** | `${groupId}/avatar.${ext}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; no tenant/group isolation |
| `group_posts` | **No** | `${groupId}/${postId}/${filename}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; no tenant/group isolation |
| `event-images` | **No** | `${userId}/${eventId}[-proof]-${timestamp}.${ext}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; public URL intended, no tenant gate |
| `news-images` | **No** | `${userId}/${newsId}/${timestamp}.${ext}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; public URL intended, no tenant gate |
| `message-attachments` | **No** | `${userId}/${threadId}/${timestamp}.${ext}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; intended private but no policy |
| `message_attachments` (underscore) | **No** | `${userId}/${timestamp}-${file.name}` | Missing | Missing | Missing | n/a | **FAIL** — undefined bucket, unused helper, path lacks thread scope |
| `offer-letters` | **No** | `${employerId}/${applicationId}/${filename}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; intended policy expects applicant user id in folder[2], but code stores `applicationId` |
| `support_attachments` | **No** | `tickets/${ticketId}/${random}` | Missing | Missing | Missing | n/a | **FAIL** — bucket missing; no tenant/ticket scope |

*Tenant-branding assets are not stored in any Supabase bucket; they are external URLs stored in `tenant` records (e.g. `logo_url`), so Supabase Storage RLS cannot isolate them.*

---

## 6. File Type → Bucket Mapping

| File type | Bucket(s) used in code | DB bucket exists? | Tenant/path isolation status |
|---|---|---|---|
| Avatars | `avatars` | No | No tenant id in path; bucket missing |
| Resumes | `resumes` | No | User-id prefix only; tenant isolation relies on application-layer `can_read_resume` helper (missing in DB) |
| Group documents / posts | `group_avatars`, `group_posts` (legacy also references `group-resources`) | No | `groupId` prefix only; no tenant id; public URLs if bucket public |
| Event assets | `event-images` | No | `userId/eventId` prefix; public read intended; no tenant gate |
| Company / job logos | `logos`, `company-logos` | No | Conflicting bucket names and path conventions; no tenant id |
| Tenant branding | None (external `logo_url` / `primary_color` on tenant records) | N/A | Not managed by Supabase Storage; isolation depends on URL access control |
| CSV imports | `csv_files` | Yes | Path uses `tenantId/` but policy ignores the prefix |
| Offer letters | `offer-letters` | No | `employerId/applicationId` prefix; intended policy mismatch |
| DM attachments | `message-attachments` | No | `userId/threadId` prefix; private bucket intended |
| Support attachments | `support_attachments` | No | `tickets/${ticketId}/` prefix; ticket-scoped intended |

---

## 7. Per-Bucket Risk Findings

### `csv_files` — P0

- **Policy does not enforce the tenant prefix.** The code writes to `${tenantId}/${fileName}` (`components/Admin/CSVImportExport.js` L292), but the active policies only check `is_tenant_admin(current_tenant_id())` without comparing `(storage.foldername(name))[1]` to the tenant id. A tenant admin of Tenant A can SELECT, INSERT, or DELETE objects under `tenantB/…` because the object path is never inspected.
- **Edge function bypasses RLS with service role and does not validate `filePath`.** `import-processor/processor.ts` L38 and L53-61 download via `supabaseAdmin` (service role). `import-processor/index.ts` L154-174 resolves `tenantId` from the caller's default membership and checks `isTenantAdmin`, but `body.filePath` is used directly. A Tenant A admin can submit `"tenantB/some.csv"` and the function will process Tenant B's CSV.
- **Default-tenant resolver is fragile.** `current_tenant_id()` returns the single `is_default = true` tenant membership; it may not match the tenant the admin is currently acting for in the UI.

### `avatars` — P0

- Bucket missing from DB; `services/avatar.js` L137-169 uploads to `avatars/${userId}/${timestamp}.${ext}` and then calls `getPublicUrl`.
- No `tenant_id` in the path. If the bucket is created as private and owner-based, it still isolates only by user UUID, not tenant.
- `AvatarService.deleteAvatar()` calls a non-existent `delete_user_avatar` RPC in the local DB (`services/avatar.js` L178).

### `resumes` — P0

- Bucket missing from DB; `ProfileResume.js` L119-126 and `ApplyDialog.jsx` L154-157 upload to `resumes/${userId}/${filename}`.
- `ProfileResume.js` L62-65 and `ManageJobApplications.js` L276-279 / L758-761 call `createSignedUrl(resumePath, 3600)`.
- Path is user-scoped, not tenant-scoped. An employer from Tenant A reading a resume from Tenant B depends entirely on a `can_read_resume(name)` helper that is **not present** in the current DB, so there is no storage-level isolation.

### `logos` / `company-logos` — P0

- Two different bucket names are used for logos:
  - `logos` in `PostJob.js` L1037-1320 (path `${userId}/${uuid}_${name}`) and `EditCompanyProfile.js` L98-109 (path `company-logos/${companyId}-${timestamp}.${ext}` **inside the `logos` bucket**).
  - `company-logos` in `EditJob.js` L234-249 (path `${userId}/${timestamp}_${name}`).
- Neither bucket exists. The `logos` bucket would contain both job-level logos and company-level logos under different prefixes, increasing the blast radius of a policy mistake.
- No `tenant_id` in any path. Public URLs are generated, so if these buckets are public, any tenant can read any logo by path.

### `group_avatars` — P0

- Bucket missing; `GroupDetail.js` L877-884, `CreateGroup.js` L85-101, and `utils/supabase.js` L1569-1588 upload to `group_avatars/${groupId}/avatar.${ext}`.
- Path uses `groupId` only. There is no tenant prefix, and the bucket is intended to be public (legacy comment: “Persist URL on the group via RPC so RLS and helper enforce permissions”). The storage layer has **no** group or tenant gate, so any user who can construct the URL can read any group's avatar.

### `group_posts` — P0

- Bucket missing; `utils/supabase.js` L1604-1620 uploads post images to `group_posts/${groupId}/${postId}/${filename}`.
- No tenant id. `getPublicUrl` is used, and if the bucket is public, any tenant can read any post image by URL.

### `event-images` — P0

- Bucket missing; `saveEventImage.js` L21-34 and `EventDetail.js` L663-672 upload to `event-images/${userId}/${eventId}[-proof]-${timestamp}.${ext}`.
- Legacy migration intends `public = true` and a `SELECT` policy for `public` on the whole bucket. If that is applied, any public user can read any event cover or payment proof.
- No `tenant_id` in path. A tenant admin or event creator from Tenant A can enumerate event assets across tenants.

### `news-images` — P0

- Bucket missing; `api/news.js` L526-538 uploads to `news-images/${userId}/${newsId}/${timestamp}.${ext}`.
- Legacy migration intends `public = true` and a public `SELECT` policy. The path contains only `userId` and `newsId`, not `tenantId`.
- `removeNewsImage` (`api/news.js` L541-543) only requires a path; there is no storage-level check that the caller is the author or in the same tenant.

### `offer-letters` — P0

- Bucket missing; `ManageJobApplications.js` L562-585 uploads to `offer-letters/${employerId}/${applicationId}/${filename}`.
- Legacy migration `20260503000001_create_offer_letters_bucket.sql` defines a read policy for applicants using `(storage.foldername(name))[2] = auth.uid()::text`, i.e. the **applicant's user id** in the second path token. The frontend stores the **job application id** in that token (`applicationId`), not the applicant user id, so the intended policy would block applicants from reading their own offer letters.
- No tenant id. An employer from Tenant A could upload an offer letter for an applicant in Tenant B if the application-layer checks are bypassed.

### `message-attachments` — P0/P1

- Bucket missing; `ChatWindow.js` L508-523 uploads to `message-attachments/${userId}/${threadId}/${timestamp}.${ext}` and then calls `getPublicUrl`.
- If the bucket is private, `getPublicUrl` returns an unusable URL, yet the code sends that URL in the DM message. The legacy intended flow uses `createSignedUrl` / `get_message_attachment_signed_url`.
- No `tenant_id` in path. Isolation relies on `dm_threads` membership, not tenant.

### `support_attachments` — P1

- Bucket missing; `api/supportAttachments.js` L69-96 uploads to `support_attachments/tickets/${ticketId}/${random}`.
- Legacy policy is owner/admin-scoped, not tenant-scoped. If support tickets are tenant-scoped, an admin of Tenant A could read attachments for Tenant B's tickets.

### `images` — P2

- Bucket exists but is not referenced by any frontend or edge function. RLS is enabled with no policies; if future code uses it, it will be unprotected.

### `message_attachments` (underscore variant) — P2

- `utils/supabase.js` L994-1014 defines `uploadMessageAttachment` using bucket `message_attachments` (underscore) and a path that does **not** include `threadId`. This helper is not imported elsewhere, but it would fail against the intended `message-attachments` (hyphen) policy.

### Tenant branding — P2

- No Supabase Storage bucket is used for tenant branding. `InstitutionSetupPage.jsx` L105, `V3Sidebar.jsx` L223, and `TenantManagementPanel.jsx` L118 reference `tenant.logo_url` as an external URL. Supabase Storage RLS cannot protect an arbitrary external URL.

---

## 8. Recommended Policy Fixes

### 8.1 `csv_files` — make tenant prefix authoritative

Drop the current admin-only policies and re-create them with path-token tenant enforcement. Example:

```sql
BEGIN;
DROP POLICY IF EXISTS csv_files_select_admin ON storage.objects;
DROP POLICY IF EXISTS csv_files_upload_admin ON storage.objects;
DROP POLICY IF EXISTS csv_files_delete_admin ON storage.objects;

CREATE POLICY csv_files_select_admin
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

CREATE POLICY csv_files_upload_admin
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

CREATE POLICY csv_files_delete_admin
  ON storage.objects FOR DELETE TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND is_tenant_admin((storage.foldername(name))[1]::uuid)
  );
COMMIT;
```

Also update the edge function `import-processor/index.ts` to reject `body.filePath` that does not start with the resolved `tenantId/`.

### 8.2 Create missing buckets and baseline policies

For each missing bucket:
1. Create the bucket idempotently (`INSERT INTO storage.buckets ... ON CONFLICT (id) DO NOTHING`).
2. Set `public = false` unless the asset is truly public and tenant-gated.
3. Add `tenant_id` as the first path token for all tenant-owned assets, or use `group_id`/`user_id` for user/group assets and join back to `public.groups` / `public.profiles` to enforce tenant.
4. Replace `getPublicUrl` calls in the frontend with `createSignedUrl` or an RPC that returns a signed URL after a tenant/group membership check.

Example pattern for a tenant-owned public asset (e.g. `news-images`):

```sql
CREATE POLICY news_images_select_public_tenant_scoped
  ON storage.objects FOR SELECT TO public
  USING (
    bucket_id = 'news-images'
    AND EXISTS (
      SELECT 1 FROM public.news n
      WHERE n.featured_image_path = storage.objects.name
        AND n.status = 'published'
        AND public.fc_tenant_visible(n.tenant_id)
    )
  );
```

Example pattern for a group asset (e.g. `group_avatars`):

```sql
CREATE POLICY group_avatars_select_member
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'group_avatars'
    AND EXISTS (
      SELECT 1 FROM public.groups g
      WHERE g.id = (storage.foldername(name))[1]::uuid
        AND public.fc_tenant_visible(g.tenant_id)
        AND public.can_read_group(g.id, auth.uid())
    )
  );
```

### 8.3 Unify logo buckets and path conventions

- Decide on a single bucket for company/job logos (`logos` or `company-logos`).
- Use a consistent path convention such as `${tenantId}/company-logos/${companyId}-${timestamp}.${ext}` or `${tenantId}/${userId}/${filename}`.
- Update all frontend upload sites (`PostJob.js`, `EditJob.js`, `EditCompanyProfile.js`) to use the same bucket and prefix.
- Make the bucket private and return signed URLs (or public URLs only for published jobs/approved companies after a tenant check).

### 8.4 Offer-letters path / policy alignment

Either:
- Change the frontend path to `offer-letters/${employerId}/${applicantUserId}/${filename}` so the legacy applicant-select policy works, or
- Change the policy to join `job_applications` on `applicationId` and verify the applicant.

Recommended: keep `applicationId` in the path but join `public.job_applications` in the SELECT policy.

### 8.5 `message-attachments` public URL fix

Change `ChatWindow.js` L521 to use `createSignedUrl` (or call `get_message_attachment_signed_url`) instead of `getPublicUrl`, and ensure the bucket is private.

---

## 9. Missing Buckets / Policies Checklist

- [ ] Create `avatars` bucket + owner-only policies (tenant isolation via `profiles.tenant_id` join if needed).
- [ ] Create `resumes` bucket + owner/employer policies (tenant-aware via `user_resumes` / `job_applications` joins).
- [ ] Create `logos` **or** `company-logos` bucket (not both) + consistent path + tenant-scoped policies.
- [ ] Create `group_avatars` bucket + group-membership policies.
- [ ] Create `group_posts` bucket + group-membership policies.
- [ ] Create `event-images` bucket + private policies (public read only through signed/tenant-scoped URLs).
- [ ] Create `news-images` bucket + tenant-scoped public/private policies.
- [ ] Create `message-attachments` bucket + owner/thread-participant policies.
- [ ] Create `offer-letters` bucket + employer/applicant policies aligned with path.
- [ ] Create `support_attachments` bucket + owner/ticket-assignment policies.
- [ ] Fix `csv_files` policies to enforce `path_tokens[1] = tenant_id`.
- [ ] Fix `import-processor` edge function to validate `filePath` starts with resolved `tenantId/`.
- [ ] Remove or repurpose the orphan `images` bucket.

---

## 10. Rollback Notes

- Current active `csv_files` policies are recorded in this report. Before dropping them, save the current `pg_policies` output and a `storage.buckets` snapshot.
- Apply storage policy changes inside a transaction (`BEGIN; ... COMMIT;`) and test with a non-admin user and a cross-tenant path before committing.
- Do not delete the `images` bucket until its purpose is confirmed; it may be legacy or a placeholder.
- For each missing bucket created, run a smoke test upload/download from the frontend to confirm the code path matches the bucket name and path convention.
- Edge function changes (`import-processor`) should be deployed to a non-production alias first; the current handler does not validate the storage path.
- No source files were modified during this audit; the report is safe to regenerate.

---

## 11. Concise P0 Isolation Gaps Summary

1. **`csv_files` is the only bucket with RLS, but the policies never inspect the tenant prefix.** Any tenant admin can SELECT/INSERT/DELETE files owned by any other tenant.
2. **The `import-processor` Edge Function uses `service_role` and does not validate that `body.filePath` belongs to the caller's tenant**, enabling cross-tenant CSV reads.
3. **All other file types (`avatars`, `resumes`, `logos`, `group_avatars`, `group_posts`, `event-images`, `news-images`, `message-attachments`, `offer-letters`, `support_attachments`) reference buckets that do not exist in the DB**, so there are no RLS policies and no tenant isolation.
4. **Public URLs are generated for `event-images`, `news-images`, `group_avatars`, `group_posts`, `logos`, and `avatars`**; if those buckets are public, tenants can read each other's assets by URL.
5. **Logo bucket naming is inconsistent** (`logos` vs `company-logos`) and paths mix `userId/` and `company-logos/` prefixes, creating isolation and functional ambiguity.
6. **`offer-letters` path tokens mismatch the intended RLS policy** (`applicationId` is stored where the policy expects `applicantUserId`), so applicants may be denied their own letters.
7. **Tenant branding assets are external URLs**, outside Supabase Storage, so storage RLS cannot enforce tenant isolation.

---

## 12. Top 3 Policy Fixes Needed

1. **Enforce tenant-scoped `csv_files` policies and harden the import Edge Function.** Rewrite the three active `csv_files` policies to require `is_tenant_admin((storage.foldername(name))[1]::uuid)`, and update `import-processor/index.ts` to reject any `filePath` that does not start with the resolved tenant id. This closes the only live cross-tenant storage path.

2. **Create all missing user-content buckets with tenant-aware RLS and stop using public URLs.** For `avatars`, `resumes`, `logos`/`company-logos`, `group_avatars`, `group_posts`, `event-images`, `news-images`, `message-attachments`, `offer-letters`, and `support_attachments`, create the buckets, set `public = false`, add policies that check the first path token against the tenant/group/user, and replace `getPublicUrl` with `createSignedUrl` or an RPC.

3. **Standardize the logo storage contract and fix the `offer-letters` policy/path mismatch.** Pick one logo bucket, use a single path convention that includes `tenantId`, and align the `offer-letters` SELECT policy with the actual path (either change the path to `employerId/applicantUserId/filename` or join `job_applications` on `applicationId`).
