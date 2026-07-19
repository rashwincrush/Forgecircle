# ForgeCircle V2 — Stage 11 Storage Tenant Isolation Fix Mode

**Date:** 2026-07-20  
**Scope:** `csv_files` bucket and `import-processor` Edge Function (first tranche of Stage 11 P0 gaps)  
**Status:** Applied and validated locally

---

## 1. P0 Gaps Addressed

| # | Gap | Fix | Status |
|---|-----|-----|--------|
| 1 | `csv_files` RLS policies only checked `is_tenant_admin(current_tenant_id())` and ignored the object path; any tenant admin could read/write/delete files under another tenant's prefix. | Replaced policies with path-token enforcement: `is_tenant_admin((storage.foldername(name))[1]::uuid)`. | Applied |
| 2 | `import-processor` Edge Function used `service_role` and accepted `body.filePath` without validating it belonged to the resolved tenant. | Added `isPathForTenant()` check in `index.ts` and removed non-prefixed fallback from `findCsvPath()` in `processor.ts`. | Applied |

---

## 2. Database Changes

Migration file: `supabase/migrations/20260720_005000_storage_csv_files_tenant_path_isolation.sql`

```sql
-- Creates/replaces csv_files policies with tenant-path enforcement.
-- Path convention: csv_files/{tenantId}/{fileName}

CREATE POLICY "csv_files_select_admin"
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

CREATE POLICY "csv_files_upload_admin"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

CREATE POLICY "csv_files_delete_admin"
  ON storage.objects FOR DELETE TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );
```

Applied to local `postgres` DB on `127.0.0.1:54322`.

Verification:

```text
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 -f supabase/migrations/20260720_005000_storage_csv_files_tenant_path_isolation.sql
```

Result: `COMMIT`.

---

## 3. Edge Function Changes

Files changed:
- `supabase/functions/import-processor/index.ts`
- `supabase/functions/import-processor/processor.ts`

### `index.ts`

Added `isPathForTenant()` helper and a 403 guard before any storage access:

```ts
function isPathForTenant(filePath: string, tenantId: string): boolean {
  return filePath === tenantId || filePath.startsWith(`${tenantId}/`);
}
```

Guard placed immediately after the resolved `filePath` is known:

```ts
if (!isPathForTenant(filePath, tenantId)) {
  return errorResponse('filePath does not belong to the resolved tenant', 403, req);
}
```

### `processor.ts`

`findCsvPath()` no longer falls back to a plain filename search. It only resolves `{tenantId}/{fileName}`:

```ts
const path = `${tenantId}/${fileName}`;
const { error } = await supabase.storage.from('csv_files').download(path);
if (!error) return path;
return null;
```

### Validation

```bash
cd supabase/functions/import-processor
deno check index.ts processor.ts validators.ts types.ts
```

Result: all files type-check without errors.

---

## 4. Remaining Stage 11 Work

The following P0/P1/P2 gaps from `V2_STORAGE_TENANT_ISOLATION_AUDIT.md` remain open and require design decisions before they can be safely patched:

- Missing buckets and tenant-scoped policies for:
  - `avatars`
  - `resumes`
  - `logos` / `company-logos` (bucket naming collision to resolve)
  - `group_avatars`
  - `group_posts`
  - `event-images`
  - `news-images`
  - `message-attachments`
  - `offer-letters`
  - `support_attachments`
- Frontend `getPublicUrl` calls that must be replaced with `createSignedUrl` or an RPC once buckets become private.
- `offer-letters` path-token mismatch between frontend (`applicationId`) and intended legacy policy (`applicantUserId`).
- `images` bucket is unused and should be deprecated or repurposed.

These buckets did not exist in the local DB, so the code paths were already broken at runtime; the fix for them is a design + UI change rather than a pure policy change.

---

## 5. Rollback Notes

- Storage policy changes are wrapped in `BEGIN ... COMMIT` in the migration.
- The prior `csv_files_*` policies are `DROP POLICY IF EXISTS` before being recreated.
- Edge function changes can be reverted by restoring the previous versions from git.
- No data was deleted or migrated.
