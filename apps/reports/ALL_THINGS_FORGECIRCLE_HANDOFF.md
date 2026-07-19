# All things Forgecircle — Handoff Packet

**Project:** PROJ-FORGECIRCLE  
**Repo:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle`  
**Generated:** 2026-07-19  
**Notion page:** https://app.notion.com/p/3a281b95c23b81209b45c0dbb7d7b31c

## What was produced

A single Notion reference page titled **All things Forgecircle** that maps:

- Project identity and repo layout
- Runtime roles vs. Supabase `roles` table
- Permission derivation (`utils/authUtils.js`, `derivePermissions`)
- 16 product modules with feature flags, routes, sub-features, roles, dependencies, backend tables, and RPCs
- Dashboard inventory and sidebar navigation
- Feature flag enforcement stack (`useFeatureFlag`, `useFeatureFlagChecker`, `useCanAccessFeature`, `FeatureGate`, route guards)
- AI / LLM features and Edge Functions
- Full `feature_flags` registry (70 flags)
- Key user workflows / logic flows
- Per-role navigation matrix
- Access gaps and inconsistencies
- Packages and entitlements
- Feature flag and AI coverage deep-dive with gaps and recommendations

## Source reports and queries

- `apps/reports/agent1_modules_features_dashboards.md` — module, dashboard, navigation, access gap audit
- `apps/reports/agent3_feature_flags_ai.md` — feature flag and AI coverage audit
- Supabase `feature_catalog`, `feature_flags`, `feature_role_permissions`, `feature_dependencies`, `roles`, `packages`, `package_features` (queried via `ForgeCircle` MCP `execute_sql`)
- Frontend manifests in `apps/web/src/features/*/manifest.json`
- Route files in `apps/web/src/routes/*.jsx`
- `apps/web/src/navigation/sidebarNav.js`
- `apps/web/src/utils/roles.js` and `utils/authUtils.js`
- `apps/web/src/hooks/useFeatureFlag.js`, `useFeatureAccess.js`, `useFeatureDependencies.js`
- `apps/web/src/components/shared/FeatureGate.jsx`
- `apps/web/src/components/Dashboard/*Dashboard-V3.jsx`
- `supabase/functions/*` for AI features

## Key risks surfaced

1. **AI Edge Functions are not gated by `feature_flags`.** `ai_features_enabled` is `false` in the DB, so the UI hides AI, but the Edge Functions remain callable directly.
2. **Dead / manifest-only flags.** 31 DB flags are not referenced in `apps/web/src`; 6 are only in manifests. `companies_enabled` and several sub-feature keys (`event_feedback_enabled`, `message_search_enabled`, etc.) are missing from `feature_flags`.
3. **Role / route mismatches.** `placement_officer` cannot post jobs via `/jobs/post`, cannot view Directory, and cannot manage groups despite being `isAdminLike`.
4. **DB-only roles** (`event_manager`, `mentor`, `moderator`, `guest`, `user`, `mentee/student`) have no runtime `AppRole` mapping or dashboard home path.
5. **Dev bypass flags** in `usePayments.js` / `AuthContext.js` can override feature flags in local development.

## Verification performed

- `notion-fetch` confirmed the Notion page renders tables, toggles, and headings.
- No code files were edited.
- No secrets, credentials, or PII were accessed or written.

## Pending / follow-up

- Background subagent `a681e851` (workflow / logic-flow deep-dive) completed, but its output could not be read due to a message-rate limit and no local report file was produced. The Notion page already contains a workflow / logic-flow section (Section 8). If the subagent report is recovered, append any additional flows.
- Consider whether the access gaps in Section 9.7 and Section 14.5 require Fix Mode remediation.

## Rollback

- The report files and handoff update are in the last two commits on this branch. Revert in reverse order from HEAD if needed.
- The Notion page can be reverted through Notion history if needed.
