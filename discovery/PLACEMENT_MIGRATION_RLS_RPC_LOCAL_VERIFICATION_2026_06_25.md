# Phase 3 — Placement Migration, RLS, RPC Local Verification

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Method:** Static migration file inspection (local Supabase Docker not running)

---

## Local Supabase Status

| Command | Result |
|---------|--------|
| `supabase --version` | `2.106.0` |
| `supabase status` | ❌ Failed — Docker daemon not running. |
| `supabase db reset` | ❌ Not run — local Docker unavailable. |

**Consequence:** Live RLS/RPC verification against a running Postgres instance was not possible. All verification below is based on static inspection of migration files.

## Verified Migration Files

| Migration | Purpose |
|-----------|---------|
| `20260624220000_p0f3_placement_officer_role.sql` | Adds `placement_officer` to enum and profile constraints |
| `20260624220100_p0f3_placement_officer_rls_rpc.sql` | Adds placement officer RLS policies and RPC guards |
| `20260624220300_p0f3_placement_lifecycle_rls.sql` | Adds placement lifecycle RLS |
| `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | Enforces `placements_enabled` in placement RPCs |
| `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` | Offer letter read policy for placement officer |
| `20260626_000000_p0f2_placement_function_fixes.sql` | Placement function fixes |

## Verification Checklist

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | `app_role_enum` includes `placement_officer` | ✅ Statically verified | `ALTER TYPE "public"."app_role_enum" ADD VALUE IF NOT EXISTS 'placement_officer';` |
| 2 | `profiles_role_check` allows `placement_officer` | ✅ Statically verified | Function recreated with `'placement_officer'::text` in array |
| 3 | `valid_role` allows `placement_officer` | ✅ Statically verified | Function recreated with `'placement_officer'::text` in array |
| 4 | `placement_drives` has RLS in baseline | ✅ Statically verified | 3 policies in baseline schema; migration updates them to include `placement_officer` |
| 5 | `placement_eligibility_rules` has RLS in baseline | ✅ Statically verified | 1 policy in baseline; migration updates to include `placement_officer` |
| 6 | `placement_eligibility_overrides` has RLS in baseline | ✅ Statically verified | 1 policy in baseline; migration updates to include `placement_officer` |
| 7 | Placement RPCs enforce `placements_enabled` | ✅ Statically verified | 10 `PERFORM public.require_feature_flag('placements_enabled');` calls in `20260624_213000...` |
| 8 | Placement RPCs allow `placement_officer` where intended | ✅ Statically verified | `fc_is_placement_staff()` helper; policies use `ARRAY['admin', 'super_admin', 'placement_officer']` |
| 9 | `placement_officer` is NOT granted `access:all` | ✅ Statically verified | No `access:all` permission added; role only gets scoped placement permissions |
| 10 | `feature_flags` read policy consistent | ✅ Statically verified | `20260624220200_p0f3_feature_flags_read_policy.sql` adds read access |
| 11 | `notifications` table has RLS in baseline | ✅ Statically verified (corrects earlier discovery report) | 5 policies on `public.notifications` in baseline schema |

## Static Evidence Highlights

### placement_officer role in enum and constraints
```sql
ALTER TYPE "public"."app_role_enum" ADD VALUE IF NOT EXISTS 'placement_officer';
```

### Feature flag enforcement in placement RPCs
```sql
PERFORM public.require_feature_flag('placements_enabled');
```
(appears 10 times across placement RPCs in `20260624_213000...`)

### placement_officer RLS policy example
```sql
CREATE POLICY "placement_drives_admin_all" ON public.placement_drives
FOR ALL TO authenticated
USING (EXISTS (
  SELECT 1 FROM public.profiles p
  WHERE p.id = auth.uid()
    AND p.role = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum, 'placement_officer'::public.app_role_enum])
));
```

### placement_officer scope check (not admin)
```sql
CREATE OR REPLACE FUNCTION public.fc_is_placement_staff()
RETURNS boolean AS $$
  SELECT (public.fc_is_admin() OR public.fc_is_super_admin() OR public.fc_is_placement_officer());
$$ LANGUAGE sql STABLE SECURITY DEFINER;
```
No `access:all` or broad admin grant is given to `placement_officer`.

## Unknowns (Live Verification Needed)

| Unknown | Why |
|---------|-----|
| Whether migrations apply cleanly on a fresh local reset | Docker not running; cannot run `supabase db reset`. |
| Whether `require_feature_flag('placements_enabled')` raises correctly when flag is disabled | Needs live RPC test. |
| Whether placement officer can actually log in and access routes | Needs E2E test after seed fix. |
| Whether RLS policies correctly block non-placement users | Needs live DB test with different roles. |

## Remaining RLS/RPC Blockers

| Blocker | Severity | Notes |
|---------|----------|-------|
| Live migration verification | P1 | Blocked by Docker not running. |
| Live RLS negative testing | P1 | Cannot verify without local Supabase. |
| Notifications RLS includes `placement_officer`? | P2 | Baseline notifications policies only mention admin/super_admin; placement officer may not see admin notifications, which is correct. |
| Mentorship video scheduling feature flag enforcement | P2 | Out of scope for this Fix Mode. |

## ClaimSafety Correction

The earlier discovery report (`ROLE_WORKFLOW_LOGIC_GAP_DISCOVERY_2026_06_25.md`) incorrectly stated that `notifications`, `placement_drives`, `placement_eligibility_rules`, and `placement_eligibility_overrides` had no RLS in the baseline schema. Static inspection now shows:

- `public.notifications` has 5 RLS policies in the baseline.
- `public.placement_drives`, `public.placement_eligibility_rules`, and `public.placement_eligibility_overrides` each have RLS policies in the baseline.

The migration work adds `placement_officer` to these policies and adds RPC feature-flag enforcement. The earlier report should be updated with this correction in a future pass.

---

**Gate:** ⚠️ Phase 3 complete with static verification only. Live verification blocked by Docker not running.
