# REMEDIATION_P1_SEC003_STORAGE_HARDENING_PLAN

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Plan Date:** June 7, 2026
**Purpose:** Remove broad bucket listing policies from `avatars` and `logos` while preserving object-by-path public reads

---

## CURRENT STATE

| Bucket | Public? | Broad Listing Policy | Policy Roles | Policy Command | Policy Qual |
|--------|---------|---------------------|--------------|----------------|-------------|
| `avatars` | Yes | `avatars_r_public_approved` | `{anon,authenticated}` | `SELECT` | `(bucket_id = 'avatars'::text)` |
| `logos` | Yes | `logos_r_public` | `{anon,authenticated}` | `SELECT` | `(bucket_id = 'logos'::text)` |

**Impact:** Any anon or authenticated user can list ALL objects (filenames, paths, metadata) in both buckets via Supabase Storage `list()` API.

---

## WHY THESE POLICIES ARE UNNECESSARY

1. **Bucket is public** (`public = true`): Object-by-path reads already work via public URL without any RLS policy.
2. **UI does not use `list()`**: The frontend only references specific objects by known path (e.g., `avatars/user-uuid.jpg`, `logos/company-logo.png`).
3. **The `SELECT` policy is only needed for `list()` operations**, not for direct URL access.

## PROPOSED FIX

| Bucket | Fix | Risk |
|--------|-----|------|
| `avatars` | `DROP POLICY avatars_r_public_approved ON storage.objects` | LOW — public URL access preserved by bucket setting |
| `logos` | `DROP POLICY logos_r_public ON storage.objects` | LOW — public URL access preserved by bucket setting |

## ROLLBACK

Recreate exact original policies:

```sql
CREATE POLICY "avatars_r_public_approved" ON storage.objects
FOR SELECT TO anon, authenticated
USING (bucket_id = 'avatars');

CREATE POLICY "logos_r_public" ON storage.objects
FOR SELECT TO anon, authenticated
USING (bucket_id = 'logos');
```

---

## VERIFICATION PLAN

1. Advisor `public_bucket_allows_listing` warning disappears.
2. Public URL access to known avatar/logo objects still works.
3. Anon `list()` operation on buckets returns empty/error.
4. Authenticated `list()` operation on buckets returns empty/error.
5. Upload by owner/admin still works (other policies handle this).

---

**Status:** PLAN APPROVED — Ready to apply
