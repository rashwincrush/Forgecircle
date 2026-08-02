# ForgeCircle Platform / Tenant / Package / Template Discovery and Audit

**Date:** 30 July 2026
**Scope:** templates, tenants, packages, onboarding, platform dashboard, platform settings, package builder, platform users
**Status:** Discovery complete. No product edits made. Build verified.

## Quick Answer

The requested capabilities are **partially in place**.

- Foundation (canonical roles, RLS, package/entitlement tables, tenant provisioning, template pack engine) is solid and passes `db_health_check.sql` 24/24.
- UI routes and components for the requested features exist and `pnpm build` succeeds.
- Runtime failures exist because several backend RPCs and `packages` table columns are missing.

## Report Files

| File | Purpose |
|---|---|
| `part1-state.md` | Proven in-place state with DB evidence and build verification |
| `part2-gaps.md` | 10 gaps/risks with severity, SQL evidence, and file references |
| `part3-plan.md` | Prioritized bottom-up fix plan with SQL, verification gates, and rollback notes |

## Top P0 Findings

1. `packages` table is missing `price_monthly_cents`, `price_annual_cents`, `currency`, `is_custom`, `is_public`, `metadata`.
2. `create_package` and `update_package` RPCs do not exist — package builder and package editor cannot save.
3. `get_platform_dashboard_summary` RPC missing — platform dashboard fails.
4. `get_tenants_list` and `get_tenant_detail` RPCs missing — tenant list/detail pages fail.
5. `tenant_seat_pools` table missing — seat-based billing cannot be enforced.

## Verification Run

- `SET db_health.target_schema = 'public';` then `supabase/scripts/db_health_check.sql` — 24/24 PASS.
- `pnpm build` — `apps/web` and `apps/landing` both PASS.
- Local Supabase running on `127.0.0.1:54322`.

## Handoff Notes

- All findings are DB/UI contract mismatches, not security or auth regressions.
- The build passes, so changes are primarily backend RPCs/migrations and minor UI adjustments.
- See `part3-plan.md` for the suggested execution order and migration file names.
