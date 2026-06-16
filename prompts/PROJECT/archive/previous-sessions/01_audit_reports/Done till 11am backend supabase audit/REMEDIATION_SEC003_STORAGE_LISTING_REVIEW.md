# REMEDIATION_SEC003_STORAGE_LISTING_REVIEW

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Audit Date:** June 7, 2026
**Purpose:** Review storage bucket listing warnings without applying changes

---

## ADVISOR WARNINGS

| Bucket | Warning | Level | Policy |
|--------|---------|-------|--------|
| `avatars` | Public bucket allows listing | WARN | `avatars_r_public_approved` |
| `logos` | Public bucket allows listing | WARN | `logos_r_public` |

---

## CURRENT STATE (No Changes Applied)

### Bucket: `avatars`

| Property | Value |
|----------|-------|
| Public setting | `public = true` |
| Broad SELECT policy | `avatars_r_public_approved` on `storage.objects` |
| Advisor concern | Clients can list all files in the bucket |

**Impact:** Anon users can potentially list all avatar filenames in the `avatars` bucket.

**Required for UI:** Object-by-path public read IS required. Avatars are referenced by URL in profiles and directory.

**Can listing be removed without breaking UI?** YES. The UI only needs to read specific objects by path (e.g., `avatars/user-uuid.jpg`). It does NOT need to list all objects.

**Fix:** Remove the broad SELECT policy, keep object-level public access.

### Bucket: `logos`

| Property | Value |
|----------|-------|
| Public setting | `public = true` |
| Broad SELECT policy | `logos_r_public` on `storage.objects` |
| Advisor concern | Clients can list all files in the bucket |

**Impact:** Anon users can potentially list all logo filenames in the `logos` bucket.

**Required for UI:** Object-by-path public read IS required. Logos are referenced by URL in company profiles and job listings.

**Can listing be removed without breaking UI?** YES. The UI only needs to read specific objects by path.

**Fix:** Remove the broad SELECT policy, keep object-level public access.

---

## RECOMMENDED FIX (DRAFTED, NOT APPLIED)

### Fix for `avatars` bucket

```sql
-- Step 1: Drop the broad SELECT policy
DROP POLICY IF EXISTS "avatars_r_public_approved" ON storage.objects;

-- Step 2: Create a targeted SELECT policy (object-level only, no listing)
-- Note: This requires knowing the exact RLS condition used.
-- The current policy likely does:
--   FOR SELECT USING (bucket_id = 'avatars' AND ...)
-- Replace with a policy that only allows reading specific objects:
--   FOR SELECT USING (bucket_id = 'avatars' AND auth.role() = 'anon')
-- But this still allows listing. The real fix is:
--   FOR SELECT USING (bucket_id = 'avatars' AND name = ...)
-- However, Supabase does not support per-object policies well.
-- Alternative: Remove SELECT policy entirely and rely on public URL access.
```

**Important:** Supabase public buckets do NOT need a SELECT policy for object URL access. The `public = true` bucket setting already allows unauthenticated access to objects by path. The SELECT policy is only needed for `list()` operations.

### Fix for `logos` bucket

```sql
-- Step 1: Drop the broad SELECT policy
DROP POLICY IF EXISTS "logos_r_public" ON storage.objects;

-- Step 2: Object-level access is already provided by public bucket setting
-- No replacement policy needed for reading objects by URL
```

---

## ROLLBACK STEPS

If UI breaks after removing SELECT policies:

```sql
-- Recreate avatars SELECT policy (exact definition needed from backup)
-- Recreate logos SELECT policy (exact definition needed from backup)
```

**Note:** Full policy definitions must be captured before any DROP. This audit does NOT have the full policy definitions.

---

## DECISION

| Bucket | Risk Level | Fix Required | Approved for Fix |
|--------|-----------|-------------|------------------|
| `avatars` | LOW | Remove broad SELECT policy | ❌ NOT APPROVED (separate approval needed) |
| `logos` | LOW | Remove broad SELECT policy | ❌ NOT APPROVED (separate approval needed) |

**Status:** REVIEWED — No P0 security risk. Storage listing is a LOW-severity information disclosure (filenames only). Fix deferred to P1/P2 storage hardening.

---

**Status:** AUDIT COMPLETE — No changes applied. Fix deferred.
