# Shared Packages (Future)

This directory is reserved for shared packages in the ForgeCircle monorepo.

## Status: Not Yet Populated

The `packages/*` glob is configured in `pnpm-workspace.yaml` but no shared
packages exist yet. This is intentional — shared packages will be extracted
as `apps/web` and `apps/landing` converge on common code.

## Planned Packages

| Package | Purpose | Priority |
|---------|---------|----------|
| `@forgecircle/ui` | Shared Radix + Tailwind component library (consolidate from apps/web/src/components/ui) | P1 — after UI library consolidation |
| `@forgecircle/api` | Shared Supabase API client + typed query hooks | P2 — after React Query standardization |
| `@forgecircle/auth` | Shared auth context, RBAC, permission helpers | P2 — after AuthContext split |
| `@forgecircle/config` | Shared ESLint, Tailwind, TypeScript configs | P3 |
| `@forgecircle/types` | Shared TypeScript types (database.types.ts, API contracts) | P2 — after TypeScript adoption |

## Extraction Strategy

1. **Do NOT extract prematurely.** Wait until `apps/landing` is actively
   deployed and shares enough code with `apps/web` to justify the overhead.
2. Extract one package at a time, starting with `@forgecircle/ui` since
   the UI library consolidation (MUI → Radix) is the highest-priority refactor.
3. Each package should have its own `package.json`, `tsconfig.json`, and
   tests before being depended upon.

## Decision Record (2026-07-17)

**Question:** Should we remove `packages/*` from `pnpm-workspace.yaml` since
it's empty?

**Decision:** Keep it. The glob is harmless (pnpm just skips empty globs),
and removing it would require re-adding it later. The README documents the
intent so it's not confusing.

**Related audit finding:** P2-25 from the 2026-07-17 deep audit.
