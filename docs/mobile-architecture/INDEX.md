# ForgeCircle Mobile Architecture — Index

**Date:** 2026-07-23
**Decision:** Flutter (iOS + Android) + PWA (existing React web app enhancement)

## Documents

| Part | Title | Description |
|------|-------|-------------|
| [Part 1](part1_overview_techstack_pwa.md) | Overview, Tech Stack & PWA Strategy | Architecture decision, three-tier strategy, Flutter tech stack, PWA per role, shared backend, repo structure, security architecture, deep linking, push notifications |
| [Part 2](part2_module_feature_mapping.md) | Module-by-Module Feature Mapping | All 6 user roles, 14 modules, Flutter screens per module, mobile-specific features, offline capability matrix, feature flag integration |
| [Part 3](part3_build_plan_mvp_team.md) | Phased Build Plan, MVP Scope & Team | 4-phase plan (26 weeks), MVP scope, PWA implementation, team structure options, budget estimates, risk assessment, success metrics, Kotlin deprecation plan |

## Key Decisions

1. **Flutter** for native iOS + Android (single codebase)
2. **PWA** enhancement to existing React web app (zero-install fallback)
3. **Web desktop** remains for admin functions
4. **Supabase** backend shared across all three tiers (no backend changes)
5. **Drift + SQLCipher** for encrypted local database (offline support in Phase 3)
6. **Riverpod** for state management, **GoRouter** for navigation
7. **MVP focuses on student + alumni** (mobile-first users)
8. **Kotlin app deprecated** — empty skeleton, no sunk cost

## Personas Consulted

- **FounderCTO** — Architecture decisions, tech stack selection, build vs buy
- **FlutterEngineer** — Flutter-specific architecture, package selection
- **ProductManager** — Feature prioritization, MVP scope, user role mapping
- **MVPScopeDefiner** — MVP boundary, what's in vs out, phased delivery
- **AppArchitectureSelectionFramework** — Architecture pattern evaluation
